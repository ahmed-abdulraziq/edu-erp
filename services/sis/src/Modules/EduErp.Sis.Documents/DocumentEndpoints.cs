using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Documents;

/// <summary>Status: valid أو revoked أو superseded (النتيجة عُدّلت بعدها). ResultKind لإشعار النتيجة: mid أو end أو second أو carry. ByGuardian: فتحها ولي الأمر بنفسه.</summary>
internal sealed record DocumentRow(
    Guid Id, string Number, string Kind, string? ResultKind, Guid StudentId, LocalizedText StudentName, string StudentNumber, DateTimeOffset IssuedAt, bool ByGuardian, string Status, string? RevokeReason,
    bool VisibleToGuardian, string? AddressedTo);

internal sealed record DocumentPage(IReadOnlyList<DocumentRow> Items, int Total, int Page, int PageSize);

/// <summary>نتيجة منشورة يمكن طباعة إشعارها. DocumentId إن صدر لنسختها الحالية.</summary>
internal sealed record PrintableResult(Guid ReleaseId, string Kind, string AcademicYear, string TermCode, DateTimeOffset PublishedAt, Guid? DocumentId);

internal sealed record StudentDocuments(IReadOnlyList<DocumentRow> Documents, IReadOnlyList<PrintableResult> Results);

/// <summary>ReleaseId لإشعار النتيجة، وBody للإفادة. RequestId: طلب ولي أمر يُجاب بهذه الوثيقة.</summary>
internal sealed record IssueDocumentRequest(Guid? StudentId, string? Kind, Guid? ReleaseId, string? AddressedTo, LocalizedText? Body, bool? VisibleToGuardian, Guid? RequestId);

internal sealed record ReasonRequest(string? Reason);

internal static class DocumentEndpoints
{
    public const string Tag = "Documents";

    /// <summary>أعمدة <see cref="Row"/>، والحالة من نسخة النتيجة الحالية.</summary>
    public const string Columns = """
        d.id, d.number, d.kind, d.snapshot->'result'->>'kind', d.student_id, s.legal_name::text, s.student_number, d.issued_at, d.issued_by IS NULL,
        CASE WHEN d.revoked_at IS NOT NULL THEN 'revoked'
             WHEN d.kind = 'result_notice' AND EXISTS (SELECT 1 FROM assessment.result r WHERE r.tenant_id = d.tenant_id AND r.release_id = d.release_id AND r.student_id = d.student_id AND r.version > d.result_version) THEN 'superseded'
             ELSE 'valid' END,
        d.revoke_reason, d.visible_to_guardian, d.snapshot->>'addressed_to'
        """;

    public const string From = "documents.document d JOIN student.student s ON s.tenant_id = d.tenant_id AND s.id = d.student_id";

    public static DocumentRow Row(Npgsql.NpgsqlDataReader r) => new(r.GetGuid(0), r.GetString(1), r.GetString(2), r.Str(3), r.GetGuid(4), r.Text(5), r.GetString(6), r.GetFieldValue<DateTimeOffset>(7), r.GetBoolean(8),
        r.GetString(9), r.Str(10), r.GetBoolean(11), r.Str(12));

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/documents", ListAsync).Returns<DocumentPage>("listDocuments", Tag).RequireFeature(DocumentsModule.Feature).RequirePermission(DocumentsModule.Read);
        endpoints.MapPost("/documents", IssueAsync).Returns<DocumentRow>("issueDocument", Tag, StatusCodes.Status201Created).RequireFeature(DocumentsModule.Feature).RequirePermission(DocumentsModule.Issue);
        endpoints.MapGet("/documents/{documentId:guid}/link", LinkAsync).Returns<FileLink>("getDocumentLink", Tag).RequireFeature(DocumentsModule.Feature).RequirePermission(DocumentsModule.Read);
        endpoints.MapPost("/documents/{documentId:guid}/revoke", RevokeAsync).Returns<DocumentRow>("revokeDocument", Tag).RequireFeature(DocumentsModule.Feature).RequirePermission(DocumentsModule.Manage);
        endpoints.MapGet("/students/{studentId:guid}/documents", OfStudentAsync).Returns<StudentDocuments>("getStudentDocuments", Tag).RequireFeature(DocumentsModule.Feature).RequirePermission(DocumentsModule.Read);
    }

    /// <summary>بحث باسم الطالب أو رقمه أو رقم الوثيقة.</summary>
    private static async Task<IResult> ListAsync(string? q, string? kind, int? page, [FromQuery(Name = "page_size")] int? pageSize, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        var (size, number) = (Math.Clamp(pageSize ?? 25, 1, 100), Math.Max(page ?? 1, 1));
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        const string Where = """
            WHERE ($1::text IS NULL OR s.legal_name::text ILIKE '%' || $1 || '%' OR s.student_number ILIKE $1 || '%' OR d.number ILIKE '%' || $1 || '%') AND ($2::text IS NULL OR d.kind = $2)
              AND ($3::uuid[] IS NULL OR EXISTS (SELECT 1 FROM student.enrollment e JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id
                                                 WHERE e.tenant_id = d.tenant_id AND e.student_id = d.student_id AND p.campus_unit_id = ANY($3)))
            """;
        object[] Args() => [Sql.Null(string.IsNullOrWhiteSpace(q) ? null : q.Trim()), Sql.Null(string.IsNullOrEmpty(kind) ? null : kind), Sql.Null(Reach.Campuses(user, DocumentsModule.Read))];
        var total = (await tx.Command($"SELECT count(*)::int FROM {From} {Where}", Args()).ListAsync(r => r.GetInt32(0), ct))[0];
        var items = await tx.Command($"SELECT {Columns} FROM {From} {Where} ORDER BY d.issued_at DESC, d.id DESC LIMIT $4 OFFSET $5", [.. Args(), size, (number - 1) * size]).ListAsync(Row, ct);
        return Results.Ok(new DocumentPage(items, total, number, size));
    }

    private static async Task<IResult> OfStudentAsync(Guid studentId, TenantDataSource db, IPublishedResults published, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        return await Reach.StudentAsync(tx, user, DocumentsModule.Read, studentId, ct) ? Results.Ok(await ReadAsync(tx, published, studentId, guardian: false, ct)) : ApiProblems.NotFound();
    }

    /// <summary>ولي الأمر يرى ما أُذن له به وما زال قائمًا، والموظف يرى الكل.</summary>
    public static async Task<StudentDocuments> ReadAsync(TenantTransaction tx, IPublishedResults published, Guid student, bool guardian, CancellationToken ct)
    {
        var documents = await tx.Command($"SELECT {Columns} FROM {From} WHERE d.student_id = $1 AND (NOT $2 OR (d.visible_to_guardian AND d.revoked_at IS NULL)) ORDER BY d.issued_at DESC, d.id DESC", student, guardian).ListAsync(Row, ct);
        var printed = (await tx.Command("SELECT release_id, result_version, id FROM documents.document WHERE student_id = $1 AND kind = 'result_notice' AND revoked_at IS NULL", student)
            .ListAsync(r => (Release: r.GetGuid(0), Version: (int)r.GetInt16(1), Id: r.GetGuid(2)), ct)).ToDictionary(p => (p.Release, p.Version), p => p.Id);
        var results = (await published.OfStudentAsync(tx, student, ct)).Select(r => new PrintableResult(r.ReleaseId, r.Detail.Kind, r.AcademicYear, r.TermCode, r.PublishedAt,
            printed.TryGetValue((r.ReleaseId, r.Version), out var id) ? id : null)).ToList();
        return new StudentDocuments(guardian ? [.. documents.Where(d => d.Status == "valid")] : documents, results);
    }

    private static async Task<IResult> IssueAsync(IssueDocumentRequest request, TenantDataSource db, DocumentIssuer issuer, DocumentNotices notices, HttpContext http, CancellationToken ct)
    {
        var errors = new Dictionary<string, string[]>();
        var (to, body) = (Clean(request.AddressedTo), new LocalizedText(Clean(request.Body?.Ar), Clean(request.Body?.En)));
        if (request.StudentId is null)
        {
            errors["student_id"] = ["Required."];
        }

        if (!DocumentKinds.All.Contains(request.Kind))
        {
            errors["kind"] = ["One of: " + string.Join(", ", DocumentKinds.All) + "."];
        }

        if ((request.Kind == DocumentKinds.ResultNotice) != request.ReleaseId is not null)
        {
            errors["release_id"] = ["The published result, for a result notice only."];
        }

        if (request.Kind == DocumentKinds.Statement ? body.Ar is not { Length: >= 10 and <= 1000 } || body.En?.Length > 1000 : body.IsValid)
        {
            errors["body"] = ["The Arabic text of a statement, 10 to 1000 characters."];
        }

        if (to?.Length > 120)
        {
            errors["addressed_to"] = ["At most 120 characters."];
        }

        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (!await Reach.StudentAsync(tx, user, DocumentsModule.Issue, request.StudentId!.Value, ct))
        {
            return ApiProblems.NotFound();
        }

        if (request.RequestId is { } requestId && (await tx.Command("SELECT 1 FROM documents.request WHERE id = $1 AND student_id = $2 AND kind = $3 AND status = 'open' FOR UPDATE", requestId, request.StudentId.Value, request.Kind!)
            .ListAsync(r => r.GetInt32(0), ct)).Count == 0)
        {
            return ApiProblems.Conflict("request_closed", "The request was already answered or cancelled.");
        }

        var issued = await issuer.IssueAsync(tx, new IssueOrder(request.StudentId.Value, request.Kind!, request.ReleaseId, to, body.IsValid ? body : null, request.RequestId is not null || request.VisibleToGuardian != false, user.ProfileId), null, ct);
        if (issued.Refusal is { } refusal)
        {
            return Refused(refusal);
        }

        if (request.RequestId is { } answered)
        {
            await tx.Command("""
                UPDATE documents.request SET status = 'issued', document_id = $2, handled_by = $3, handled_at = now(), notice_status = 'waiting', notice_next_at = now() WHERE id = $1
                """, answered, issued.DocumentId, user.ProfileId!.Value).RunAsync(ct);
        }

        if (issued.New)
        {
            await AuditTrail.RecordAsync(tx, user, "admin", $"documents.issue.{request.Kind}", "document", issued.DocumentId.ToString(), cancellationToken: ct);
        }

        var row = (await tx.Command($"SELECT {Columns} FROM {From} WHERE d.id = $1", issued.DocumentId).ListAsync(Row, ct))[0];
        await tx.CommitAsync(ct);
        notices.Wake();
        return Results.Created($"/documents/{issued.DocumentId}", row);
    }

    public static IResult Refused(string code) => code == "not_found" ? ApiProblems.NotFound() : ApiProblems.Conflict(code, "The document cannot be issued.");

    private static async Task<IResult> LinkAsync(Guid documentId, TenantDataSource db, IFileStore files, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var found = await tx.Command("SELECT student_id, file_id FROM documents.document WHERE id = $1", documentId).ListAsync(r => (Student: r.GetGuid(0), File: r.GetGuid(1)), ct);
        return found.Count == 0 || !await Reach.StudentAsync(tx, user, DocumentsModule.Read, found[0].Student, ct) ? ApiProblems.NotFound() : Results.Ok(files.Link(tx.Tenant, found[0].File));
    }

    /// <summary>الورقة قد تكون في يد جهة أخرى: الإلغاء يغيّر ما تقوله صفحة التحقق، ولا يمحو شيئًا.</summary>
    private static async Task<IResult> RevokeAsync(Guid documentId, ReasonRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        if (Clean(request.Reason) is not { Length: >= 5 and <= 300 } reason)
        {
            return ApiProblems.Invalid(new() { ["reason"] = ["5 to 300 characters."] });
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var found = await tx.Command("SELECT student_id, revoked_at IS NOT NULL FROM documents.document WHERE id = $1 FOR UPDATE", documentId).ListAsync(r => (Student: r.GetGuid(0), Revoked: r.GetBoolean(1)), ct);
        if (found.Count == 0 || !await Reach.StudentAsync(tx, user, DocumentsModule.Manage, found[0].Student, ct))
        {
            return ApiProblems.NotFound();
        }

        if (found[0].Revoked)
        {
            return ApiProblems.Conflict("document_revoked", "The document is already revoked.");
        }

        await tx.Command("UPDATE documents.document SET revoked_by = $2, revoked_at = now(), revoke_reason = $3 WHERE id = $1", documentId, user.ProfileId!.Value, reason).RunAsync(ct);
        await AuditTrail.RecordAsync(tx, user, "admin", "documents.revoke", "document", documentId.ToString(), cancellationToken: ct);
        var row = (await tx.Command($"SELECT {Columns} FROM {From} WHERE d.id = $1", documentId).ListAsync(Row, ct))[0];
        await tx.CommitAsync(ct);
        return Results.Ok(row);
    }

    public static string? Clean(string? text) => string.IsNullOrWhiteSpace(text) ? null : text.Trim();
}
