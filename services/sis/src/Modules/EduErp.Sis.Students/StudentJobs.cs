using EduErp.Platform.Data;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace EduErp.Sis.Students;

/// <summary>
/// مهام دورية لكل المدارس، كل ساعة: عدد الطلاب المسجلين اليوم بتوقيت كل مدرسة إلى النواة (للفوترة وحد الباقة)، وحذف
/// ملفات الاستيراد المتروكة. النواة تستبدل قراءة اليوم نفسه، فتكرار الإرسال أو نسختان من الخدمة لا يضران، وما فشل
/// إرساله يُعاد في الدورة التالية.
/// </summary>
internal sealed partial class StudentJobs(TenantDataSource db, CoreProfiles core, IConfiguration configuration, ILogger<StudentJobs> logger) : BackgroundService
{
    /// <summary>يرسل ما تغيّر أو لم يُرسل اليوم، ويعيد عدد المدارس التي أُرسلت قراءتها.</summary>
    public async Task<int> ReportUsageAsync(CancellationToken cancellationToken)
    {
        var readings = new List<(Guid Tenant, DateOnly Day, int Value)>();
        await using (var tx = await db.BeginWithoutTenantAsync(cancellationToken))
        {
            await using var cmd = tx.CreateCommand("SELECT tenant_id, measured_on, value FROM student.usage_to_report()");
            await using var reader = await cmd.ExecuteReaderAsync(cancellationToken);
            while (await reader.ReadAsync(cancellationToken))
            {
                readings.Add((reader.GetGuid(0), reader.GetFieldValue<DateOnly>(1), reader.GetInt32(2)));
            }
        }

        var sent = 0;
        foreach (var (tenant, day, value) in readings)
        {
            try
            {
                await core.ReportEnrolledAsync(tenant, day, value, cancellationToken);
            }
            catch (HttpRequestException e)
            {
                LogUsageFailed(logger, tenant, e); // مدرسة واحدة لا توقف غيرها
                continue;
            }

            await using var tx = await db.BeginAsync(new Platform.TenantId(tenant), cancellationToken);
            await using var cmd = tx.CreateCommand("""
                INSERT INTO student.usage_report (tenant_id, measured_on, value) VALUES ($1, $2, $3)
                ON CONFLICT (tenant_id, measured_on) DO UPDATE SET value = EXCLUDED.value, sent_at = now()
                """);
            cmd.Parameters.AddWithValue(tenant);
            cmd.Parameters.AddWithValue(day);
            cmd.Parameters.AddWithValue(value);
            await cmd.ExecuteNonQueryAsync(cancellationToken);
            await tx.CommitAsync(cancellationToken);
            sent++;
        }

        return sent;
    }

    public async Task<int> DeleteAbandonedImportsAsync(CancellationToken cancellationToken)
    {
        await using var tx = await db.BeginWithoutTenantAsync(cancellationToken);
        await using var cmd = tx.CreateCommand("SELECT student.delete_abandoned_imports()");
        var deleted = (int)(await cmd.ExecuteScalarAsync(cancellationToken))!;
        await tx.CommitAsync(cancellationToken);
        return deleted;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        var interval = configuration.GetValue("Students:JobsInterval", TimeSpan.FromHours(1));
        try
        {
            while (true)
            {
                foreach (var job in (Func<CancellationToken, Task<int>>[])[ReportUsageAsync, DeleteAbandonedImportsAsync])
                {
                    try
                    {
                        var count = await job(stoppingToken);
                        LogDone(logger, job.Method.Name, count);
                    }
                    catch (Exception e) when (e is not OperationCanceledException || !stoppingToken.IsCancellationRequested)
                    {
                        LogFailed(logger, job.Method.Name, e);
                    }
                }

                await Task.Delay(interval, stoppingToken);
            }
        }
        catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
        {
            // إيقاف الخدمة
        }
    }

    [LoggerMessage(Level = LogLevel.Information, Message = "{Job}: {Count}.")]
    private static partial void LogDone(ILogger logger, string job, int count);

    [LoggerMessage(Level = LogLevel.Warning, Message = "Enrolled count of tenant {Tenant} was not reported; retrying at the next interval.")]
    private static partial void LogUsageFailed(ILogger logger, Guid tenant, Exception exception);

    [LoggerMessage(Level = LogLevel.Error, Message = "{Job} failed; retrying at the next interval.")]
    private static partial void LogFailed(ILogger logger, string job, Exception exception);
}
