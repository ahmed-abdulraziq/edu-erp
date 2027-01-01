using EduErp.Sis.Fees.Collection.Gateway;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace EduErp.Sis.Fees.Collection;

/// <summary>
/// حلقتان: ما ينتظره ولي الأمر (رسائله، ودفعاته التي لم يصل إشعارها، وما رُد إلى بطاقته ولم يصل جوابه) كل نصف دقيقة، والمهام اليومية (التذكير والمطابقة) مع
/// مهام الرسوم الأخرى. القاعدة تقول ما حان وقته، فإعادة التشغيل لا تُضيّع يومًا.
/// </summary>
internal sealed partial class CollectionJob(MessageJob messages, Checkouts checkouts, Refunds refunds, Reconciliation reconciliation, IConfiguration configuration, ILogger<CollectionJob> logger) : BackgroundService
{
    protected override Task ExecuteAsync(CancellationToken stoppingToken)
    {
        var daily = configuration.GetValue("Fees:JobsInterval", TimeSpan.FromMinutes(10));
        return Task.WhenAll(
            LoopAsync("messages", Min(daily, TimeSpan.FromSeconds(30)), messages.SendWaitingAsync, stoppingToken),
            LoopAsync("checkouts", Min(daily, TimeSpan.FromSeconds(30)), checkouts.CheckWaitingAsync, stoppingToken),
            LoopAsync("refunds", Min(daily, TimeSpan.FromSeconds(30)), refunds.SettleWaitingAsync, stoppingToken),
            LoopAsync("reminders", daily, messages.RemindAsync, stoppingToken),
            LoopAsync("reconciliation", daily, reconciliation.RunDueAsync, stoppingToken));
    }

    // الاختبار يطيل المدة كلها ليشغّل المهام بنفسه
    private static TimeSpan Min(TimeSpan jobs, TimeSpan often) => jobs > TimeSpan.FromMinutes(30) ? jobs : jobs < often ? jobs : often;

    private async Task LoopAsync(string name, TimeSpan interval, Func<DateTimeOffset, CancellationToken, Task<int>> run, CancellationToken ct)
    {
        while (!ct.IsCancellationRequested)
        {
            try
            {
                var now = DateTimeOffset.UtcNow;
                await run(now, ct);
                LogRan(logger, name, now);
            }
            catch (OperationCanceledException) when (ct.IsCancellationRequested)
            {
                return;
            }
#pragma warning disable CA1031 // الحلقة تستمر بعد أي عطل، وتسجله
            catch (Exception e)
#pragma warning restore CA1031
            {
                LogFailed(logger, name, e);
            }

            await Task.Delay(interval, ct).ConfigureAwait(ConfigureAwaitOptions.SuppressThrowing);
        }
    }

    [LoggerMessage(Level = LogLevel.Debug, Message = "The {Job} job finished its round of {Started:yyyy-MM-ddTHH:mm:ss}Z.")]
    private static partial void LogRan(ILogger logger, string job, DateTimeOffset started);

    [LoggerMessage(Level = LogLevel.Error, Message = "The {Job} job failed; it will run again.")]
    private static partial void LogFailed(ILogger logger, string job, Exception exception);
}
