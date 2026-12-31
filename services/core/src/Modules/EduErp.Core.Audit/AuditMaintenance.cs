using EduErp.Platform.Data;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace EduErp.Core.Audit;

/// <summary>كل يوم: أقسام الأشهر القادمة، وحذف ما أتم ثلاث سنوات.</summary>
internal sealed partial class AuditMaintenance(TenantDataSource db, TimeProvider time, ILogger<AuditMaintenance> logger) : BackgroundService
{
    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        var wait = TimeSpan.FromMinutes(1);
        while (!stoppingToken.IsCancellationRequested)
        {
            await Task.Delay(wait, stoppingToken).ConfigureAwait(ConfigureAwaitOptions.SuppressThrowing);
            wait = TimeSpan.FromDays(1);
            if (stoppingToken.IsCancellationRequested)
            {
                return;
            }

            try
            {
                foreach (var (change, partition) in await RunAsync(DateOnly.FromDateTime(time.GetUtcNow().UtcDateTime), stoppingToken))
                {
                    LogChange(logger, change, partition);
                }
            }
#pragma warning disable CA1031 // يعود غدًا، والأقسام الموجودة تكفي ثلاثة أشهر
            catch (Exception e) when (!stoppingToken.IsCancellationRequested)
#pragma warning restore CA1031
            {
                LogFailed(logger, e);
            }
        }
    }

    internal async Task<List<(string Change, string Partition)>> RunAsync(DateOnly today, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        var changes = await tx.Command("SELECT change, partition_name FROM audit.maintain($1)", today).ListAsync(r => (r.GetString(0), r.GetString(1)), ct);
        await tx.CommitAsync(ct);
        return changes;
    }

    [LoggerMessage(Level = LogLevel.Information, Message = "Audit log partition {Partition} {Change}.")]
    private static partial void LogChange(ILogger logger, string change, string partition);

    [LoggerMessage(Level = LogLevel.Error, Message = "Maintaining the audit log partitions failed; it will run again.")]
    private static partial void LogFailed(ILogger logger, Exception exception);
}
