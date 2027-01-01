using EduErp.Platform.Data;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace EduErp.Platform.Messaging;

/// <summary>
/// ما نُشر من الأحداث فيه أسماء، ولا يلزم بعد أسبوعين. وما استُلم يبقى معرّفه شهرين، فلا يُعالج حدث مرتين. والمدد في
/// <c>platform.forget_old_messages</c>. بدفعات صغيرة: الحذف لا يزاحم عمل النهار، ونسختان من الخدمة لا تضران.
/// </summary>
public sealed partial class MessageCleanup(TenantDataSource db, ILogger<MessageCleanup> logger) : BackgroundService
{
    private const int Batch = 5000;

    public async Task<int> RunOnceAsync(CancellationToken cancellationToken)
    {
        var total = 0;
        while (true)
        {
            await using var tx = await db.BeginWithoutTenantAsync(cancellationToken).ConfigureAwait(false);
            var deleted = (await tx.Command("SELECT platform.forget_old_messages($1)", Batch).ListAsync(r => r.GetInt32(0), cancellationToken).ConfigureAwait(false))[0];
            await tx.CommitAsync(cancellationToken).ConfigureAwait(false);
            total += deleted;
            if (deleted < Batch)
            {
                return total;
            }

            await Task.Delay(TimeSpan.FromMilliseconds(200), cancellationToken).ConfigureAwait(false);
        }
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        using var timer = new PeriodicTimer(TimeSpan.FromHours(1));
        while (await timer.WaitForNextTickAsync(stoppingToken).ConfigureAwait(false))
        {
            try
            {
                if (await RunOnceAsync(stoppingToken).ConfigureAwait(false) is > 0 and var deleted)
                {
                    LogDeleted(logger, deleted);
                }
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                return;
            }
#pragma warning disable CA1031 // التنظيف يُعاد بعد ساعة
            catch (Exception e)
#pragma warning restore CA1031
            {
                LogFailed(logger, e);
            }
        }
    }

    [LoggerMessage(Level = LogLevel.Information, Message = "Deleted {Count} old messages.")]
    private static partial void LogDeleted(ILogger logger, int count);

    [LoggerMessage(Level = LogLevel.Error, Message = "Deleting old messages failed; it will run again.")]
    private static partial void LogFailed(ILogger logger, Exception exception);
}
