using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace EduErp.Sis.Attendance;

/// <summary>كل دقيقة: المدارس التي فعّلت التذكير، ومن حان موعدها منها يُذكَّر معلمو شعبها التي لم تُسجَّل. لا تذكير في إجازة ولا في عطلة الأسبوع.</summary>
internal sealed partial class AutomaticReminders(TenantDataSource db, IProfileNotifier notifier, IConfiguration configuration, ILogger<AutomaticReminders> logger) : BackgroundService
{
    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        using var timer = new PeriodicTimer(configuration.GetValue("Attendance:RemindersInterval", TimeSpan.FromMinutes(1)));
        do
        {
            try
            {
                List<Guid> tenants;
                await using (var tx = await db.BeginWithoutTenantAsync(stoppingToken))
                await using (var cmd = tx.CreateCommand("SELECT tenant_id FROM attendance.auto_remind_tenants()"))
                {
                    tenants = await cmd.ListAsync(r => r.GetGuid(0), stoppingToken);
                }

                foreach (var tenant in tenants)
                {
                    await TeacherReminders.SendDueAsync(db, notifier, logger, new TenantId(tenant), stoppingToken);
                }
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
        }
        while (await timer.WaitForNextTickAsync(stoppingToken).AsTask().ContinueWith(t => t.IsCompletedSuccessfully && t.Result, TaskScheduler.Default));
    }

    [LoggerMessage(Level = LogLevel.Error, Message = "Automatic teacher reminders failed; they will run again.")]
    private static partial void LogFailed(ILogger logger, Exception exception);
}
