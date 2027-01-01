using System.Collections.Concurrent;
using System.Globalization;
using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace EduErp.Sis.Admissions;

/// <summary>
/// رسالة لولي الأمر بكل خطوة: تُكتب مع الخطوة في معاملتها وتُرسل فور الحفظ (<see cref="Wake"/>) عبر النواة. فيها رقم الطلب ورابط الصفحة، لا اسم الطفل ولا التفاصيل.
/// ما لم تقبله النواة يُعاد، ونسختان من الخدمة لا ترسلان الرسالة نفسها.
/// </summary>
internal sealed partial class AdmissionNotices(TenantDataSource db, IApplicantMessenger messenger, ApplyPage page, IConfiguration configuration, ILogger<AdmissionNotices> logger) : BackgroundService
{
    private const int MaxAttempts = 20;

    private readonly SemaphoreSlim _wake = new(0, 1);

    /// <summary>حُفظت خطوة جديدة: أرسل إشعارها الآن لا في الدورة التالية.</summary>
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
        var interval = configuration.GetValue("Admissions:NoticesInterval", TimeSpan.FromSeconds(30));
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
        List<Guid> tenants;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            await using var cmd = tx.CreateCommand("SELECT tenant_id FROM admission.waiting_notices($1)");
            cmd.Parameters.AddWithValue(now.ToUniversalTime());
            tenants = await cmd.ListAsync(r => r.GetGuid(0), ct);
        }

        var sent = 0;
        foreach (var tenant in tenants.Where(t => only is null || t == only))
        {
            while (await ClaimAsync(tenant, now, ct) is { Count: > 0 } batch)
            {
                var results = new ConcurrentBag<(long Id, string Status)>();
                await Parallel.ForEachAsync(batch, new ParallelOptions { MaxDegreeOfParallelism = 8, CancellationToken = ct }, async (notice, token) => results.Add(await SendAsync(tenant, notice, token)));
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

    private sealed record Claimed(long Id, string Kind, int Attempts, string Phone, string Locale, string Number, DateOnly? ConfirmBy, DateTime? MeetingAt, LocalizedText School, string Slug);

    /// <summary>الخطوة الأقدم من الطلب نفسه أولًا، فلا يصل القبول قبل الموعد.</summary>
    private async Task<List<Claimed>> ClaimAsync(Guid tenant, DateTimeOffset now, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(new TenantId(tenant), ct);
        var claimed = await tx.Command("""
            WITH next AS MATERIALIZED (
                SELECT s.id FROM admission.step s WHERE s.notice_status = 'waiting' AND s.notice_next_at <= $1
                  AND NOT EXISTS (SELECT 1 FROM admission.step e WHERE e.tenant_id = s.tenant_id AND e.application_id = s.application_id AND e.id < s.id AND e.notice_status = 'waiting')
                ORDER BY s.id LIMIT 100 FOR UPDATE SKIP LOCKED
            ), claimed AS (
                UPDATE admission.step s SET notice_attempts = notice_attempts + 1, notice_next_at = $1 + least(notice_attempts + 1, 12) * interval '1 minute'
                FROM next WHERE s.id = next.id RETURNING s.*
            )
            SELECT c.id, c.kind, c.notice_attempts, a.phone, a.locale, a.number, a.confirm_by, m.starts_at AT TIME ZONE o.timezone, o.name::text, t.slug
            FROM claimed c JOIN admission.application a ON a.tenant_id = c.tenant_id AND a.id = c.application_id
            JOIN ref.organization o ON o.tenant_id = c.tenant_id JOIN admission.settings t ON t.tenant_id = c.tenant_id
            LEFT JOIN LATERAL (SELECT starts_at FROM admission.meeting m WHERE m.tenant_id = a.tenant_id AND m.application_id = a.id ORDER BY m.recorded_at DESC, m.id DESC LIMIT 1) m ON c.kind = 'meeting'
            """, now.ToUniversalTime()).ListAsync(r => new Claimed(r.GetInt64(0), r.GetString(1), r.GetInt16(2), r.GetString(3), r.GetString(4), r.GetString(5), r.Value<DateOnly>(6), r.Value<DateTime>(7), r.Text(8), r.GetString(9)), ct);
        await tx.CommitAsync(ct);
        return claimed;
    }

    private async Task<(long Id, string Status)> SendAsync(Guid tenant, Claimed n, CancellationToken ct)
    {
        var date = n.Kind == "meeting" ? n.MeetingAt is { } at ? DateOnly.FromDateTime(at) : null : n.ConfirmBy;
        var variables = new Dictionary<string, string>
        {
            ["school"] = n.School.Ar ?? n.School.En ?? "",
            ["school_en"] = n.School.En ?? n.School.Ar ?? "",
            ["number"] = n.Number,
            ["date"] = date?.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture) ?? "",
            ["time"] = n.MeetingAt?.ToString("HH:mm", CultureInfo.InvariantCulture) ?? "",
        };
        try
        {
            await messenger.SendAsync(tenant, n.Phone, n.Locale, $"admissions.{n.Kind}", variables, page.Of(n.Slug), $"admission-step:{tenant:N}:{n.Id}", ct);
            return (n.Id, "sent");
        }
#pragma warning disable CA1031 // إشعار واحد لا يوقف غيره، ويُعاد لاحقًا
        catch (Exception e) when (e is not OperationCanceledException || !ct.IsCancellationRequested)
#pragma warning restore CA1031
        {
            LogNotAccepted(logger, tenant, n.Attempts, e.GetType().Name);
            return (n.Id, n.Attempts >= MaxAttempts ? "failed" : "waiting");
        }
    }

    private async Task FinishAsync(Guid tenant, List<(long Id, string Status)> results, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(new TenantId(tenant), ct);
        await tx.Command("UPDATE admission.step s SET notice_status = r.status FROM unnest($1::bigint[], $2::text[]) AS r (id, status) WHERE s.id = r.id",
            results.Select(r => r.Id).ToArray(), results.Select(r => r.Status).ToArray()).RunAsync(ct);
        await tx.CommitAsync(ct);
    }

    public override void Dispose()
    {
        _wake.Dispose();
        base.Dispose();
    }

    [LoggerMessage(Level = LogLevel.Error, Message = "Sending admission notices failed; it will run again.")]
    private static partial void LogFailed(ILogger logger, Exception exception);

    [LoggerMessage(Level = LogLevel.Warning, Message = "An admission notice of tenant {Tenant} was not accepted (attempt {Attempt}): {Error}.")]
    private static partial void LogNotAccepted(ILogger logger, Guid tenant, int attempt, string error);
}
