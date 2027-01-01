using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using NpgsqlTypes;

namespace EduErp.Sis.Attendance;

internal sealed record AttendanceTeacher(Guid ProfileId, LocalizedText Name);

/// <summary>CanRecord: للمستخدم أن يسجّل هذه الشعبة في هذا اليوم. رائد الفصل يسجّلها، ومن بعده الإدارة.
/// MinutesLate: كم مضى على موعد التسجيل ولم تُسجَّل بعد؛ فارغ إن سُجّلت أو لم يحن الموعد. RemindedAt آخر تذكير لمعلمها عن هذا اليوم.</summary>
internal sealed record SectionDay(
    Guid SectionId, string Code, LocalizedText Grade, Guid? CampusUnitId, string? Gender, AttendanceTeacher? Homeroom, int Students,
    bool Recorded, DateTimeOffset? RecordedAt, int Present, int Absent, int Late, int Excused, bool CanRecord,
    int? MinutesLate, DateTimeOffset? RemindedAt);

/// <summary>الأعداد للشعب المسجلة وحدها. Attended: حاضر أو متأخر.</summary>
internal sealed record AttendanceTotals(int Sections, int RecordedSections, int Students, int Attended, int Absent, int Late, int Excused);

internal sealed record AttendanceDay(DateOnly Date, DateOnly Today, LocalizedText Hijri, bool InYear, bool IsSchoolDay, LocalizedText? Holiday, TimeOnly RecordBy, AttendanceTotals Totals, IReadOnlyList<SectionDay> Sections);

/// <summary>يوم الحضور: شعب المعلم، أو شعب المدرسة كلها لمن يملك عرضها، وما سُجّل منها.</summary>
internal static class DayEndpoints
{
    public static void Map(IEndpointRouteBuilder endpoints) =>
        endpoints.MapGet("/attendance/sections", async (DateOnly? date, TenantDataSource db, HttpContext http, CancellationToken ct) =>
        {
            var user = CurrentUser.From(http.User);
            await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
            var day = await SchoolDay.ReadAsync(tx, date, ct);
            var sections = await ReadAsync(tx, day, user, null, ct);
            return Results.Ok(new AttendanceDay(day.Date, day.Today, DualDate.HijriLocalized(day.Date), day.InYear, day.IsSchoolDay, day.Holiday, day.RecordBy, Totals(sections), sections));
        }).Returns<AttendanceDay>("listAttendanceSections", "Attendance").RequireFeature(AttendanceModule.Feature).RequireAnyPermission(AttendanceModule.Write, AttendanceModule.ReadAll);

    public static AttendanceTotals Totals(List<SectionDay> sections)
    {
        var recorded = sections.Where(s => s.Recorded).ToList();
        return new AttendanceTotals(sections.Count, recorded.Count, recorded.Sum(s => s.Present + s.Absent + s.Late + s.Excused), recorded.Sum(s => s.Present + s.Late),
            recorded.Sum(s => s.Absent), recorded.Sum(s => s.Late), recorded.Sum(s => s.Excused));
    }

    /// <summary>شعب اليوم في متناول المستخدم، أو واحدة منها. شعبة بلا طلاب ولا جلسة لا تُعرض.
    /// كل شعبة تُقرأ بفهرسها (LATERAL): الصباح أول كتابة في اليوم، وإحصاءات القاعدة لا تعرفه بعد، فخطة تعتمد عليها تبطئ عشر مرات.</summary>
    public static Task<List<SectionDay>> ReadAsync(TenantTransaction tx, SchoolDay day, CurrentUser user, Guid? only, CancellationToken ct)
    {
        var reach = Reach.Of(user);
        return ReadAsync(tx, day, reach, user.HasPermission(AttendanceModule.Write) && day.InYear && day.Holiday is null && day.Date <= day.Today && (!reach.OnlyToday || day.Date == day.Today), only, ct);
    }

    public static async Task<List<SectionDay>> ReadAsync(TenantTransaction tx, SchoolDay day, Reach reach, bool writes, Guid? only, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            WITH mine AS MATERIALIZED (
                SELECT s.id, s.tenant_id, s.code, s.campus_unit_id, s.gender, s.grade_id, h.teacher_profile_id AS homeroom
                FROM academic.section s
                LEFT JOIN academic.teaching_assignment h ON h.tenant_id = s.tenant_id AND h.section_id = s.id AND h.is_homeroom
                WHERE s.academic_year_id = $1 AND ($5::uuid IS NULL OR s.id = $5) AND ($3::uuid[] IS NULL OR s.campus_unit_id = ANY($3))
                  AND ($4::uuid IS NULL OR EXISTS (SELECT 1 FROM academic.teaching_assignment a WHERE a.tenant_id = s.tenant_id AND a.section_id = s.id AND a.teacher_profile_id = $4))
            )
            SELECT m.id, m.code, g.name::text, m.campus_unit_id, m.gender, m.homeroom, (SELECT pe.display_name::text FROM ref.person pe WHERE pe.person_id = pr.person_id), r.students,
                   d.saved_at, c.present, c.absent, c.late, c.excused,
                   $4::uuid IS NULL OR m.homeroom IS NULL OR m.homeroom = $4, z.reminded_at
            FROM mine m JOIN academic.grade g ON g.tenant_id = m.tenant_id AND g.id = m.grade_id
            CROSS JOIN LATERAL (
                SELECT count(*)::int AS students
                FROM student.placement p JOIN student.enrollment e ON e.tenant_id = p.tenant_id AND e.id = p.enrollment_id
                WHERE p.tenant_id = m.tenant_id AND p.section_id = m.id AND p.valid_from <= $2 AND (p.valid_to IS NULL OR p.valid_to > $2)
                  AND e.enrolled_on <= $2 AND (e.ended_on IS NULL OR e.ended_on > $2)) r
            LEFT JOIN LATERAL (
                SELECT x.id, coalesce(x.updated_at, x.recorded_at) AS saved_at FROM attendance.session x
                WHERE x.tenant_id = m.tenant_id AND x.section_id = m.id AND x.session_date = $2 AND x.period IS NULL LIMIT 1) d ON true
            LEFT JOIN LATERAL (
                SELECT count(*) FILTER (WHERE n.status = 'present')::int AS present, count(*) FILTER (WHERE n.status = 'absent')::int AS absent,
                       count(*) FILTER (WHERE n.status = 'late')::int AS late, count(*) FILTER (WHERE n.status = 'excused')::int AS excused
                FROM attendance.entry n WHERE n.tenant_id = m.tenant_id AND n.session_id = d.id) c ON true
            LEFT JOIN LATERAL (
                SELECT max(b.requested_at) AS reminded_at FROM attendance.reminder b WHERE b.tenant_id = m.tenant_id AND b.section_id = m.id AND b.reminder_date = $2) z ON true
            LEFT JOIN ref.profile pr ON pr.tenant_id = m.tenant_id AND pr.profile_id = m.homeroom
            WHERE r.students > 0 OR d.saved_at IS NOT NULL OR $4::uuid IS NOT NULL OR $5::uuid IS NOT NULL
            ORDER BY g.grade_order, m.code
            """);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)day.YearId ?? DBNull.Value);
        cmd.Parameters.AddWithValue(day.Date);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Array | NpgsqlDbType.Uuid, (object?)reach.Campuses ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)reach.Teacher ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)only ?? DBNull.Value);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var sections = new List<SectionDay>();
        while (await reader.ReadAsync(ct))
        {
            var saved = reader.IsDBNull(8) ? (DateTimeOffset?)null : reader.GetFieldValue<DateTimeOffset>(8);
            sections.Add(new SectionDay(reader.GetGuid(0), reader.GetString(1), LocalizedText.FromJson(reader.GetString(2)), reader.IsDBNull(3) ? null : reader.GetGuid(3),
                reader.IsDBNull(4) ? null : reader.GetString(4),
                reader.IsDBNull(5) ? null : new AttendanceTeacher(reader.GetGuid(5), reader.IsDBNull(6) ? new LocalizedText(null, null) : LocalizedText.FromJson(reader.GetString(6))),
                reader.GetInt32(7), saved is not null, saved, reader.GetInt32(9), reader.GetInt32(10), reader.GetInt32(11), reader.GetInt32(12), writes && reader.GetBoolean(13),
                saved is null && reader.GetInt32(7) > 0 ? day.MinutesLate : null, reader.IsDBNull(14) ? null : reader.GetFieldValue<DateTimeOffset>(14)));
        }

        return sections;
    }
}
