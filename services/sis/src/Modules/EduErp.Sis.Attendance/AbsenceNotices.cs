using System.Collections.Concurrent;
using System.Globalization;
using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using NpgsqlTypes;

namespace EduErp.Sis.Attendance;

/// <summary>
/// إشعارات الحضور لولي الأمر: تُكتب مع الجلسة في معاملتها، وتُرسل فور الحفظ (<see cref="Wake"/>) عبر النواة. ما لم تقبله النواة
/// يُعاد، ونسختان من الخدمة لا ترسلان الإشعار نفسه.
/// </summary>
internal sealed partial class AbsenceNotices(TenantDataSource db, IProfileNotifier notifier, IConfiguration configuration, ILogger<AbsenceNotices> logger) : BackgroundService
{
    /// <summary>يوم أقدم من هذا يُسجَّل بلا إشعار: إدخال أيام فاتت لا يُغرق ولي الأمر برسائل.</summary>
    public const int Days = 7;
    private const int MaxAttempts = 20;

    private readonly SemaphoreSlim _wake = new(0, 1);

    /// <summary>حُفظت إشعارات جديدة: أرسلها الآن لا في الدورة التالية.</summary>
    public void Wake()
    {
        try
        {
            _wake.Release();
        }
        catch (SemaphoreFullException)
        {
            // دورة قادمة بالفعل، وستجدها
        }
    }

    /// <summary>
    /// يقارن ما حُفظ بما يعرفه ولي الأمر: غائب لم يُبلَّغ يُبلَّغ، ومتأخر يُبلَّغ في التطبيق، ومن أُبلغ بغيابه ثم صُحّح يصله التصحيح.
    /// إشعار لم يخرج بعد وتغيّرت حالته يُلغى بدل أن يُرسل ثم يُصحَّح. المستلم جهة الاتصال الأولى، وإلا أقدم ولي أمر ربطًا.
    /// </summary>
    public static async Task<int> AddAsync(TenantTransaction tx, Guid session, int version, bool notifyNew, CancellationToken ct)
    {
        await using (var cmd = tx.CreateCommand("""
            UPDATE attendance.notice o SET status = 'skipped', finished_at = now(), error = 'changed'
            WHERE o.session_id = $1 AND o.status = 'waiting' AND o.attempts = 0
              AND NOT EXISTS (SELECT 1 FROM attendance.entry n WHERE n.tenant_id = o.tenant_id AND n.session_id = o.session_id AND n.student_id = o.student_id AND n.status = o.status_told)
            """))
        {
            cmd.Parameters.AddWithValue(session);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        await using var add = tx.CreateCommand("""
            INSERT INTO attendance.notice (id, tenant_id, session_id, student_id, guardian_profile_id, template_code, status_told, minutes_late, session_version)
            SELECT gen_random_uuid(), n.tenant_id, n.session_id, n.student_id, g.guardian_profile_id,
                   CASE WHEN told.status_told = 'absent' THEN 'attendance.corrected' ELSE 'attendance.' || n.status END, n.status, n.minutes_late, $2
            FROM attendance.entry n
            JOIN LATERAL (SELECT l.guardian_profile_id FROM student.guardian_link l WHERE l.tenant_id = n.tenant_id AND l.student_id = n.student_id AND l.valid_to IS NULL
                          ORDER BY l.is_primary_contact DESC, l.valid_from, l.id LIMIT 1) g ON true
            LEFT JOIN LATERAL (SELECT o.status_told FROM attendance.notice o
                               WHERE o.tenant_id = n.tenant_id AND o.session_id = n.session_id AND o.student_id = n.student_id AND o.status IN ('waiting', 'sent')
                               ORDER BY o.session_version DESC LIMIT 1) told ON true
            WHERE n.session_id = $1 AND n.status IS DISTINCT FROM told.status_told
              AND (told.status_told = 'absent' OR ($3 AND n.status IN ('absent', 'late')))
            """);
        add.Parameters.AddWithValue(session);
        add.Parameters.AddWithValue(version);
        add.Parameters.AddWithValue(notifyNew);
        return await add.ExecuteNonQueryAsync(ct);
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        var interval = configuration.GetValue("Attendance:NoticesInterval", TimeSpan.FromSeconds(30));
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                await SendWaitingAsync(DateTimeOffset.UtcNow, null, stoppingToken);
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                return;
            }
#pragma warning disable CA1031 // الحلقة تستمر بعد أي عطل، وتسجله
            catch (Exception e)
#pragma warning restore CA1031
            {
                LogFailed(logger, e);
            }

            await ((Task)_wake.WaitAsync(interval, stoppingToken)).ConfigureAwait(ConfigureAwaitOptions.SuppressThrowing);
        }
    }

    /// <summary>يعيد عدد ما قبلته النواة.</summary>
    public async Task<int> SendWaitingAsync(DateTimeOffset now, Guid? only, CancellationToken ct)
    {
        var tenants = new List<Guid>();
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        await using (var cmd = tx.CreateCommand("SELECT tenant_id FROM attendance.waiting_notices($1)"))
        {
            cmd.Parameters.AddWithValue(now.ToUniversalTime());
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                tenants.Add(reader.GetGuid(0));
            }
        }

        var sent = 0;
        foreach (var tenant in tenants.Where(t => only is null || t == only))
        {
            while (await ClaimAsync(tenant, now, ct) is { Count: > 0 } batch)
            {
                var results = new ConcurrentBag<(Guid Id, string Status, string? Error)>();
                // إشعارات الطالب الواحد بترتيبها: الغياب قبل تصحيحه
                await Parallel.ForEachAsync(batch.GroupBy(n => n.StudentId), new ParallelOptions { MaxDegreeOfParallelism = 8, CancellationToken = ct }, async (student, token) =>
                {
                    foreach (var notice in student.OrderBy(n => n.Version))
                    {
                        results.Add(await SendAsync(tenant, notice, token));
                    }
                });
                await FinishAsync(tenant, [.. results], ct);
                sent += results.Count(r => r.Status == "sent");
                if (results.All(r => r.Status == "waiting"))
                {
                    break; // النواة لا تجيب: الباقي في الدورة التالية
                }
            }
        }

        return sent;
    }

    private sealed record Claimed(
        Guid Id, Guid SessionId, Guid StudentId, Guid GuardianId, string Template, string Status, int? Minutes, int Version, int Attempts, DateOnly Date,
        LocalizedText School, LocalizedText Student, bool Female);

    private async Task<List<Claimed>> ClaimAsync(Guid tenant, DateTimeOffset now, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(new TenantId(tenant), ct);
        await using var cmd = tx.CreateCommand("""
            WITH next AS MATERIALIZED (
                SELECT id FROM attendance.notice WHERE status = 'waiting' AND next_attempt_at <= $1 ORDER BY next_attempt_at, id LIMIT 100 FOR UPDATE SKIP LOCKED
            ), claimed AS (
                UPDATE attendance.notice n SET attempts = attempts + 1, next_attempt_at = $1 + least(attempts + 1, 12) * interval '1 minute'
                FROM next WHERE n.id = next.id RETURNING n.*
            )
            SELECT c.id, c.session_id, c.student_id, c.guardian_profile_id, c.template_code, c.status_told, c.minutes_late, c.session_version, c.attempts, x.session_date,
                   o.name::text, s.legal_name::text, s.gender = 'female'
            FROM claimed c JOIN attendance.session x ON x.tenant_id = c.tenant_id AND x.id = c.session_id
            JOIN student.student s ON s.tenant_id = c.tenant_id AND s.id = c.student_id JOIN ref.organization o ON o.tenant_id = c.tenant_id
            """);
        cmd.Parameters.AddWithValue(now.ToUniversalTime());
        var claimed = new List<Claimed>();
        await using (var reader = await cmd.ExecuteReaderAsync(ct))
        {
            while (await reader.ReadAsync(ct))
            {
                claimed.Add(new Claimed(reader.GetGuid(0), reader.GetGuid(1), reader.GetGuid(2), reader.GetGuid(3), reader.GetString(4), reader.GetString(5),
                    reader.IsDBNull(6) ? null : reader.GetInt16(6), reader.GetInt32(7), reader.GetInt16(8), reader.GetFieldValue<DateOnly>(9),
                    LocalizedText.FromJson(reader.GetString(10)), LocalizedText.FromJson(reader.GetString(11)), reader.GetBoolean(12)));
            }
        }

        await tx.CommitAsync(ct);
        return claimed;
    }

    private async Task<(Guid Id, string Status, string? Error)> SendAsync(Guid tenant, Claimed n, CancellationToken ct)
    {
        // الاسم الأول يكفي ولي أمره، والرسالة تمر بشركة الاتصالات
        static string First(string? name) => name?.Split(' ')[0] ?? "";
        var variables = new Dictionary<string, string>
        {
            ["school"] = n.School.Ar ?? n.School.En ?? "",
            ["school_en"] = n.School.En ?? n.School.Ar ?? "",
            ["student"] = First(n.Student.Ar ?? n.Student.En),
            ["student_en"] = First(n.Student.En ?? n.Student.Ar),
            ["date"] = n.Date.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture),
            ["minutes"] = (n.Minutes ?? 0).ToString(CultureInfo.InvariantCulture),
            ["status"] = (n.Status, n.Female) switch
            {
                ("late", false) => "متأخر",
                ("late", true) => "متأخرة",
                ("excused", false) => "مستأذن",
                ("excused", true) => "مستأذنة",
                (_, false) => "حاضر",
                _ => "حاضرة",
            },
            ["status_en"] = n.Status,
            ["student_id"] = n.StudentId.ToString(),
        };
        try
        {
            await notifier.SendAsync(tenant, new ProfileNotice(n.GuardianId, n.Template, "attendance", variables, null),
                string.Create(CultureInfo.InvariantCulture, $"attendance:{n.SessionId:N}:{n.StudentId:N}:{n.Version}"), ct);
            return (n.Id, "sent", null);
        }
#pragma warning disable CA1031 // إشعار واحد لا يوقف غيره، ويُعاد لاحقًا
        catch (Exception e) when (e is not OperationCanceledException || !ct.IsCancellationRequested)
#pragma warning restore CA1031
        {
            LogNotAccepted(logger, tenant, n.Attempts, e.GetType().Name);
            return (n.Id, n.Attempts >= MaxAttempts ? "failed" : "waiting", e.GetType().Name);
        }
    }

    private async Task FinishAsync(Guid tenant, List<(Guid Id, string Status, string? Error)> results, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(new TenantId(tenant), ct);
        await using var cmd = tx.CreateCommand("""
            UPDATE attendance.notice n SET status = r.status, error = r.error, finished_at = CASE WHEN r.status <> 'waiting' THEN now() END
            FROM unnest($1::uuid[], $2::text[], $3::text[]) AS r (id, status, error) WHERE n.id = r.id
            """);
        cmd.Parameters.AddWithValue(results.Select(r => r.Id).ToArray());
        cmd.Parameters.AddWithValue(results.Select(r => r.Status).ToArray());
        cmd.Parameters.Add(new() { Value = results.Select(r => r.Error).ToArray(), NpgsqlDbType = NpgsqlDbType.Array | NpgsqlDbType.Text });
        await cmd.ExecuteNonQueryAsync(ct);
        await tx.CommitAsync(ct);
    }

    public override void Dispose()
    {
        _wake.Dispose();
        base.Dispose();
    }

    [LoggerMessage(Level = LogLevel.Error, Message = "Sending attendance notices failed; it will run again.")]
    private static partial void LogFailed(ILogger logger, Exception exception);

    [LoggerMessage(Level = LogLevel.Warning, Message = "An attendance notice of tenant {Tenant} was not accepted (attempt {Attempt}): {Error}.")]
    private static partial void LogNotAccepted(ILogger logger, Guid tenant, int attempt, string error);
}
