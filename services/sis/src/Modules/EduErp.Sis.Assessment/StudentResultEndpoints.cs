using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Assessment;

/// <summary>Corrected: عُدّلت بالزيادة بعد نشرها. PublishedAt آخر نسخة.</summary>
internal sealed record PublishedResult(Guid ReleaseId, string AcademicYear, TermRef Term, DateTimeOffset PublishedAt, bool Corrected, ResultDetail Result);

/// <summary>النتائج المنشورة وحدها، الأحدث أولًا. ما لم يُنشر لا يظهر منه شيء، ولا يُقال إن هناك ما ينتظر. والتراكمي والتطوع للثانوي وحده.</summary>
internal sealed record StudentResults(Guid StudentId, string Gender, IReadOnlyList<PublishedResult> Results, CumulativeAverage? Cumulative, VolunteerTotal? Volunteer);

/// <summary>نتائج الطالب الواحد: للإدارة من ملفه، ولولي أمره في التطبيق.</summary>
internal static class StudentResultEndpoints
{
    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/students/{studentId:guid}/results", (Guid studentId, TenantDataSource db, IPublishedResults published, HttpContext http, CancellationToken ct) => ReadAsync(studentId, guardian: false, db, published, http, ct))
            .Returns<StudentResults>("getStudentResults", "Results").RequireFeature(AssessmentModule.Feature).RequirePermission(AssessmentModule.ReadAll);
        endpoints.MapGet("/my/children/{studentId:guid}/results", (Guid studentId, TenantDataSource db, IPublishedResults published, HttpContext http, CancellationToken ct) => ReadAsync(studentId, guardian: true, db, published, http, ct))
            .Returns<StudentResults>("getMyChildResults", "Guardian").RequireFeature("sis.parent_app").RequireFeature(AssessmentModule.Feature).RequirePermission("sis.child.read");
        endpoints.MapGet("/student/results", async (TenantDataSource db, IPublishedResults published, IStudentPortal portal, HttpContext http, CancellationToken ct) =>
        {
            var user = CurrentUser.From(http.User);
            await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
            return await portal.FindAsync(tx, user.ProfileId!.Value, ct) is { } me ? await PublishedAsync(tx, me.Id, me.Gender, published, ct) : Results.Forbid();
        }).Returns<StudentResults>("getStudentSelfResults", "Student portal").RequireFeature("sis.student_portal").RequireFeature(AssessmentModule.Feature).RequirePermission("sis.self.read");
    }

    private static async Task<IResult> ReadAsync(Guid studentId, bool guardian, TenantDataSource db, IPublishedResults published, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var gender = await tx.Command("""
            SELECT s.gender FROM student.student s WHERE s.id = $1
              AND ($2::uuid IS NULL OR EXISTS (SELECT 1 FROM student.guardian_link g WHERE g.tenant_id = s.tenant_id AND g.student_id = s.id AND g.guardian_profile_id = $2
                                               AND g.valid_from <= (now() AT TIME ZONE 'Asia/Riyadh')::date AND (g.valid_to IS NULL OR g.valid_to > (now() AT TIME ZONE 'Asia/Riyadh')::date)))
              AND ($3::uuid[] IS NULL OR EXISTS (SELECT 1 FROM student.enrollment e JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id
                                                 WHERE e.tenant_id = s.tenant_id AND e.student_id = s.id AND p.campus_unit_id = ANY($3)))
            """, studentId, Sql.Null(guardian ? user.ProfileId : null), Sql.Null(guardian ? null : Reach.Of(user).Campuses)).ListAsync(r => r.GetString(0), ct);
        if (gender.Count == 0)
        {
            return ApiProblems.NotFound();
        }

        return await PublishedAsync(tx, studentId, gender[0], published, ct);
    }

    /// <summary>
    /// نتائج الطالب أولًا، ثم إعلان كل منها بمفتاحه. مدرسة تنشر لأول مرة لا تعرفها إحصاءات القاعدة بعد، وربط عادي
    /// كان يبدأ حينها بكل إعلانات المدرسة: عشرة أضعاف الزمن في يوم النتائج.
    /// </summary>
    private static async Task<IResult> PublishedAsync(TenantTransaction tx, Guid studentId, string gender, IPublishedResults published, CancellationToken ct)
    {
        var results = await tx.Command("""
            WITH mine AS MATERIALIZED (
                SELECT DISTINCT ON (release_id) tenant_id, release_id, version, published_at, detail FROM assessment.result WHERE student_id = $1 ORDER BY release_id, version DESC)
            SELECT l.id, y.code, t.id, t.code, t.starts_on, t.ends_on, r.published_at, r.version > 1, r.detail::text
            FROM mine r CROSS JOIN LATERAL (SELECT x.* FROM assessment.release x WHERE x.tenant_id = r.tenant_id AND x.id = r.release_id LIMIT 1) l
            JOIN academic.term t ON t.tenant_id = l.tenant_id AND t.id = l.term_id JOIN academic.academic_year y ON y.tenant_id = t.tenant_id AND y.id = t.academic_year_id
            ORDER BY l.published_at DESC
            """, studentId).ListAsync(r => new PublishedResult(r.GetGuid(0), r.GetString(1), new TermRef(r.GetGuid(2), r.GetString(3), r.GetFieldValue<DateOnly>(4), r.GetFieldValue<DateOnly>(5)),
                r.GetFieldValue<DateTimeOffset>(6), r.GetBoolean(7), ResultDetail.Parse(r.GetString(8))), ct);
        var record = await published.RecordAsync(tx, studentId, ct);
        return Results.Ok(new StudentResults(studentId, gender, results, record.Cumulative, record.Volunteer));
    }
}
