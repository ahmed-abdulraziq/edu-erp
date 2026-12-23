using System.Collections.Concurrent;
using System.Globalization;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Logging;

namespace EduErp.Sis.Attendance;

/// <summary>RecordBy بتوقيت المدرسة: بعده تُعد الشعبة التي لم تُسجَّل متأخرة.</summary>
internal sealed record AttendanceSettings(TimeOnly RecordBy);

internal sealed record UpdateAttendanceSettingsRequest(TimeOnly? RecordBy);

/// <summary>SectionIds فارغ: كل الشعب المتأخرة في متناول المستخدم.</summary>
internal sealed record RemindTeachersRequest(IReadOnlyList<Guid>? SectionIds);

/// <summary>Reminded شعب ذُكّر معلموها الآن. RecentlyReminded ذُكّروا منذ دقائق فلم يُعد. WithoutTeacher بلا معلم مسند. NotSent لم تُقبل رسالتها.</summary>
internal sealed record TeacherReminderResult(int Reminded, int RecentlyReminded, int WithoutTeacher, int NotSent);

/// <summary>تذكير معلمي الشعب التي لم تسجّل حضور اليوم: رسالة نصية وإشعار في البوابة، بطلب من الإدارة لا آليًا.</summary>
internal static partial class TeacherReminders
{
    private const int QuietMinutes = 10;
    private const string Manage = "sis.academic.manage";

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapPost("/attendance/reminders", RemindAsync).Returns<TeacherReminderResult>("remindTeachers", "Attendance")
            .RequireFeature(AttendanceModule.Feature).RequirePermission(AttendanceModule.ReadAll);
        endpoints.MapGet("/attendance/settings", async (TenantDataSource db, HttpContext http, CancellationToken ct) =>
            {
                await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
                return Results.Ok(new AttendanceSettings((await SchoolDay.ReadAsync(tx, null, ct)).RecordBy));
            }).Returns<AttendanceSettings>("getAttendanceSettings", "Attendance").RequireFeature(AttendanceModule.Feature).RequirePermission(AttendanceModule.ReadAll);
        endpoints.MapPut("/attendance/settings", async (UpdateAttendanceSettingsRequest request, TenantDataSource db, HttpContext http, CancellationToken ct) =>
            {
                if (request.RecordBy is not { } at || at < new TimeOnly(5, 0) || at > new TimeOnly(18, 0))
                {
                    return ApiProblems.Invalid(new() { ["record_by"] = ["A time between 05:00 and 18:00."] });
                }

                var user = CurrentUser.From(http.User);
                await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
                await using var cmd = tx.CreateCommand("""
                    INSERT INTO attendance.settings (tenant_id, record_by, updated_by) VALUES ($1, $2, $3)
                    ON CONFLICT (tenant_id) DO UPDATE SET record_by = $2, updated_by = $3, updated_at = now()
                    """);
                cmd.Parameters.AddWithValue(tx.Tenant.Value);
                cmd.Parameters.AddWithValue(at);
                cmd.Parameters.AddWithValue(user.ProfileId!.Value);
                await cmd.ExecuteNonQueryAsync(ct);
                await tx.CommitAsync(ct);
                return Results.Ok(new AttendanceSettings(at));
            }).Returns<AttendanceSettings>("updateAttendanceSettings", "Attendance").RequireFeature(AttendanceModule.Feature).RequirePermission(Manage);
    }

    private sealed record Reminder(Guid Id, Guid SectionId, Guid TeacherId, LocalizedText Section);

    private static async Task<IResult> RemindAsync(
        RemindTeachersRequest request, TenantDataSource db, IProfileNotifier notifier, ILoggerFactory loggers, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        var tenant = user.RequireTenant();
        var reminders = new List<Reminder>();
        SchoolDay day;
        LocalizedText school;
        int recent, orphans;
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            day = await SchoolDay.ReadAsync(tx, null, ct);
            if (!day.IsSchoolDay)
            {
                return ApiProblems.Conflict("not_school_day", "There is no attendance to record today.");
            }

            // موظفان يضغطان معًا: الثاني ينتظر الأول، فيجد شعبه ذُكّرت
            await using (var one = tx.CreateCommand("SELECT pg_advisory_xact_lock(hashtextextended('attendance.reminder:' || $1::text, 0))"))
            {
                one.Parameters.AddWithValue(tenant.Value);
                await one.ExecuteNonQueryAsync(ct);
            }

            await using (var cmd = tx.CreateCommand("SELECT name::text FROM ref.organization"))
            {
                school = LocalizedText.FromJson((string)(await cmd.ExecuteScalarAsync(ct))!);
            }

            var late = (await DayEndpoints.ReadAsync(tx, day, user, null, ct)).Where(s => s is { Recorded: false, Students: > 0 } && request.SectionIds?.Contains(s.SectionId) != false).ToList();
            var quiet = DateTimeOffset.UtcNow.AddMinutes(-QuietMinutes);
            recent = late.RemoveAll(s => s.RemindedAt > quiet);
            var teachers = await TeachersAsync(tx, [.. late.Select(s => s.SectionId)], ct);
            orphans = late.Count(s => !teachers.Contains(s.SectionId));
            reminders.AddRange(late.SelectMany(s => teachers[s.SectionId].Select(t => new Reminder(Guid.CreateVersion7(), s.SectionId, t,
                new LocalizedText($"{s.Grade.Ar ?? s.Grade.En} {s.Code}", $"{s.Grade.En ?? s.Grade.Ar} {s.Code}")))));
            await using var add = tx.CreateCommand("""
                INSERT INTO attendance.reminder (id, tenant_id, section_id, reminder_date, teacher_profile_id, requested_by)
                SELECT r.id, $1, r.section_id, $2, r.teacher_id, $3 FROM unnest($4::uuid[], $5::uuid[], $6::uuid[]) AS r (id, section_id, teacher_id)
                """);
            add.Parameters.AddWithValue(tenant.Value);
            add.Parameters.AddWithValue(day.Today);
            add.Parameters.AddWithValue(user.ProfileId!.Value);
            add.Parameters.AddWithValue(reminders.Select(r => r.Id).ToArray());
            add.Parameters.AddWithValue(reminders.Select(r => r.SectionId).ToArray());
            add.Parameters.AddWithValue(reminders.Select(r => r.TeacherId).ToArray());
            await add.ExecuteNonQueryAsync(ct);
            await tx.CommitAsync(ct);
        }

        var logger = loggers.CreateLogger(typeof(TeacherReminders));
        var refused = new ConcurrentBag<Reminder>();
        await Parallel.ForEachAsync(reminders, new ParallelOptions { MaxDegreeOfParallelism = 8, CancellationToken = ct }, async (r, token) =>
        {
            try
            {
                await notifier.SendAsync(tenant.Value, new ProfileNotice(r.TeacherId, "attendance.reminder", "attendance", new Dictionary<string, string>
                {
                    ["school"] = school.Ar ?? school.En ?? "",
                    ["school_en"] = school.En ?? school.Ar ?? "",
                    ["section"] = r.Section.Ar!,
                    ["section_en"] = r.Section.En!,
                    ["date"] = day.Today.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture),
                    ["section_id"] = r.SectionId.ToString(),
                }, null), $"attendance.reminder:{r.Id:N}", token);
            }
#pragma warning disable CA1031 // معلم واحد لا يوقف تذكير غيره
            catch (Exception e) when (e is not OperationCanceledException || !token.IsCancellationRequested)
#pragma warning restore CA1031
            {
                LogRefused(logger, tenant.Value, e.GetType().Name);
                refused.Add(r);
            }
        });

        if (!refused.IsEmpty)
        {
            // لم يخرج: يُحذف سجله، فيُعاد متى شاءت الإدارة
            await using var tx = await db.BeginAsync(tenant, ct);
            await using var cmd = tx.CreateCommand("DELETE FROM attendance.reminder WHERE id = ANY($1)");
            cmd.Parameters.AddWithValue(refused.Select(r => r.Id).ToArray());
            await cmd.ExecuteNonQueryAsync(ct);
            await tx.CommitAsync(ct);
        }

        var reached = reminders.Except(refused).Select(r => r.SectionId).Distinct().Count();
        return Results.Ok(new TeacherReminderResult(reached, recent, orphans, reminders.Select(r => r.SectionId).Distinct().Count() - reached));
    }

    /// <summary>رائد الفصل، وإن لم يُعيَّن فمعلمو الشعبة كلهم: كل منهم يسجّلها.</summary>
    private static async Task<ILookup<Guid, Guid>> TeachersAsync(TenantTransaction tx, Guid[] sections, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT DISTINCT a.section_id, a.teacher_profile_id FROM academic.teaching_assignment a
            WHERE a.section_id = ANY($1) AND (a.is_homeroom OR NOT EXISTS (SELECT 1 FROM academic.teaching_assignment h WHERE h.tenant_id = a.tenant_id AND h.section_id = a.section_id AND h.is_homeroom))
            """);
        cmd.Parameters.AddWithValue(sections);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var found = new List<(Guid Section, Guid Teacher)>();
        while (await reader.ReadAsync(ct))
        {
            found.Add((reader.GetGuid(0), reader.GetGuid(1)));
        }

        return found.ToLookup(f => f.Section, f => f.Teacher);
    }

    [LoggerMessage(Level = LogLevel.Warning, Message = "A teacher reminder of tenant {Tenant} was not accepted: {Error}.")]
    private static partial void LogRefused(ILogger logger, Guid tenant, string error);
}
