using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using NpgsqlTypes;

namespace EduErp.Sis.Attendance;

internal sealed record AttendanceCounts(int Days, int Present, int Absent, int Late, int Excused);

internal sealed record AttendanceEntryDay(DateOnly Date, LocalizedText Hijri, string Status, int? MinutesLate);

/// <summary>أيام الطالب المسجلة بين تاريخين، الأحدث أولًا. TermCode إن كانت المدة هي الفصل الجاري.</summary>
internal sealed record StudentAttendance(
    Guid StudentId, string Gender, DateOnly From, DateOnly To, string? TermCode, AttendanceCounts Counts, DateOnly? LastAbsent, DateOnly? LastLate, IReadOnlyList<AttendanceEntryDay> Days);

/// <summary>Status فارغ: لم يُسجَّل اليوم بعد.</summary>
internal sealed record ChildToday(Guid StudentId, string Gender, string? Status, int? MinutesLate, DateTimeOffset? RecordedAt);

internal sealed record ChildrenToday(DateOnly Date, LocalizedText Hijri, bool IsSchoolDay, LocalizedText? Holiday, IReadOnlyList<ChildToday> Children);

/// <summary>حضور الطالب الواحد: للإدارة من ملفه، ولولي أمره في التطبيق. ملاحظات الموظفين ومن سجّل لا تُعرض هنا.</summary>
internal static class StudentAttendanceEndpoints
{
    private const int MaxDays = 400;

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/students/{studentId:guid}/attendance", (Guid studentId, DateOnly? from, DateOnly? to, TenantDataSource db, HttpContext http, CancellationToken ct) =>
                ReadAsync(studentId, from, to, guardian: false, db, http, ct))
            .Returns<StudentAttendance>("getStudentAttendance", "Attendance").RequireFeature(AttendanceModule.Feature).RequirePermission(AttendanceModule.ReadAll);
        endpoints.MapGet("/my/attendance/today", TodayAsync).Returns<ChildrenToday>("getMyChildrenToday", "Guardian")
            .RequireFeature("sis.parent_app").RequireFeature(AttendanceModule.Feature).RequirePermission("sis.child.read");
        endpoints.MapGet("/my/children/{studentId:guid}/attendance", (Guid studentId, DateOnly? from, DateOnly? to, TenantDataSource db, HttpContext http, CancellationToken ct) =>
                ReadAsync(studentId, from, to, guardian: true, db, http, ct))
            .Returns<StudentAttendance>("getMyChildAttendance", "Guardian").RequireFeature("sis.parent_app").RequireFeature(AttendanceModule.Feature).RequirePermission("sis.child.read");
        endpoints.MapGet("/student/attendance", async (DateOnly? from, DateOnly? to, TenantDataSource db, IStudentPortal portal, HttpContext http, CancellationToken ct) =>
        {
            var user = CurrentUser.From(http.User);
            await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
            return await portal.FindAsync(tx, user.ProfileId!.Value, ct) is { } me ? await DaysAsync(tx, me.Id, me.Gender, await SchoolDay.ReadAsync(tx, null, ct), from, to, ct) : Results.Forbid();
        }).Returns<StudentAttendance>("getStudentSelfAttendance", "Student portal").RequireFeature("sis.student_portal").RequireFeature(AttendanceModule.Feature).RequirePermission("sis.self.read");
    }

    private static async Task<IResult> TodayAsync(TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var day = await SchoolDay.ReadAsync(tx, null, ct);
        await using var cmd = tx.CreateCommand("""
            SELECT s.id, s.gender, n.status, n.minutes_late, n.saved_at
            FROM student.guardian_link g JOIN student.student s ON s.tenant_id = g.tenant_id AND s.id = g.student_id AND s.status = 'enrolled'
            LEFT JOIN LATERAL (
                SELECT n.status, n.minutes_late, coalesce(x.updated_at, x.recorded_at) AS saved_at
                FROM attendance.entry n JOIN attendance.session x ON x.tenant_id = n.tenant_id AND x.id = n.session_id
                WHERE n.tenant_id = s.tenant_id AND n.student_id = s.id AND x.session_date = $2 AND x.period IS NULL ORDER BY x.recorded_at DESC LIMIT 1) n ON true
            WHERE g.guardian_profile_id = $1 AND g.valid_from <= $2 AND (g.valid_to IS NULL OR g.valid_to > $2)
            ORDER BY s.student_number
            """);
        cmd.Parameters.AddWithValue(user.ProfileId!.Value);
        cmd.Parameters.AddWithValue(day.Date);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var children = new List<ChildToday>();
        while (await reader.ReadAsync(ct))
        {
            children.Add(new ChildToday(reader.GetGuid(0), reader.GetString(1), reader.IsDBNull(2) ? null : reader.GetString(2), reader.IsDBNull(3) ? null : reader.GetInt16(3),
                reader.IsDBNull(4) ? null : reader.GetFieldValue<DateTimeOffset>(4)));
        }

        return Results.Ok(new ChildrenToday(day.Date, DualDate.HijriLocalized(day.Date), day.IsSchoolDay, day.Holiday, children));
    }

    private static async Task<IResult> ReadAsync(Guid studentId, DateOnly? from, DateOnly? to, bool guardian, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var day = await SchoolDay.ReadAsync(tx, null, ct);
        var campuses = guardian ? null : Reach.Of(user).Campuses;
        string gender;
        await using (var cmd = tx.CreateCommand("""
            SELECT s.gender FROM student.student s WHERE s.id = $1
              AND ($2::uuid IS NULL OR EXISTS (SELECT 1 FROM student.guardian_link g WHERE g.tenant_id = s.tenant_id AND g.student_id = s.id AND g.guardian_profile_id = $2
                                               AND g.valid_from <= $3 AND (g.valid_to IS NULL OR g.valid_to > $3)))
              AND ($4::uuid[] IS NULL OR EXISTS (SELECT 1 FROM student.enrollment e JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id
                                                 WHERE e.tenant_id = s.tenant_id AND e.student_id = s.id AND p.campus_unit_id = ANY($4)))
            """))
        {
            cmd.Parameters.AddWithValue(studentId);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, guardian ? user.ProfileId!.Value : DBNull.Value);
            cmd.Parameters.AddWithValue(day.Today);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Array | NpgsqlDbType.Uuid, (object?)campuses ?? DBNull.Value);
            if (await cmd.ExecuteScalarAsync(ct) is not string found)
            {
                return ApiProblems.NotFound();
            }

            gender = found;
        }

        return await DaysAsync(tx, studentId, gender, day, from, to, ct);
    }

    private static async Task<IResult> DaysAsync(TenantTransaction tx, Guid studentId, string gender, SchoolDay day, DateOnly? from, DateOnly? to, CancellationToken ct)
    {
        // بلا مدة: الفصل الجاري، وبين الفصول آخر 90 يومًا
        var term = from is null && to is null && day.TermStart is not null;
        var (start, end) = (from ?? (term ? day.TermStart!.Value : (to ?? day.Today).AddDays(-90)), to ?? day.Today);
        if (end < start || end.DayNumber - start.DayNumber > MaxDays)
        {
            return ApiProblems.Invalid(new() { ["from"] = [$"A period of up to {MaxDays} days."] });
        }

        await using var read = tx.CreateCommand("""
            SELECT x.session_date, n.status, n.minutes_late FROM attendance.entry n JOIN attendance.session x ON x.tenant_id = n.tenant_id AND x.id = n.session_id
            WHERE n.student_id = $1 AND x.period IS NULL AND x.session_date BETWEEN $2 AND $3
              AND NOT EXISTS (SELECT 1 FROM academic.holiday h WHERE h.tenant_id = x.tenant_id AND x.session_date BETWEEN h.starts_on AND h.ends_on)
            ORDER BY x.session_date DESC, x.recorded_at DESC
            """);
        read.Parameters.AddWithValue(studentId);
        read.Parameters.AddWithValue(start);
        read.Parameters.AddWithValue(end);
        await using var reader = await read.ExecuteReaderAsync(ct);
        var days = new List<AttendanceEntryDay>();
        while (await reader.ReadAsync(ct))
        {
            var date = reader.GetFieldValue<DateOnly>(0);
            if (days.Count == 0 || days[^1].Date != date) // انتقل بين شعبتين في اليوم نفسه: الأحدث تسجيلًا
            {
                days.Add(new AttendanceEntryDay(date, DualDate.HijriLocalized(date), reader.GetString(1), reader.IsDBNull(2) ? null : reader.GetInt16(2)));
            }
        }

        int Count(string status) => days.Count(d => d.Status == status);
        return Results.Ok(new StudentAttendance(studentId, gender, start, end, term ? day.TermCode : null,
            new AttendanceCounts(days.Count, Count("present"), Count("absent"), Count("late"), Count("excused")),
            days.FirstOrDefault(d => d.Status == "absent")?.Date, days.FirstOrDefault(d => d.Status == "late")?.Date, days));
    }
}
