using System.Globalization;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using NpgsqlTypes;

namespace EduErp.Sis.Attendance;

/// <summary>Status فارغ: لم يُسجَّل بعد (الشعبة لم تُسجَّل، أو طالب انضم إليها بعد تسجيلها).</summary>
internal sealed record SheetStudent(Guid StudentId, LocalizedText Name, string StudentNumber, string? Status, int? MinutesLate);

/// <summary>Version فارغ: لم يُسجَّل اليوم. AbsentNotified: غائبون يعلم أولياء أمورهم أو في الطريق إليهم، وAbsentWithoutGuardian من لا ولي أمر لهم.</summary>
internal sealed record AttendanceSheet(
    SectionDay Section, DateOnly Date, DateOnly Today, LocalizedText Hijri, bool InYear, bool IsSchoolDay, LocalizedText? Holiday, int? Version, DateTimeOffset? RecordedAt, DateTimeOffset? UpdatedAt,
    LocalizedText? RecordedBy, int AbsentNotified, int AbsentWithoutGuardian, IReadOnlyList<SheetStudent> Students);

internal sealed record AttendanceMark(Guid StudentId, string? Status, int? MinutesLate);

/// <summary>Version ما رآه المعلم عند فتح الكشف: فارغ إن لم يكن مسجلًا.</summary>
internal sealed record SaveAttendanceRequest(int? Version, IReadOnlyList<AttendanceMark>? Marks);

/// <summary>
/// كشف شعبة في يوم. يُحفظ كاملًا في معاملة واحدة بحدث AttendanceRecorded واحد وإشعارات الغياب، ثم تُرسل الإشعارات فورًا.
/// التعديل يرفع الإصدار ويعيد الحدث كاملًا. حفظ ما هو محفوظ (شبكة انقطعت فأعاد الجوال الطلب) لا يغيّر شيئًا.
/// </summary>
internal static class SheetEndpoints
{
    public static readonly string[] Statuses = ["present", "absent", "late", "excused"];
    private const int MaxMinutesLate = 480;

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/attendance/sections/{sectionId:guid}/days/{date}", async (Guid sectionId, DateOnly date, TenantDataSource db, HttpContext http, CancellationToken ct) =>
            {
                var user = CurrentUser.From(http.User);
                await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
                return await ReadAsync(tx, sectionId, await SchoolDay.ReadAsync(tx, date, ct), user, ct) is { } sheet ? Results.Ok(sheet) : ApiProblems.NotFound();
            }).Returns<AttendanceSheet>("getAttendanceSheet", "Attendance").RequireFeature(AttendanceModule.Feature)
            .RequireAnyPermission(AttendanceModule.Write, AttendanceModule.ReadAll);
        endpoints.MapPut("/attendance/sections/{sectionId:guid}/days/{date}", SaveAsync).Returns<AttendanceSheet>("saveAttendance", "Attendance")
            .RequireFeature(AttendanceModule.Feature).RequirePermission(AttendanceModule.Write);
    }

    private sealed record Session(Guid Id, int Version, DateTimeOffset RecordedAt, DateTimeOffset? UpdatedAt, LocalizedText? By);

    private static async Task<AttendanceSheet?> ReadAsync(TenantTransaction tx, Guid sectionId, SchoolDay day, CurrentUser user, CancellationToken ct)
    {
        // خارج متناوله كأنها غير موجودة
        if ((await DayEndpoints.ReadAsync(tx, day, user, sectionId, ct)).FirstOrDefault() is not { } section)
        {
            return null;
        }

        Session? session = null;
        await using (var cmd = tx.CreateCommand("""
            SELECT x.id, x.version, x.recorded_at, x.updated_at, pe.display_name::text FROM attendance.session x
            LEFT JOIN ref.profile pr ON pr.tenant_id = x.tenant_id AND pr.profile_id = coalesce(x.updated_by_profile_id, x.recorded_by_profile_id)
            LEFT JOIN ref.person pe ON pe.person_id = pr.person_id
            WHERE x.section_id = $1 AND x.session_date = $2 AND x.period IS NULL
            """))
        {
            cmd.Parameters.AddWithValue(sectionId);
            cmd.Parameters.AddWithValue(day.Date);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            if (await reader.ReadAsync(ct))
            {
                session = new Session(reader.GetGuid(0), reader.GetInt32(1), reader.GetFieldValue<DateTimeOffset>(2), reader.IsDBNull(3) ? null : reader.GetFieldValue<DateTimeOffset>(3),
                    reader.IsDBNull(4) ? null : LocalizedText.FromJson(reader.GetString(4)));
            }
        }

        var students = await RosterAsync(tx, sectionId, day.Date, session?.Id, ct);
        var (notified, without) = session is null ? (0, 0) : await NotifiedAsync(tx, session.Id, day.Date, ct);
        return new AttendanceSheet(section, day.Date, day.Today, DualDate.HijriLocalized(day.Date), day.InYear, day.IsSchoolDay, day.Holiday, session?.Version, session?.RecordedAt, session?.UpdatedAt,
            session?.By, notified, without, students);
    }

    /// <summary>طلاب الشعبة في ذلك اليوم بأسمائهم، لا طلابها الآن: من انتقل أو خرج بعده باقٍ في يومه.</summary>
    private static async Task<List<SheetStudent>> RosterAsync(TenantTransaction tx, Guid sectionId, DateOnly date, Guid? session, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT s.id, s.legal_name::text, s.student_number, n.status, n.minutes_late
            FROM student.placement p JOIN student.enrollment e ON e.tenant_id = p.tenant_id AND e.id = p.enrollment_id
            JOIN student.student s ON s.tenant_id = e.tenant_id AND s.id = e.student_id
            LEFT JOIN attendance.entry n ON n.tenant_id = s.tenant_id AND n.session_id = $3 AND n.student_id = s.id
            WHERE p.section_id = $1 AND p.valid_from <= $2 AND (p.valid_to IS NULL OR p.valid_to > $2) AND e.enrolled_on <= $2 AND (e.ended_on IS NULL OR e.ended_on > $2)
            ORDER BY s.legal_name->>'ar', s.student_number
            """);
        cmd.Parameters.AddWithValue(sectionId);
        cmd.Parameters.AddWithValue(date);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)session ?? DBNull.Value);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var students = new List<SheetStudent>();
        while (await reader.ReadAsync(ct))
        {
            students.Add(new SheetStudent(reader.GetGuid(0), LocalizedText.FromJson(reader.GetString(1)), reader.GetString(2),
                reader.IsDBNull(3) ? null : reader.GetString(3), reader.IsDBNull(4) ? null : reader.GetInt16(4)));
        }

        return students;
    }

    private static async Task<(int Notified, int Without)> NotifiedAsync(TenantTransaction tx, Guid session, DateOnly date, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT count(*) FILTER (WHERE told.status_told = 'absent')::int,
                   count(*) FILTER (WHERE NOT EXISTS (SELECT 1 FROM student.guardian_link g WHERE g.tenant_id = n.tenant_id AND g.student_id = n.student_id AND g.valid_to IS NULL))::int
            FROM attendance.entry n LEFT JOIN LATERAL (
                SELECT o.status_told FROM attendance.notice o WHERE o.tenant_id = n.tenant_id AND o.session_id = n.session_id AND o.student_id = n.student_id AND o.status IN ('waiting', 'sent')
                ORDER BY o.session_version DESC LIMIT 1) told ON true
            WHERE n.session_id = $1 AND n.status = 'absent'
            """);
        cmd.Parameters.AddWithValue(session);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        await reader.ReadAsync(ct);
        return (reader.GetInt32(0), reader.GetInt32(1));
    }

    private static async Task<IResult> SaveAsync(
        Guid sectionId, DateOnly date, SaveAttendanceRequest request, TenantDataSource db, AbsenceNotices notices, HttpContext http, CancellationToken ct)
    {
        var marks = request.Marks ?? [];
        if (marks.Count == 0 || marks.Select(m => m.StudentId).Distinct().Count() != marks.Count || marks.Any(m => !Statuses.Contains(m.Status)
            || (m.Status == "late" ? m.MinutesLate is not (> 0 and <= MaxMinutesLate) : m.MinutesLate is not null)))
        {
            return ApiProblems.Invalid(new() { ["marks"] = ["One mark per student: present, absent, late (with its minutes) or excused."] });
        }

        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var day = await SchoolDay.ReadAsync(tx, date, ct);
        if ((await DayEndpoints.ReadAsync(tx, day, user, sectionId, ct)).FirstOrDefault() is not { } section)
        {
            return ApiProblems.NotFound();
        }

        if (!section.CanRecord)
        {
            return date > day.Today ? ApiProblems.Conflict("future_day", "Attendance is recorded on the day itself.")
                : !day.InYear ? ApiProblems.Conflict("outside_year", "The day is outside the open academic year.")
                : day.Holiday is not null ? ApiProblems.Conflict("holiday", "The day is a holiday in the school calendar.")
                : Reach.Of(user).OnlyToday && date != day.Today ? ApiProblems.Conflict("day_closed", "A teacher records and corrects today only; the school office corrects earlier days.")
                : ApiProblems.Conflict("homeroom_records", "The homeroom teacher records this section.");
        }

        var (session, version) = await LockAsync(tx, sectionId, date, user.ProfileId!.Value, ct);
        var saved = version is null ? [] : await EntriesAsync(tx, session, ct);
        if (saved.Count == marks.Count && marks.All(m => saved.TryGetValue(m.StudentId, out var s) && s == (m.Status!, m.MinutesLate)))
        {
            return Results.Ok(await ReadAsync(tx, sectionId, day, user, ct));
        }

        if (version != request.Version)
        {
            return ApiProblems.Conflict("attendance_changed", "Someone else saved this section since it was opened.");
        }

        if (!(await RosterAsync(tx, sectionId, date, null, ct)).Select(s => s.StudentId).ToHashSet().SetEquals(marks.Select(m => m.StudentId)))
        {
            return ApiProblems.Conflict("roster_changed", "The students of this section changed since it was opened.");
        }

        var next = (version ?? 0) + 1;
        await WriteAsync(tx, session, marks, version is null ? null : (next, user.ProfileId!.Value), ct);
        var told = await AbsenceNotices.AddAsync(tx, session, next, notifyNew: date >= day.Today.AddDays(-AbsenceNotices.Days), ct);
        await Outbox.AddAsync(tx, new OutboxEvent("attendance", "AttendanceRecorded", 1, "AttendanceSession", session.ToString(), next, new
        {
            session_id = session,
            date = date.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture),
            section_id = sectionId,
            period = (int?)null,
            recorded_by_profile_id = user.ProfileId!.Value,
            entries = marks.Select(m => new { student_id = m.StudentId, status = m.Status, minutes_late = m.MinutesLate }).ToArray(),
        }), ct);
        if (version is not null)
        {
            await AuditTrail.RecordAsync(tx, user, "admin", "attendance.correct", "attendance_session", session.ToString(), cancellationToken: ct);
        }

        var sheet = await ReadAsync(tx, sectionId, day, user, ct);
        await tx.CommitAsync(ct);
        if (told > 0)
        {
            notices.Wake();
        }

        return Results.Ok(sheet);
    }

    /// <summary>يقفل جلسة اليوم، وينشئها إن لم تكن (وVersion فارغ). اثنان يسجّلان معًا: الثاني ينتظر ثم يرى ما حفظه الأول.</summary>
    private static async Task<(Guid Id, int? Version)> LockAsync(TenantTransaction tx, Guid section, DateOnly date, Guid user, CancellationToken ct)
    {
        var id = Guid.CreateVersion7();
        await using (var cmd = tx.CreateCommand("""
            INSERT INTO attendance.session (id, tenant_id, section_id, session_date, recorded_by_profile_id) VALUES ($1, $2, $3, $4, $5)
            ON CONFLICT (tenant_id, section_id, session_date, coalesce(period, 0)) DO NOTHING
            """))
        {
            cmd.Parameters.AddWithValue(id);
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(section);
            cmd.Parameters.AddWithValue(date);
            cmd.Parameters.AddWithValue(user);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        await using var read = tx.CreateCommand("SELECT id, version FROM attendance.session WHERE section_id = $1 AND session_date = $2 AND period IS NULL FOR UPDATE");
        read.Parameters.AddWithValue(section);
        read.Parameters.AddWithValue(date);
        await using var reader = await read.ExecuteReaderAsync(ct);
        await reader.ReadAsync(ct);
        return (reader.GetGuid(0), reader.GetGuid(0) == id ? null : reader.GetInt32(1));
    }

    private static async Task<Dictionary<Guid, (string Status, int? Minutes)>> EntriesAsync(TenantTransaction tx, Guid session, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("SELECT student_id, status, minutes_late FROM attendance.entry WHERE session_id = $1");
        cmd.Parameters.AddWithValue(session);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var entries = new Dictionary<Guid, (string, int?)>();
        while (await reader.ReadAsync(ct))
        {
            entries[reader.GetGuid(0)] = (reader.GetString(1), reader.IsDBNull(2) ? null : reader.GetInt16(2));
        }

        return entries;
    }

    private static async Task WriteAsync(TenantTransaction tx, Guid session, IReadOnlyList<AttendanceMark> marks, (int Version, Guid By)? edit, CancellationToken ct)
    {
        var students = marks.Select(m => m.StudentId).ToArray();
        if (edit is { } change)
        {
            await using var cmd = tx.CreateCommand("""
                WITH gone AS (DELETE FROM attendance.entry WHERE session_id = $1 AND student_id <> ALL($2))
                UPDATE attendance.session SET version = $3, updated_by_profile_id = $4, updated_at = now() WHERE id = $1
                """);
            cmd.Parameters.AddWithValue(session);
            cmd.Parameters.AddWithValue(students);
            cmd.Parameters.AddWithValue(change.Version);
            cmd.Parameters.AddWithValue(change.By);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        await using var write = tx.CreateCommand("""
            INSERT INTO attendance.entry (tenant_id, session_id, student_id, status, minutes_late)
            SELECT $1, $2, student, status, minutes FROM unnest($3::uuid[], $4::text[], $5::smallint[]) AS t (student, status, minutes)
            ON CONFLICT (tenant_id, session_id, student_id) DO UPDATE SET status = EXCLUDED.status, minutes_late = EXCLUDED.minutes_late
            WHERE (entry.status, entry.minutes_late) IS DISTINCT FROM (EXCLUDED.status, EXCLUDED.minutes_late)
            """);
        write.Parameters.AddWithValue(tx.Tenant.Value);
        write.Parameters.AddWithValue(session);
        write.Parameters.AddWithValue(students);
        write.Parameters.AddWithValue(marks.Select(m => m.Status!).ToArray());
        write.Parameters.AddWithValue(marks.Select(m => (short?)m.MinutesLate).ToArray());
        await write.ExecuteNonQueryAsync(ct);
    }
}
