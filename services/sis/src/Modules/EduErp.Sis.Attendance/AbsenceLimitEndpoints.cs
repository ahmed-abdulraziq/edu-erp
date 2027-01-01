using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Attendance;

/// <summary>Absences أيام غياب بلا عذر في العام. Remaining أيام بقيت قبل أن يتجاوز، وصفر لمن بلغ الحد. Exceeded تجاوز 10%.</summary>
internal sealed record AbsenceLimitStudent(Guid StudentId, LocalizedText Name, string StudentNumber, LocalizedText Grade, string? Section, int Absences, decimal Share, int Remaining, bool Exceeded);

/// <summary>SchoolDays أيام العام كله، وLimit آخر يوم داخل الحد. HolidaysEntered: بلا إجازات في التقويم تزيد أيام العام فيتأخر التنبيه.</summary>
internal sealed record AbsenceLimits(string? YearCode, int SchoolDays, int Limit, bool HolidaysEntered, int Exceeded, int Near, IReadOnlyList<AbsenceLimitStudent> Students);

/// <summary>
/// من تجاوز غيابه بلا عذر 10% من أيام العام أو اقترب (assessment-rules-ar.md، القسم 5). اللائحة تمنع انتقاله، والمنصة تنبّه
/// المدرسة ولا تمنع أحدًا: القرار لها.
/// </summary>
internal static class AbsenceLimitEndpoints
{
    /// <summary>يظهر من بلغ هذا من الحد، فتدرك المدرسة أهله قبل التجاوز.</summary>
    private const decimal NearShare = 0.7m;

    public static void Map(IEndpointRouteBuilder endpoints) =>
        endpoints.MapGet("/attendance/absence-limits", async (TenantDataSource db, HttpContext http, CancellationToken ct) =>
        {
            var user = CurrentUser.From(http.User);
            await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
            return Results.Ok(await ReadAsync(tx, Reach.Of(user), ct));
        }).Returns<AbsenceLimits>("getAbsenceLimits", "Attendance").RequireFeature(AttendanceModule.Feature).RequirePermission(AttendanceModule.ReadAll);

    public static async Task<AbsenceLimits> ReadAsync(TenantTransaction tx, Reach reach, CancellationToken ct)
    {
        var year = await tx.Command("""
            SELECT y.id, y.code, (SELECT count(*)::int FROM academic.school_days(y.id)), EXISTS (SELECT 1 FROM academic.holiday h WHERE h.academic_year_id = y.id)
            FROM academic.academic_year y WHERE y.status = 'open'
            """).ListAsync(r => (Id: r.GetGuid(0), Code: r.GetString(1), Days: r.GetInt32(2), Holidays: r.GetBoolean(3)), ct);
        if (year is not [var open] || open.Days == 0)
        {
            return new AbsenceLimits(null, 0, 0, false, 0, 0, []);
        }

        var limit = open.Days / 10;
        // اليوم الواحد مرة، وحالته ما سُجّل أخيرًا إن انتقل بين شعبتين فيه، كما في ملفه ودرجة مواظبته
        var students = await tx.Command("""
            WITH absent AS (
                SELECT n.student_id, count(DISTINCT x.session_date)::int AS days
                FROM attendance.entry n JOIN attendance.session x ON x.tenant_id = n.tenant_id AND x.id = n.session_id
                JOIN academic.school_days($1) d ON d.day = x.session_date
                WHERE n.status = 'absent' AND x.period IS NULL AND NOT EXISTS (
                    SELECT 1 FROM attendance.entry o JOIN attendance.session y ON y.tenant_id = o.tenant_id AND y.id = o.session_id
                    WHERE o.tenant_id = n.tenant_id AND o.student_id = n.student_id AND y.session_date = x.session_date AND y.period IS NULL AND (y.recorded_at, y.id) > (x.recorded_at, x.id))
                GROUP BY n.student_id HAVING count(DISTINCT x.session_date) >= $2)
            SELECT s.id, s.legal_name::text, s.student_number, g.name::text, c.code, a.days
            FROM absent a JOIN student.student s ON s.id = a.student_id AND s.status = 'enrolled'
            JOIN student.enrollment e ON e.tenant_id = s.tenant_id AND e.student_id = s.id AND e.academic_year_id = $1 AND e.ended_on IS NULL
            JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id AND p.valid_to IS NULL
            JOIN academic.grade g ON g.tenant_id = p.tenant_id AND g.id = p.grade_id LEFT JOIN academic.section c ON c.tenant_id = p.tenant_id AND c.id = p.section_id
            WHERE $3::uuid[] IS NULL OR p.campus_unit_id = ANY($3)
            ORDER BY a.days DESC, s.legal_name->>'ar', s.student_number
            """, open.Id, Math.Max(1, (int)Math.Ceiling(limit * NearShare)), Sql.Null(reach.Campuses))
            .ListAsync(r => new AbsenceLimitStudent(r.GetGuid(0), r.Text(1), r.GetString(2), r.Text(3), r.Str(4), r.GetInt32(5), decimal.Round((decimal)r.GetInt32(5) / open.Days, 4),
                Math.Max(0, limit - r.GetInt32(5)), r.GetInt32(5) * 10 > open.Days), ct);
        var exceeded = students.Count(s => s.Exceeded);
        return new AbsenceLimits(open.Code, open.Days, limit, open.Holidays, exceeded, students.Count - exceeded, students);
    }
}
