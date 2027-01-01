using EduErp.Platform;
using EduErp.Platform.Data;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace EduErp.Sis.Lifecycle;

/// <summary>التصدير المطلوب، والحذف الموافق عليه، وأرشيف انتهت مدته. طلب التصدير يوقظها، والباقي بدورها.</summary>
internal sealed partial class LifecycleJob(TenantDataSource db, SchoolExport export, Deletion deletion, IConfiguration configuration, ILogger<LifecycleJob> logger) : BackgroundService
{
    private const int MaxAttempts = 3;
    private static readonly TimeSpan Lease = TimeSpan.FromMinutes(5);

    /// <summary>أسبوع يكفي للتنزيل، وتصدير جديد متاح دائمًا.</summary>
    public static readonly TimeSpan ExportLife = TimeSpan.FromDays(7);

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
        var interval = configuration.GetValue("Lifecycle:JobsInterval", TimeSpan.FromMinutes(1));
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                await RunAsync(null, DateTimeOffset.UtcNow, stoppingToken);
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                return;
            }
#pragma warning disable CA1031 // الحلقة تستمر بعد أي عطل، وتسجله
            catch (Exception e)
#pragma warning restore CA1031
            {
                LogFailed(logger, "lifecycle", Guid.Empty, e);
            }

            await ((Task)_wake.WaitAsync(interval, stoppingToken)).ConfigureAwait(ConfigureAwaitOptions.SuppressThrowing);
        }
    }

    public async Task RunAsync(Guid? only, DateTimeOffset now, CancellationToken ct)
    {
        List<(Guid Tenant, Guid Id)> exports;
        List<Guid> deletions;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            exports = await tx.Command("SELECT tenant_id, id FROM lifecycle.waiting_exports($1)", now.ToUniversalTime()).ListAsync(r => (r.GetGuid(0), r.GetGuid(1)), ct);
            deletions = await tx.Command("SELECT tenant_id FROM lifecycle.open_deletions()").ListAsync(r => r.GetGuid(0), ct);
            await tx.Command("SELECT lifecycle.expire_archives()").ListAsync(r => r.GetInt32(0), ct);
            await tx.CommitAsync(ct);
        }

        foreach (var (tenant, id) in exports.Where(e => only is null || e.Tenant == only))
        {
            await GuardedAsync("export", tenant, () => ExportAsync(new TenantId(tenant), id, now, ct), ct);
        }

        foreach (var tenant in deletions.Where(t => only is null || t == only))
        {
            await GuardedAsync("deletion", tenant, () => deletion.RunAsync(new TenantId(tenant), now, ct), ct);
        }
    }

    private async Task GuardedAsync(string what, Guid tenant, Func<Task> run, CancellationToken ct)
    {
        try
        {
            await run();
        }
#pragma warning disable CA1031 // مدرسة متعثرة لا توقف غيرها، وتعود في الدور التالي
        catch (Exception e) when (!ct.IsCancellationRequested)
#pragma warning restore CA1031
        {
            LogFailed(logger, what, tenant, e);
        }
    }

    private async Task ExportAsync(TenantId tenant, Guid id, DateTimeOffset now, CancellationToken ct)
    {
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            var claimed = await tx.Command("""
                UPDATE lifecycle.export SET lease_until = now() + $2, attempts = attempts + 1, status = CASE WHEN attempts >= $3 THEN 'failed' ELSE status END, finished_at = CASE WHEN attempts >= $3 THEN now() END
                WHERE id = $1 AND status = 'waiting' AND (lease_until IS NULL OR lease_until < now()) RETURNING status
                """, id, Lease, MaxAttempts).ListAsync(r => r.GetString(0), ct);
            await tx.CommitAsync(ct);
            if (claimed.Count == 0 || claimed[0] == "failed")
            {
                return;
            }
        }

        var renewed = DateTimeOffset.UtcNow;
        async Task Alive()
        {
            if (DateTimeOffset.UtcNow - renewed > Lease / 5)
            {
                renewed = DateTimeOffset.UtcNow;
                await using var tx = await db.BeginAsync(tenant, ct);
                await tx.Command("UPDATE lifecycle.export SET lease_until = now() + $2 WHERE id = $1", id, Lease).RunAsync(ct);
                await tx.CommitAsync(ct);
            }
        }

        BuiltExport built;
        try
        {
            built = await export.BuildAsync(tenant, now, now + ExportLife, Alive, ct);
        }
        catch
        {
            // الحجز يُحرَّر بعد دقيقة لا بعد خمس: العطل العابر لا يُطيل انتظار المدرسة
            await using var release = await db.BeginAsync(tenant, CancellationToken.None);
            await release.Command("UPDATE lifecycle.export SET lease_until = now() + interval '1 minute' WHERE id = $1", id).RunAsync(CancellationToken.None);
            await release.CommitAsync(CancellationToken.None);
            throw;
        }

        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            await tx.Command("UPDATE lifecycle.export SET status = 'done', parts = $2, rows = $3, files = $4, finished_at = now(), expires_at = $5, lease_until = NULL WHERE id = $1",
                id, Sql.JsonOf(built.Parts), built.Rows, built.Files, (now + ExportLife).ToUniversalTime()).RunAsync(ct);
            await tx.CommitAsync(ct);
        }
    }

    [LoggerMessage(Level = LogLevel.Error, Message = "The {Work} of school {Tenant} failed; it will run again.")]
    private static partial void LogFailed(ILogger logger, string work, Guid tenant, Exception exception);
}
