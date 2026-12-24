using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Assessment;

/// <summary>Status: none لم يبدأ، أو open يُرصد، أو returned أُعيد بملاحظة، أو submitted ينتظر الاعتماد، أو approved. Entered من Expected خانة (طلاب × خانات) ما دام لم يُرفع.</summary>
internal sealed record SheetState(string Status, int Entered, int Expected, DateTimeOffset? At);

/// <summary>Mid فارغ إن لم تكن للمادة خانات أثناء الفصل. Mine: المستخدم معلم هذه المادة في هذه الشعبة، فله أن يرصد.</summary>
internal sealed record OverviewSubject(Guid PlanId, Guid SubjectId, LocalizedText Subject, string Model, LocalizedText? Teacher, bool Mine, SheetState? Mid, SheetState End);

internal sealed record OverviewRelease(string Kind, DateTimeOffset PublishedAt, int Students);

/// <summary>Retakes: ما يُختبر في الدور الثاني لهذه النتيجة، وRetakesApproved ما اعتُمد منه. ConductMissing: طلاب لم يُرصد سلوكهم فيُحسب 80.</summary>
internal sealed record OverviewSection(
    Guid SectionId, string Code, string Gender, Guid GradeId, LocalizedText Grade, int Students, int ConductMissing, int MissingPeriods, IReadOnlyList<OverviewSubject> Subjects, IReadOnlyList<OverviewRelease> Releases,
    int Retakes, int RetakesApproved, int Carries, int CarriesApproved);

internal sealed record ResultsOverview(TermRef Term, IReadOnlyList<TermRef> Terms, bool IsLastTerm, IReadOnlyList<OverviewSection> Sections);

/// <summary>شعب الفصل ومواده وحالة كل كشف: مواد المعلم وحدها، أو المدرسة لمن يعرضها.</summary>
internal static class OverviewEndpoints
{
    public static void Map(IEndpointRouteBuilder endpoints) =>
        endpoints.MapGet("/assessment/overview", async (Guid? term_id, TenantDataSource db, HttpContext http, CancellationToken ct) =>
        {
            var user = CurrentUser.From(http.User);
            await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
            var terms = await Term.OfYearAsync(tx, term_id, ct);
            return Term.Pick(terms, term_id) is { } term
                ? Results.Ok(new ResultsOverview(TemplateEndpoints.Ref(term), [.. terms.Select(TemplateEndpoints.Ref)], term.IsLast, await ReadAsync(tx, term, user, null, ct)))
                : ApiProblems.NotFound("no_terms");
        }).Returns<ResultsOverview>("getResultsOverview", "Results").RequireFeature(AssessmentModule.Feature).RequireAnyPermission(AssessmentModule.Write, AssessmentModule.ReadAll);

    public static async Task<List<OverviewSection>> ReadAsync(TenantTransaction tx, Term term, CurrentUser user, Guid? only, CancellationToken ct)
    {
        var reach = Reach.Of(user);
        var sections = await tx.Command("""
            SELECT s.id, s.code, g.id, g.name::text, r.students, r.conduct, q.retakes, q.done, q.carries, q.carries_done, coalesce(o.has_average, false), s.gender
            FROM academic.section s JOIN academic.grade g ON g.tenant_id = s.tenant_id AND g.id = s.grade_id
            LEFT JOIN assessment.policy o ON o.tenant_id = s.tenant_id AND o.grade_id = s.grade_id AND o.academic_year_id = s.academic_year_id
            CROSS JOIN LATERAL (
                SELECT count(*)::int AS students, count(c.student_id)::int AS conduct
                FROM student.placement p JOIN student.enrollment e ON e.tenant_id = p.tenant_id AND e.id = p.enrollment_id
                LEFT JOIN assessment.conduct c ON c.tenant_id = e.tenant_id AND c.term_id = $6 AND c.student_id = e.student_id
                WHERE p.tenant_id = s.tenant_id AND p.section_id = s.id AND p.valid_from <= $2 AND (p.valid_to IS NULL OR p.valid_to > $2) AND e.enrolled_on <= $2 AND (e.ended_on IS NULL OR e.ended_on > $2)) r
            CROSS JOIN LATERAL (
                SELECT count(*) FILTER (WHERE k.round = 'second')::int AS retakes, count(*) FILTER (WHERE k.round = 'second' AND k.status = 'approved')::int AS done,
                       count(*) FILTER (WHERE k.round = 'carry')::int AS carries, count(*) FILTER (WHERE k.round = 'carry' AND k.status = 'approved')::int AS carries_done
                FROM assessment.retake k WHERE k.tenant_id = s.tenant_id AND k.section_id = s.id AND k.release_term_id = $6) q
            WHERE s.academic_year_id = $1 AND g.grade_order > 0 AND ($3::uuid[] IS NULL OR s.campus_unit_id = ANY($3)) AND ($5::uuid IS NULL OR s.id = $5)
              AND ($4::uuid IS NULL OR EXISTS (SELECT 1 FROM academic.teaching_assignment a WHERE a.tenant_id = s.tenant_id AND a.section_id = s.id AND a.teacher_profile_id = $4 AND a.subject_id IS NOT NULL))
            ORDER BY g.grade_order, s.code
            """, term.YearId, term.AsOf, Data.Null(reach.Campuses), Data.Null(reach.Teacher), Data.Null(only), term.Id)
            .ListAsync(r => (Id: r.GetGuid(0), Code: r.GetString(1), GradeId: r.GetGuid(2), Grade: r.Text(3), Students: r.GetInt32(4), Conduct: r.GetInt32(5),
                Retakes: (r.GetInt32(6), r.GetInt32(7), r.GetInt32(8), r.GetInt32(9)), HasAverage: r.GetBoolean(10), Gender: r.GetString(11)), ct);
        var ids = sections.Select(s => s.Id).ToArray();

        var subjects = (await tx.Command("""
            SELECT s.id, p.id, p.subject_id, j.name::text, p.model, t.teacher_profile_id, t.name::text, p.weekly_periods IS NULL AND p.in_average AND p.model <> 'levels',
                   i.mid, i.fin, m.status, m.returned_at IS NOT NULL, m.at, mc.n, e.status, e.returned_at IS NOT NULL, e.at, ec.n
            FROM unnest($1::uuid[]) AS x (id) JOIN academic.section s ON s.id = x.id
            JOIN assessment.plan p ON p.tenant_id = s.tenant_id AND p.term_id = $2 AND p.grade_id = s.grade_id
            JOIN academic.subject j ON j.tenant_id = p.tenant_id AND j.id = p.subject_id
            CROSS JOIN LATERAL (SELECT count(*) FILTER (WHERE i.part = 'mid')::int AS mid, count(*) FILTER (WHERE i.part = 'end')::int AS fin FROM assessment.item i WHERE i.tenant_id = p.tenant_id AND i.plan_id = p.id) i
            LEFT JOIN LATERAL (
                SELECT a.teacher_profile_id, pe.display_name AS name FROM academic.teaching_assignment a
                LEFT JOIN ref.profile pr ON pr.tenant_id = a.tenant_id AND pr.profile_id = a.teacher_profile_id LEFT JOIN ref.person pe ON pe.person_id = pr.person_id
                WHERE a.tenant_id = s.tenant_id AND a.section_id = s.id AND a.subject_id = p.subject_id LIMIT 1) t ON true
            LEFT JOIN LATERAL (SELECT z.id, z.status, z.returned_at, coalesce(z.approved_at, z.submitted_at, z.saved_at) AS at FROM assessment.sheet z
                WHERE z.tenant_id = s.tenant_id AND z.section_id = s.id AND z.plan_id = p.id AND z.part = 'mid') m ON true
            LEFT JOIN LATERAL (SELECT z.id, z.status, z.returned_at, coalesce(z.approved_at, z.submitted_at, z.saved_at) AS at FROM assessment.sheet z
                WHERE z.tenant_id = s.tenant_id AND z.section_id = s.id AND z.plan_id = p.id AND z.part = 'end') e ON true
            LEFT JOIN LATERAL (SELECT count(*)::int AS n FROM assessment.score c WHERE m.status = 'open' AND c.tenant_id = s.tenant_id AND c.sheet_id = m.id) mc ON true
            LEFT JOIN LATERAL (SELECT count(*)::int AS n FROM assessment.score c WHERE e.status = 'open' AND c.tenant_id = s.tenant_id AND c.sheet_id = e.id) ec ON true
            WHERE $3::uuid IS NULL OR t.teacher_profile_id = $3
            ORDER BY p.position
            """, ids, term.Id, Data.Null(reach.Teacher)).ListAsync(r => (Section: r.GetGuid(0), NoPeriods: r.GetBoolean(7), Counts: (Mid: r.GetInt32(8), End: r.GetInt32(9)),
                Row: (Plan: r.GetGuid(1), Subject: r.GetGuid(2), Name: r.Text(3), Model: r.GetString(4), Teacher: r.Value<Guid>(5), TeacherName: r.IsDBNull(6) ? null : r.Text(6)),
                Mid: (Status: r.Str(10), Returned: r.GetBoolean(11), At: r.Value<DateTimeOffset>(12), Entered: r.GetInt32(13)),
                End: (Status: r.Str(14), Returned: r.GetBoolean(15), At: r.Value<DateTimeOffset>(16), Entered: r.GetInt32(17))), ct)).ToLookup(x => x.Section);

        var releases = (await tx.Command("SELECT section_id, kind, published_at, student_count FROM assessment.release WHERE term_id = $1 AND section_id = ANY($2) ORDER BY published_at", term.Id, ids)
            .ListAsync(r => (Section: r.GetGuid(0), Release: new OverviewRelease(r.GetString(1), r.GetFieldValue<DateTimeOffset>(2), r.GetInt32(3))), ct)).ToLookup(x => x.Section, x => x.Release);

        return [.. sections.Where(s => s.Students > 0 || subjects[s.Id].Any(x => x.Mid.Status is not null || x.End.Status is not null)).Select(s => new OverviewSection(
            s.Id, s.Code, s.Gender, s.GradeId, s.Grade, s.Students, s.HasAverage ? s.Students - s.Conduct : 0, s.HasAverage ? subjects[s.Id].Count(x => x.NoPeriods) : 0,
            [.. subjects[s.Id].Select(x => new OverviewSubject(x.Row.Plan, x.Row.Subject, x.Row.Name, x.Row.Model, x.Row.TeacherName, x.Row.Teacher == user.ProfileId && user.HasPermission(AssessmentModule.Write),
                x.Counts.Mid == 0 ? null : State(x.Mid, x.Counts.Mid * s.Students), State(x.End, x.Counts.End * s.Students)))],
            [.. releases[s.Id]], s.Retakes.Item1, s.Retakes.Item2, s.Retakes.Item3, s.Retakes.Item4))];

        static SheetState State((string? Status, bool Returned, DateTimeOffset? At, int Entered) x, int expected) =>
            new(x.Status is null ? "none" : x is { Status: "open", Returned: true } ? "returned" : x.Status, x.Status is "submitted" or "approved" ? expected : x.Entered, expected, x.At);
    }
}
