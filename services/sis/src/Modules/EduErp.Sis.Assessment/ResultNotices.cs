using System.Collections.Concurrent;
using System.Globalization;
using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using NpgsqlTypes;

namespace EduErp.Sis.Assessment;

/// <summary>
/// إشعارات النتائج لولي الأمر، بلا درجة ولا حكم: تُكتب مع النشر في معاملته، وتُرسل فور الحفظ (<see cref="Wake"/>) عبر النواة. ما لم تقبله النواة
/// يُعاد، ونسختان من الخدمة لا ترسلان الإشعار نفسه.
/// </summary>
internal sealed partial class ResultNotices(TenantDataSource db, IProfileNotifier notifier, IConfiguration configuration, ILogger<ResultNotices> logger) : BackgroundService
{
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

    /// <summary>سطر لكل طالب في النشر (أو لواحد بعد تصحيح). المستلم جهة الاتصال الأولى، وإلا أقدم ولي أمر ربطًا.</summary>
    public static Task<int> AddAsync(TenantTransaction tx, Guid release, int version, string template, Guid? only, CancellationToken ct) => tx.Command("""
        INSERT INTO assessment.notice (id, tenant_id, release_id, student_id, result_version, guardian_profile_id, template_code)
        SELECT gen_random_uuid(), r.tenant_id, r.release_id, r.student_id, r.version, g.guardian_profile_id, $3
        FROM assessment.result r JOIN LATERAL (SELECT l.guardian_profile_id FROM student.guardian_link l WHERE l.tenant_id = r.tenant_id AND l.student_id = r.student_id AND l.valid_to IS NULL
                                               ORDER BY l.is_primary_contact DESC, l.valid_from, l.id LIMIT 1) g ON true
        WHERE r.release_id = $1 AND r.version = $2 AND ($4::uuid IS NULL OR r.student_id = $4) ON CONFLICT DO NOTHING
        """, release, (short)version, template, Data.Null(only)).RunAsync(ct);

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        var interval = configuration.GetValue("Assessment:NoticesInterval", TimeSpan.FromSeconds(30));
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
        await using (var cmd = tx.CreateCommand("SELECT tenant_id FROM assessment.waiting_notices($1)"))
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
                // إشعارات الطالب الواحد بترتيبها: النتيجة قبل تعديلها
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

    private sealed record Claimed(Guid Id, Guid ReleaseId, Guid StudentId, Guid GuardianId, string Template, int Version, int Attempts, LocalizedText School, LocalizedText Student);

    private async Task<List<Claimed>> ClaimAsync(Guid tenant, DateTimeOffset now, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(new TenantId(tenant), ct);
        await using var cmd = tx.CreateCommand("""
            WITH next AS MATERIALIZED (
                SELECT id FROM assessment.notice WHERE status = 'waiting' AND next_attempt_at <= $1 ORDER BY next_attempt_at, id LIMIT 100 FOR UPDATE SKIP LOCKED
            ), claimed AS (
                UPDATE assessment.notice n SET attempts = attempts + 1, next_attempt_at = $1 + least(attempts + 1, 12) * interval '1 minute'
                FROM next WHERE n.id = next.id RETURNING n.*
            )
            SELECT c.id, c.release_id, c.student_id, c.guardian_profile_id, c.template_code, c.result_version, c.attempts, o.name::text, s.legal_name::text
            FROM claimed c JOIN student.student s ON s.tenant_id = c.tenant_id AND s.id = c.student_id JOIN ref.organization o ON o.tenant_id = c.tenant_id
            """);
        cmd.Parameters.AddWithValue(now.ToUniversalTime());
        var claimed = new List<Claimed>();
        await using (var reader = await cmd.ExecuteReaderAsync(ct))
        {
            while (await reader.ReadAsync(ct))
            {
                claimed.Add(new Claimed(reader.GetGuid(0), reader.GetGuid(1), reader.GetGuid(2), reader.GetGuid(3), reader.GetString(4), reader.GetInt16(5), reader.GetInt16(6), reader.Text(7), reader.Text(8)));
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
            ["student_id"] = n.StudentId.ToString(),
        };
        try
        {
            await notifier.SendAsync(tenant, new ProfileNotice(n.GuardianId, n.Template, "results", variables, null),
                string.Create(CultureInfo.InvariantCulture, $"results:{n.ReleaseId:N}:{n.StudentId:N}:{n.Version}"), ct);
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
            UPDATE assessment.notice n SET status = r.status, error = r.error, finished_at = CASE WHEN r.status <> 'waiting' THEN now() END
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

    [LoggerMessage(Level = LogLevel.Error, Message = "Sending result notices failed; it will run again.")]
    private static partial void LogFailed(ILogger logger, Exception exception);

    [LoggerMessage(Level = LogLevel.Warning, Message = "A result notice of tenant {Tenant} was not accepted (attempt {Attempt}): {Error}.")]
    private static partial void LogNotAccepted(ILogger logger, Guid tenant, int attempt, string error);
}
