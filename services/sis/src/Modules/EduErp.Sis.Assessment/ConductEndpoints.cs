using System.Globalization;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Assessment;

/// <summary>Attendance من الحضور آليًا: 100 ناقص درجة عن كل يوم بلا عذر. Saved: رُصد سلوكه، وإلا 80 الإيجابي وحدها.</summary>
internal sealed record ConductRow(Guid StudentId, LocalizedText Name, string StudentNumber, int AbsentDays, int Attendance, int Positive, int Distinguished, string? Note, bool Saved);

/// <summary>HasMarks فارغ للأول والثاني: وصف بالكلام في الملاحظة بلا درجة.</summary>
internal sealed record ConductSheet(Guid SectionId, string SectionCode, LocalizedText Grade, TermRef Term, bool HasMarks, bool Published, bool CanEdit, IReadOnlyList<ConductRow> Students);

internal sealed record ConductInput(Guid StudentId, int Positive, int Distinguished, string? Note);

internal sealed record SaveConductRequest(IReadOnlyList<ConductInput>? Students);

/// <summary>السلوك يرصده الوكيل، والمواظبة تُحسب من الحضور.</summary>
internal static class ConductEndpoints
{
    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/assessment/sections/{sectionId:guid}/terms/{termId:guid}/conduct", async (Guid sectionId, Guid termId, TenantDataSource db, HttpContext http, CancellationToken ct) =>
        {
            var user = CurrentUser.From(http.User);
            await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
            return await ReadAsync(tx, user, sectionId, termId, ct) is { } sheet ? Results.Ok(sheet) : ApiProblems.NotFound();
        }).Returns<ConductSheet>("getConductSheet", "Results").RequireFeature(AssessmentModule.Feature).RequirePermission(AssessmentModule.ReadAll);
        endpoints.MapPut("/assessment/sections/{sectionId:guid}/terms/{termId:guid}/conduct", SaveAsync)
            .Returns<ConductSheet>("saveConductSheet", "Results").RequireFeature(AssessmentModule.Feature).RequirePermission(AssessmentModule.Approve);
    }

    private static async Task<ConductSheet?> ReadAsync(TenantTransaction tx, CurrentUser user, Guid sectionId, Guid termId, CancellationToken ct)
    {
        if (await SectionScope.FindAsync(tx, user, sectionId, termId, ct) is not { } scope)
        {
            return null;
        }

        var roster = await SheetEndpoints.RosterAsync(tx, sectionId, scope.Term, ct);
        var book = await ResultBook.LoadAsync(tx, scope.GradeId, scope.Term, [.. roster.Select(s => s.Id)], ct);
        var published = await PublishedAsync(tx, sectionId, termId, ct);
        return new ConductSheet(sectionId, scope.Code, scope.Grade, TemplateEndpoints.Ref(scope.Term), book?.Rules.HasAverage ?? false, published,
            !published && book is not null && user.HasPermission(AssessmentModule.Approve), [.. roster.Select(s =>
            {
                var d = book?.DisciplineOf(s.Id, termId) ?? Discipline.None;
                return new ConductRow(s.Id, s.Name, s.Number, d.AbsentDays, d.Attendance, d.Positive, d.Distinguished, d.Note, d.ConductSaved);
            })]);
    }

    private static async Task<bool> PublishedAsync(TenantTransaction tx, Guid sectionId, Guid termId, CancellationToken ct) =>
        (await tx.Command("SELECT 1 FROM assessment.release WHERE section_id = $1 AND term_id = $2 AND kind = 'end'", sectionId, termId).ListAsync(_ => true, ct)).Count > 0;

    private static async Task<IResult> SaveAsync(Guid sectionId, Guid termId, SaveConductRequest request, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var rows = request.Students ?? [];
        for (var i = 0; i < rows.Count; i++)
        {
            if (rows[i].Positive is < 0 or > 80 || rows[i].Distinguished is < 0 or > 20 || (rows[i].Note?.Length ?? 0) > 300)
            {
                return ApiProblems.Invalid(new() { [string.Create(CultureInfo.InvariantCulture, $"students[{i}]")] = ["Positive 0-80, distinguished 0-20, a note up to 300 characters."] });
            }
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        if (await SectionScope.FindAsync(tx, user, sectionId, termId, ct) is not { } scope)
        {
            return ApiProblems.NotFound();
        }

        await SectionScope.LockAsync(tx, sectionId, termId, ct);
        if (await PublishedAsync(tx, sectionId, termId, ct))
        {
            return ApiProblems.Conflict("results_published", "The term result was already published.");
        }

        var roster = (await SheetEndpoints.RosterAsync(tx, sectionId, scope.Term, ct)).Select(s => s.Id).ToHashSet();
        if (rows.Count == 0 || rows.Any(r => !roster.Contains(r.StudentId)) || rows.Select(r => r.StudentId).Distinct().Count() != rows.Count)
        {
            return ApiProblems.Conflict("roster_changed", "The students of this section changed since it was opened.");
        }

        await tx.Command("""
            INSERT INTO assessment.conduct (tenant_id, term_id, student_id, positive, distinguished, note, saved_by)
            SELECT $1, $2, student, positive, distinguished, note, $3 FROM unnest($4::uuid[], $5::int[], $6::int[], $7::text[]) AS t (student, positive, distinguished, note)
            ON CONFLICT (tenant_id, term_id, student_id) DO UPDATE SET positive = EXCLUDED.positive, distinguished = EXCLUDED.distinguished, note = EXCLUDED.note, saved_by = EXCLUDED.saved_by, saved_at = now()
            WHERE (conduct.positive, conduct.distinguished, conduct.note) IS DISTINCT FROM (EXCLUDED.positive, EXCLUDED.distinguished, EXCLUDED.note)
            """, tx.Tenant.Value, termId, user.ProfileId!.Value, rows.Select(r => r.StudentId).ToArray(), rows.Select(r => r.Positive).ToArray(), rows.Select(r => r.Distinguished).ToArray(),
            Data.Texts(rows.Select(r => SheetEndpoints.Clean(r.Note)))).RunAsync(ct);
        await AuditTrail.RecordAsync(tx, user, "admin", "results.conduct_save", "section", sectionId.ToString(), cancellationToken: ct);
        var sheet = await ReadAsync(tx, user, sectionId, termId, ct);
        await tx.CommitAsync(ct);
        return Results.Ok(sheet);
    }
}

/// <summary>شعبة وفصل من عامها، في متناول من يعرض نتائج المدرسة أو فرعه.</summary>
internal sealed record SectionScope(Guid SectionId, string Code, Guid GradeId, LocalizedText Grade, Term Term)
{
    public static async Task<SectionScope?> FindAsync(TenantTransaction tx, CurrentUser user, Guid sectionId, Guid termId, CancellationToken ct)
    {
        var reach = Reach.Of(user);
        if (reach.Teacher is not null)
        {
            return null;
        }

        var found = await tx.Command("""
            SELECT s.code, s.grade_id, g.name::text FROM academic.section s JOIN academic.grade g ON g.tenant_id = s.tenant_id AND g.id = s.grade_id
            JOIN academic.term t ON t.tenant_id = s.tenant_id AND t.academic_year_id = s.academic_year_id
            WHERE s.id = $1 AND t.id = $2 AND ($3::uuid[] IS NULL OR s.campus_unit_id = ANY($3))
            """, sectionId, termId, Data.Null(reach.Campuses)).ListAsync(r => (Code: r.GetString(0), GradeId: r.GetGuid(1), Grade: r.Text(2)), ct);
        return found.Count == 0 ? null : new SectionScope(sectionId, found[0].Code, found[0].GradeId, found[0].Grade, (await Term.OfYearAsync(tx, termId, ct)).First(t => t.Id == termId));
    }

    /// <summary>النشر ورصد السلوك لا يتقاطعان.</summary>
    public static Task LockAsync(TenantTransaction tx, Guid sectionId, Guid termId, CancellationToken ct) =>
        tx.Command("SELECT pg_advisory_xact_lock(hashtextextended($1, 27))", $"{sectionId}:{termId}").RunAsync(ct);
}
