using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace EduErp.Core.Commerce.Billing;

/// <summary>
/// حلقتان: المحرك (كل ما هو يومي، والقاعدة تقول ما حان)، وما ينتظره العميل: اعتماد الفاتورة، ورقم سدادها، ومال وصل، ورسائله.
/// </summary>
internal sealed partial class BillingJob(BillingEngine engine, Clearance clearance, Collection collection, Notices notices, Deletions deletions, IOptions<BillingOptions> options, ILogger<BillingJob> logger) : BackgroundService
{
    private static readonly TimeSpan Warmup = TimeSpan.FromSeconds(5);

    protected override Task ExecuteAsync(CancellationToken stoppingToken)
    {
        var daily = options.Value.JobsInterval;
        var often = daily > TimeSpan.FromMinutes(30) ? daily : daily < TimeSpan.FromSeconds(30) ? daily : TimeSpan.FromSeconds(30); // الاختبار يطيل المدة ليشغّلها بنفسه
        return Task.WhenAll(
            LoopAsync(daily, stoppingToken, ("engine", engine.RunAsync), ("sweep", collection.SweepAsync), ("charge", collection.ChargeDueAsync)),
            LoopAsync(often, stoppingToken, ("hook", collection.RegisterHookAsync), ("clearance", clearance.RunAsync), ("sadad", collection.IssueNumbersAsync), ("notices", (_, ct) => notices.SendAsync(ct)), ("deletions", deletions.RunAsync)));
    }

    private async Task LoopAsync(TimeSpan interval, CancellationToken ct, params (string Name, Func<DateTimeOffset, CancellationToken, Task<int>> Run)[] steps)
    {
        // الخدمة تستقبل أولًا: إشعار البوابة، وفي التطوير البوابة نفسها، داخل هذه الخدمة
        await Task.Delay(interval < Warmup ? interval : Warmup, ct).ConfigureAwait(ConfigureAwaitOptions.SuppressThrowing);
        while (!ct.IsCancellationRequested)
        {
            foreach (var (name, run) in steps)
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
#pragma warning disable CA1031 // خطوة متعثرة لا توقف ما بعدها، وتعود في الدور التالي
                catch (Exception e)
#pragma warning restore CA1031
                {
                    LogFailed(logger, name, e);
                }
            }

            await Task.Delay(interval, ct).ConfigureAwait(ConfigureAwaitOptions.SuppressThrowing);
        }
    }

    [LoggerMessage(Level = LogLevel.Debug, Message = "The {Job} job finished its round of {Started:yyyy-MM-ddTHH:mm:ss}Z.")]
    private static partial void LogRan(ILogger logger, string job, DateTimeOffset started);

    [LoggerMessage(Level = LogLevel.Error, Message = "The billing step {Step} failed; it will run again.")]
    private static partial void LogFailed(ILogger logger, string step, Exception exception);
}
