using System.Collections.Concurrent;
using System.Globalization;
using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using NpgsqlTypes;

namespace EduErp.Sis.Communication;

/// <summary>
/// إرسال رسائل المدرسة: فور حفظها (<see cref="Wake"/>)، في دفعات متوازية. ما لم تقبله النواة يُعاد بالمفتاح نفسه، فلا تصل أحدًا مرتين،
/// ونسختان من الخدمة لا تأخذان المستلم نفسه.
/// </summary>
internal sealed partial class BroadcastJob(TenantDataSource db, ISchoolMessenger messenger, IConfiguration configuration, ILogger<BroadcastJob> logger) : BackgroundService
{
    public const string Category = "messages";
    private const string Template = "messages.school";
    private const int MaxAttempts = 20;

    private readonly SemaphoreSlim _wake = new(0, 1);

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

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        var interval = configuration.GetValue("Messages:Interval", TimeSpan.FromSeconds(30));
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

    /// <summary>يعيد عدد من قبلت النواة رسائلهم.</summary>
    public async Task<int> SendWaitingAsync(DateTimeOffset now, Guid? only, CancellationToken ct)
    {
        List<Guid> tenants;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            var cmd = tx.CreateCommand("SELECT tenant_id FROM comms.waiting_tenants($1)");
            cmd.Parameters.AddWithValue(now.ToUniversalTime());
            tenants = await cmd.ListAsync(r => r.GetGuid(0), ct);
        }

        var sent = 0;
        foreach (var tenant in tenants.Where(t => only is null || t == only))
        {
            while (await ClaimAsync(tenant, now, ct) is { Count: > 0 } claimed)
            {
                var accepted = 0;
                var answers = new ConcurrentBag<Answer>();
                // المجموعة من آخر خانة في معرّف المستلم، فهي نفسها ومفتاحها نفسه عند الإعادة
                await Parallel.ForEachAsync(claimed.GroupBy(c => (c.Broadcast.Id, c.Sms, Bucket: c.ProfileId.ToString("N")[^1])),
                    new ParallelOptions { MaxDegreeOfParallelism = 8, CancellationToken = ct }, async (group, token) =>
                    {
                        var part = group.ToList();
                        if (await SendAsync(tenant, part, group.Key.Bucket, answers, token))
                        {
                            Interlocked.Add(ref accepted, part.Count);
                        }
                    });
                await FinishAsync(tenant, [.. answers], ct);
                sent += accepted;
                if (accepted == 0)
                {
                    break; // النواة لا تجيب: الباقي في الدورة التالية
                }
            }
        }

        return sent;
    }

    private sealed record Broadcast(Guid Id, IReadOnlyDictionary<string, string> Variables);

    private sealed record Claimed(Guid Id, Guid ProfileId, bool Sms, int Attempts, Broadcast Broadcast);

    private sealed record Answer(Guid Id, string Status, MessageOutcome? Outcome, string? Error);

    private async Task<List<Claimed>> ClaimAsync(Guid tenant, DateTimeOffset now, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(new TenantId(tenant), ct);
        var broadcasts = new Dictionary<Guid, Broadcast>();
        var claimed = await tx.Command("""
            WITH next AS MATERIALIZED (
                SELECT id FROM comms.recipient WHERE status = 'waiting' AND next_attempt_at <= $1 ORDER BY next_attempt_at, broadcast_id, id LIMIT 800 FOR UPDATE SKIP LOCKED
            ), claimed AS (
                UPDATE comms.recipient r SET attempts = attempts + 1, next_attempt_at = $1 + least(attempts + 1, 12) * interval '1 minute' FROM next WHERE r.id = next.id RETURNING r.*
            )
            SELECT c.id, c.guardian_profile_id, c.sms, c.attempts, b.id, b.title, b.title_en, b.body, b.body_en, o.name::text
            FROM claimed c JOIN comms.broadcast b ON b.tenant_id = c.tenant_id AND b.id = c.broadcast_id JOIN ref.organization o ON o.tenant_id = c.tenant_id
            """, now.ToUniversalTime()).ListAsync(r =>
        {
            var id = r.GetGuid(4);
            if (!broadcasts.TryGetValue(id, out var broadcast))
            {
                var (title, text, school) = (r.GetString(5), r.GetString(7), r.Text(9));
                broadcast = broadcasts[id] = new Broadcast(id, new Dictionary<string, string>
                {
                    ["school"] = school.Ar ?? school.En ?? "",
                    ["school_en"] = school.En ?? school.Ar ?? "",
                    ["title"] = title,
                    ["title_en"] = r.Str(6) ?? title,
                    ["text"] = text,
                    ["text_en"] = r.Str(8) ?? text,
                    ["school_message_id"] = id.ToString(),
                });
            }

            return new Claimed(r.GetGuid(0), r.GetGuid(1), r.GetBoolean(2), r.GetInt16(3), broadcast);
        }, ct);
        await tx.CommitAsync(ct);
        return claimed;
    }

    private async Task<bool> SendAsync(Guid tenant, List<Claimed> part, char bucket, ConcurrentBag<Answer> answers, CancellationToken ct)
    {
        var (broadcast, sms) = (part[0].Broadcast, part[0].Sms);
        try
        {
            var outcomes = (await messenger.SendAsync(tenant, Template, Category, [.. part.Select(p => p.ProfileId)], sms, broadcast.Variables,
                string.Create(CultureInfo.InvariantCulture, $"message:{broadcast.Id:N}:{bucket}"), ct)).ToDictionary(o => o.ProfileId);
            foreach (var p in part)
            {
                var outcome = outcomes.GetValueOrDefault(p.ProfileId);
                answers.Add(new Answer(p.Id, "done", outcome, outcome is null ? "profile_closed" : null));
            }

            return true;
        }
#pragma warning disable CA1031 // مجموعة واحدة لا توقف غيرها، وتُعاد لاحقًا
        catch (Exception e) when (e is not OperationCanceledException || !ct.IsCancellationRequested)
#pragma warning restore CA1031
        {
            LogNotAccepted(logger, tenant, part.Count, part[0].Attempts, e.GetType().Name);
            foreach (var p in part)
            {
                answers.Add(new Answer(p.Id, p.Attempts >= MaxAttempts ? "failed" : "waiting", null, e.GetType().Name));
            }

            return false;
        }
    }

    private async Task FinishAsync(Guid tenant, List<Answer> answers, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(new TenantId(tenant), ct);
        await tx.Command("""
            UPDATE comms.recipient r SET status = a.status, in_app_id = a.in_app_id, muted = a.muted, sms_status = a.sms, sms_parts = a.parts, error = a.error,
                   sent_at = CASE WHEN a.status = 'done' THEN now() END
            FROM unnest($1::uuid[], $2::text[], $3::uuid[], $4::boolean[], $5::text[], $6::smallint[], $7::text[]) AS a (id, status, in_app_id, muted, sms, parts, error) WHERE r.id = a.id
            """, answers.Select(a => a.Id).ToArray(), Sql.Texts(answers.Select(a => a.Status)),
            new Npgsql.NpgsqlParameter { Value = answers.Select(a => a.Outcome?.InAppId).ToArray(), NpgsqlDbType = NpgsqlDbType.Array | NpgsqlDbType.Uuid },
            answers.Select(a => a.Outcome?.Muted ?? false).ToArray(), Sql.Texts(answers.Select(a => a.Outcome?.Sms)), answers.Select(a => (short)(a.Outcome?.SmsParts ?? 0)).ToArray(),
            Sql.Texts(answers.Select(a => a.Error))).RunAsync(ct);
        await tx.Command("""
            UPDATE comms.broadcast b SET finished_at = now()
            WHERE b.finished_at IS NULL AND NOT EXISTS (SELECT 1 FROM comms.recipient r WHERE r.tenant_id = b.tenant_id AND r.broadcast_id = b.id AND r.status = 'waiting')
            """).RunAsync(ct);
        await tx.CommitAsync(ct);
    }

    public override void Dispose()
    {
        _wake.Dispose();
        base.Dispose();
    }

    [LoggerMessage(Level = LogLevel.Error, Message = "Sending school messages failed; it will run again.")]
    private static partial void LogFailed(ILogger logger, Exception exception);

    [LoggerMessage(Level = LogLevel.Warning, Message = "{Count} school messages of tenant {Tenant} were not accepted (attempt {Attempt}): {Error}.")]
    private static partial void LogNotAccepted(ILogger logger, Guid tenant, int count, int attempt, string error);
}
