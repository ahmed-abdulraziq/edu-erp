using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Npgsql;

namespace EduErp.Sis.Documents;

/// <summary>Status: open أو issued أو declined أو cancelled.</summary>
internal sealed record DocumentRequestRow(
    Guid Id, Guid StudentId, LocalizedText StudentName, string StudentNumber, LocalizedText? Guardian, string Kind, string? AddressedTo, string? Note, string Status, DateTimeOffset CreatedAt, Guid? DocumentId, string? DeclineReason);

internal sealed record ChildDocuments(IReadOnlyList<DocumentRow> Documents, IReadOnlyList<PrintableResult> Results, IReadOnlyList<DocumentRequestRow> Requests);

internal sealed record NewDocumentRequest(string? Kind, string? AddressedTo, string? Note);

/// <summary>طلب الوثائق: ولي الأمر من التطبيق، وشؤون الطلاب تصدر أو تعتذر بسبب.</summary>
internal static class RequestEndpoints
{
    private const string Select = """
        SELECT q.id, q.student_id, s.legal_name::text, s.student_number, pe.display_name::text, q.kind, q.addressed_to, q.note, q.status, q.created_at, q.document_id, q.decline_reason
        FROM documents.request q JOIN student.student s ON s.tenant_id = q.tenant_id AND s.id = q.student_id
        LEFT JOIN ref.profile pr ON pr.tenant_id = q.tenant_id AND pr.profile_id = q.guardian_profile_id LEFT JOIN ref.person pe ON pe.person_id = pr.person_id
        """;

    private static DocumentRequestRow Row(NpgsqlDataReader r) => new(r.GetGuid(0), r.GetGuid(1), r.Text(2), r.GetString(3), r.IsDBNull(4) ? null : r.Text(4), r.GetString(5), r.Str(6), r.Str(7), r.GetString(8),
        r.GetFieldValue<DateTimeOffset>(9), r.Value<Guid>(10), r.Str(11));

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/document-requests", async (TenantDataSource db, HttpContext http, CancellationToken ct) =>
        {
            var user = CurrentUser.From(http.User);
            await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
            return Results.Ok(await tx.Command(Select + """
                 WHERE q.status = 'open' AND ($1::uuid[] IS NULL OR EXISTS (SELECT 1 FROM student.enrollment e JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id
                                                                           WHERE e.tenant_id = q.tenant_id AND e.student_id = q.student_id AND p.campus_unit_id = ANY($1)))
                ORDER BY q.created_at LIMIT 500
                """, Sql.Null(Reach.Campuses(user, DocumentsModule.Read))).ListAsync(Row, ct));
        }).Returns<IReadOnlyList<DocumentRequestRow>>("listDocumentRequests", DocumentEndpoints.Tag).RequireFeature(DocumentsModule.Feature).RequirePermission(DocumentsModule.Read);
        endpoints.MapPost("/document-requests/{requestId:guid}/decline", DeclineAsync).ReturnsNothing("declineDocumentRequest", DocumentEndpoints.Tag, StatusCodes.Status204NoContent)
            .RequireFeature(DocumentsModule.Feature).RequirePermission(DocumentsModule.Issue);

        My(endpoints.MapGet("/my/children/{studentId:guid}/documents", ChildAsync).Returns<ChildDocuments>("getMyChildDocuments", "Guardian"));
        My(endpoints.MapPost("/my/children/{studentId:guid}/document-requests", CreateAsync).Returns<DocumentRequestRow>("requestDocument", "Guardian", StatusCodes.Status201Created));
        My(endpoints.MapPost("/my/document-requests/{requestId:guid}/cancel", CancelAsync).ReturnsNothing("cancelDocumentRequest", "Guardian", StatusCodes.Status204NoContent));
        My(endpoints.MapPost("/my/children/{studentId:guid}/results/{releaseId:guid}/notice", NoticeAsync).Returns<FileLink>("openResultNotice", "Guardian")
            .WritableWhenReadOnly("يفتح إشعار نتيجة نُشرت؛ عرض لا تسجيل"));
        My(endpoints.MapGet("/my/documents/{documentId:guid}/link", LinkAsync).Returns<FileLink>("getMyDocumentLink", "Guardian"));

        static void My(RouteHandlerBuilder endpoint) => endpoint.RequireFeature("sis.parent_app").RequireFeature(DocumentsModule.Feature).RequirePermission("sis.child.read");
    }

    private static async Task<IResult> DeclineAsync(Guid requestId, ReasonRequest request, TenantDataSource db, DocumentNotices notices, HttpContext http, CancellationToken ct)
    {
        if (DocumentEndpoints.Clean(request.Reason) is not { Length: >= 5 and <= 300 } reason)
        {
            return ApiProblems.Invalid(new() { ["reason"] = ["5 to 300 characters."] });
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var student = await tx.Command("SELECT student_id FROM documents.request WHERE id = $1 FOR UPDATE", requestId).ListAsync(r => r.GetGuid(0), ct);
        if (student.Count == 0 || !await Reach.StudentAsync(tx, user, DocumentsModule.Issue, student[0], ct))
        {
            return ApiProblems.NotFound();
        }

        if (await tx.Command("""
            UPDATE documents.request SET status = 'declined', decline_reason = $2, handled_by = $3, handled_at = now(), notice_status = 'waiting', notice_next_at = now() WHERE id = $1 AND status = 'open'
            """, requestId, reason, user.ProfileId!.Value).RunAsync(ct) == 0)
        {
            return ApiProblems.Conflict("request_closed", "The request was already answered or cancelled.");
        }

        await AuditTrail.RecordAsync(tx, user, "admin", "documents.request_decline", "document_request", requestId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        notices.Wake();
        return Results.NoContent();
    }

    // ---------------------------------------------------------------- ولي الأمر

    private static async Task<IResult> ChildAsync(Guid studentId, TenantDataSource db, IPublishedResults published, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (!await Reach.ChildAsync(tx, user, studentId, ct))
        {
            return ApiProblems.NotFound();
        }

        var all = await DocumentEndpoints.ReadAsync(tx, published, studentId, guardian: true, ct);
        var requests = await tx.Command(Select + " WHERE q.student_id = $1 AND q.guardian_profile_id = $2 AND q.status <> 'cancelled' ORDER BY q.created_at DESC LIMIT 30", studentId, user.ProfileId!.Value).ListAsync(Row, ct);
        return Results.Ok(new ChildDocuments(all.Documents, all.Results, requests));
    }

    private static async Task<IResult> CreateAsync(Guid studentId, NewDocumentRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var (to, note) = (DocumentEndpoints.Clean(request.AddressedTo), DocumentEndpoints.Clean(request.Note));
        var errors = new Dictionary<string, string[]>();
        if (!DocumentKinds.Requested.Contains(request.Kind))
        {
            errors["kind"] = ["One of: " + string.Join(", ", DocumentKinds.Requested) + "."];
        }

        if (to?.Length > 120)
        {
            errors["addressed_to"] = ["At most 120 characters."];
        }

        if (note?.Length > 500 || (request.Kind == DocumentKinds.Statement && note is null))
        {
            errors["note"] = ["What the statement should say, at most 500 characters."];
        }

        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (!await Reach.ChildAsync(tx, user, studentId, ct))
        {
            return ApiProblems.NotFound();
        }

        var id = Guid.CreateVersion7();
        if (await tx.Command("""
            INSERT INTO documents.request (id, tenant_id, student_id, guardian_profile_id, kind, addressed_to, note) VALUES ($1, $2, $3, $4, $5, $6, $7) ON CONFLICT DO NOTHING
            """, id, tx.Tenant.Value, studentId, user.ProfileId!.Value, request.Kind!, Sql.Null(to), Sql.Null(note)).RunAsync(ct) == 0)
        {
            return ApiProblems.Conflict("request_open", "You already asked for this document.");
        }

        var row = (await tx.Command(Select + " WHERE q.id = $1", id).ListAsync(Row, ct))[0];
        await tx.CommitAsync(ct);
        return Results.Created($"/my/children/{studentId}/documents", row);
    }

    private static async Task<IResult> CancelAsync(Guid requestId, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await tx.Command("UPDATE documents.request SET status = 'cancelled', handled_at = now() WHERE id = $1 AND guardian_profile_id = $2 AND status = 'open'", requestId, user.ProfileId!.Value).RunAsync(ct) == 0)
        {
            return ApiProblems.NotFound();
        }

        await tx.CommitAsync(ct);
        return Results.NoContent();
    }

    /// <summary>إشعار نتيجة منشورة: يصدر أول مرة يُفتح، ثم هو نفسه بعدها.</summary>
    private static async Task<IResult> NoticeAsync(Guid studentId, Guid releaseId, TenantDataSource db, DocumentIssuer issuer, IFileStore files, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (!await Reach.ChildAsync(tx, user, studentId, ct))
        {
            return ApiProblems.NotFound();
        }

        var issued = await issuer.IssueAsync(tx, new IssueOrder(studentId, DocumentKinds.ResultNotice, releaseId), null, ct);
        if (issued.Refusal is not null)
        {
            return ApiProblems.NotFound();
        }

        if (issued.New)
        {
            await AuditTrail.RecordAsync(tx, user, "admin", "documents.issue.result_notice", "document", issued.DocumentId.ToString(), cancellationToken: ct);
        }

        await tx.CommitAsync(ct);
        return Results.Ok(files.Link(tx.Tenant, issued.FileId));
    }

    private static async Task<IResult> LinkAsync(Guid documentId, TenantDataSource db, IFileStore files, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var found = await tx.Command("SELECT student_id, file_id FROM documents.document WHERE id = $1 AND visible_to_guardian AND revoked_at IS NULL", documentId).ListAsync(r => (Student: r.GetGuid(0), File: r.GetGuid(1)), ct);
        return found.Count == 0 || !await Reach.ChildAsync(tx, user, found[0].Student, ct) ? ApiProblems.NotFound() : Results.Ok(files.Link(tx.Tenant, found[0].File));
    }
}
