using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace EduErp.Core.Identity.Signup;

/// <summary>كل ساعة: يحذف ما لم يكتمل بعد يوم. بريد وجوال كتبهما من لم يصر عميلًا لا يبقيان عندنا.</summary>
internal sealed partial class SignupCleanup(Signups signups, ILogger<SignupCleanup> logger) : BackgroundService
{
    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        while (!stoppingToken.IsCancellationRequested)
        {
            await Task.Delay(TimeSpan.FromHours(1), stoppingToken).ConfigureAwait(ConfigureAwaitOptions.SuppressThrowing);
            if (stoppingToken.IsCancellationRequested)
            {
                return;
            }

            try
            {
                await signups.CleanAsync(stoppingToken);
            }
#pragma warning disable CA1031 // يعود بعد ساعة
            catch (Exception e) when (!stoppingToken.IsCancellationRequested)
#pragma warning restore CA1031
            {
                LogFailed(logger, e);
            }
        }
    }

    [LoggerMessage(Level = LogLevel.Error, Message = "Deleting unfinished signups failed; it will run again.")]
    private static partial void LogFailed(ILogger logger, Exception exception);
}
