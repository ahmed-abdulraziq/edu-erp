using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Documents;

/// <summary>SectionId فارغ: الصف كله. TermId لإشعارات النتائج، وCoursework لأعمال الفصل بدل نتيجته.</summary>
internal sealed record BatchRequest(string? Kind, Guid? GradeId, Guid? SectionId, Guid? TermId, bool? Coursework);

/// <summary>Reason: no_result أو left.</summary>
internal sealed record SkippedStudent(Guid StudentId, LocalizedText Name, string Reason);

/// <summary>Status: waiting يُصدر الآن، أو ready، أو failed. CanDownload: الملف الواحد للطباعة جاهز ولم تنته مدته.</summary>
internal sealed record BatchRow(
    Guid Id, string Kind, bool Coursework, LocalizedText Grade, string? SectionCode, string? TermCode, string Status, int Total, int Done, int Skipped, DateTimeOffset CreatedAt, bool CanDownload, IReadOnlyList<SkippedStudent> SkippedStudents);

/// <summary>إصدار لشعبة أو صف كامل: يُسجَّل هنا ويُنفَّذ في الخلفية.</summary>
internal static class BatchEndpoints
{
    private const int MaxStudents = 1000;

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapPost("/document-batches", CreateAsync).Returns<BatchRow>("createDocumentBatch", DocumentEndpoints.Tag, StatusCodes.Status201Created)
            .RequireFeature(DocumentsModule.Feature).RequirePermission(DocumentsModule.Issue);
        endpoints.MapGet("/document-batches", async (TenantDataSource db, HttpContext http, CancellationToken ct) =>
        {
            var user = CurrentUser.From(http.User);
            await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
            return Results.Ok(await ReadAsync(tx, user, null, ct));
        }).Returns<IReadOnlyList<BatchRow>>("listDocumentBatches", DocumentEndpoints.Tag).RequireFeature(DocumentsModule.Feature).RequirePermission(DocumentsModule.Read);
        endpoints.MapGet("/document-batches/{batchId:guid}/link", LinkAsync).Returns<FileLink>("getDocumentBatchLink", DocumentEndpoints.Tag).RequireFeature(DocumentsModule.Feature).RequirePermission(DocumentsModule.Read);
    }

    private static async Task<List<BatchRow>> ReadAsync(TenantTransaction tx, CurrentUser user, Guid? only, CancellationToken ct)
    {
        // من نطاقه فروع يرى دفعات شعبها
        var rows = await tx.Command("""
            SELECT b.id, b.kind, b.coursework, g.name::text, s.code, t.code, b.status, b.total, b.done, b.skipped, b.created_at, f.id IS NOT NULL
            FROM documents.batch b JOIN academic.grade g ON g.tenant_id = b.tenant_id AND g.id = b.grade_id LEFT JOIN academic.section s ON s.tenant_id = b.tenant_id AND s.id = b.section_id
            LEFT JOIN academic.term t ON t.tenant_id = b.tenant_id AND t.id = b.term_id
            LEFT JOIN files.file f ON f.tenant_id = b.tenant_id AND f.id = b.file_id AND f.deleted_at IS NULL AND f.expires_at > now()
            WHERE ($1::uuid IS NULL OR b.id = $1) AND ($2::uuid[] IS NULL OR s.campus_unit_id = ANY($2)) ORDER BY b.created_at DESC LIMIT 20
            """, Sql.Null(only), Sql.Null(Reach.Campuses(user, DocumentsModule.Read)))
            .ListAsync(r => new BatchRow(r.GetGuid(0), r.GetString(1), r.GetBoolean(2), r.Text(3), r.Str(4), r.Str(5), r.GetString(6), r.GetInt32(7), r.GetInt32(8), r.GetInt32(9), r.GetFieldValue<DateTimeOffset>(10), r.GetBoolean(11), []), ct);
        var skipped = (await tx.Command("""
            SELECT i.batch_id, s.id, s.legal_name::text, i.skipped FROM documents.batch_item i JOIN student.student s ON s.tenant_id = i.tenant_id AND s.id = i.student_id
            WHERE i.batch_id = ANY($1) AND i.skipped IS NOT NULL ORDER BY i.position
            """, rows.Where(r => r.Skipped > 0).Select(r => r.Id).ToArray()).ListAsync(r => (Batch: r.GetGuid(0), Student: new SkippedStudent(r.GetGuid(1), r.Text(2), r.GetString(3))), ct)).ToLookup(x => x.Batch, x => x.Student);
        return [.. rows.Select(r => r with { SkippedStudents = [.. skipped[r.Id].Take(50)] })];
    }

    private static async Task<IResult> CreateAsync(BatchRequest request, TenantDataSource db, BatchJob job, HttpContext http, CancellationToken ct)
    {
        var errors = new Dictionary<string, string[]>();
        if (!DocumentKinds.Batched.Contains(request.Kind))
        {
            errors["kind"] = ["One of: " + string.Join(", ", DocumentKinds.Batched) + "."];
        }

        if (request.GradeId is null)
        {
            errors["grade_id"] = ["Required."];
        }

        if ((request.Kind == DocumentKinds.ResultNotice) != request.TermId is not null)
        {
            errors["term_id"] = ["The term, for result notices only."];
        }

        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        await tx.Command("SELECT pg_advisory_xact_lock(hashtextextended($1, 29))", tx.Tenant.Value.ToString()).RunAsync(ct);
        // عام الفصل للنتائج، وإلا العام المفتوح. وآخر تسكين لكل طالب في عامه، ومن انسحب أو نُقل لا يدخل
        var students = await tx.Command("""
            SELECT x.student_id FROM (
                SELECT DISTINCT ON (e.student_id) e.student_id, p.grade_id, p.section_id, p.campus_unit_id, s.code, st.legal_name->>'ar' AS name, st.student_number
                FROM student.enrollment e JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id JOIN student.student st ON st.tenant_id = e.tenant_id AND st.id = e.student_id
                LEFT JOIN academic.section s ON s.tenant_id = p.tenant_id AND s.id = p.section_id
                WHERE e.academic_year_id = coalesce((SELECT academic_year_id FROM academic.term WHERE id = $3), (SELECT id FROM academic.academic_year WHERE status = 'open'))
                  AND (e.end_reason IS NULL OR e.end_reason IN ('year_closed', 'graduated'))
                ORDER BY e.student_id, p.valid_from DESC) x
            WHERE x.grade_id = $1 AND ($2::uuid IS NULL OR x.section_id = $2) AND ($4::uuid[] IS NULL OR x.campus_unit_id = ANY($4))
            ORDER BY x.code NULLS LAST, x.name, x.student_number
            """, request.GradeId!.Value, Sql.Null(request.SectionId), Sql.Null(request.TermId), Sql.Null(Reach.Campuses(user, DocumentsModule.Issue))).ListAsync(r => r.GetGuid(0), ct);
        if (students.Count is 0 or > MaxStudents)
        {
            return ApiProblems.Conflict(students.Count == 0 ? "batch_empty" : "batch_too_large", "No students, or more than a thousand.");
        }

        if ((await tx.Command("""
            SELECT 1 FROM documents.batch WHERE status = 'waiting' AND kind = $1 AND grade_id = $2 AND section_id IS NOT DISTINCT FROM $3 AND term_id IS NOT DISTINCT FROM $4 AND coursework = $5
            """, request.Kind!, request.GradeId.Value, Sql.Null(request.SectionId), Sql.Null(request.TermId), request.Coursework == true).ListAsync(r => r.GetInt32(0), ct)).Count > 0)
        {
            return ApiProblems.Conflict("batch_running", "The same documents are being issued now.");
        }

        var id = Guid.CreateVersion7();
        await tx.Command("INSERT INTO documents.batch (id, tenant_id, kind, grade_id, section_id, term_id, coursework, total, created_by) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)",
            id, tx.Tenant.Value, request.Kind!, request.GradeId.Value, Sql.Null(request.SectionId), Sql.Null(request.TermId), request.Coursework == true, students.Count, user.ProfileId!.Value).RunAsync(ct);
        await tx.Command("INSERT INTO documents.batch_item (tenant_id, batch_id, position, student_id) SELECT $1, $2, x.n, x.id FROM unnest($3::uuid[]) WITH ORDINALITY AS x (id, n)",
            tx.Tenant.Value, id, students.ToArray()).RunAsync(ct);
        await AuditTrail.RecordAsync(tx, user, "admin", $"documents.batch.{request.Kind}", "document_batch", id.ToString(), cancellationToken: ct);
        var row = (await ReadAsync(tx, user, id, ct)).FirstOrDefault();
        await tx.CommitAsync(ct);
        job.Wake();
        return Results.Created($"/document-batches/{id}", row);
    }

    private static async Task<IResult> LinkAsync(Guid batchId, TenantDataSource db, IFileStore files, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var batch = (await ReadAsync(tx, user, batchId, ct)).FirstOrDefault();
        return batch is not { CanDownload: true } ? ApiProblems.NotFound()
            : Results.Ok(files.Link(tx.Tenant, (await tx.Command("SELECT file_id FROM documents.batch WHERE id = $1", batchId).ListAsync(r => r.GetGuid(0), ct))[0]));
    }
}
