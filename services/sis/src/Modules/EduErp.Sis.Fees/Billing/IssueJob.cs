using EduErp.Platform;
using EduErp.Platform.Data;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace EduErp.Sis.Fees.Billing;

/// <summary>
/// الإصدار الآلي: كل يوم من السادسة صباحًا بتوقيت المدرسة، للأقساط التي دخلت مدة الإصدار. القاعدة تقول من حان وقته
/// (<c>fees.due_to_issue</c>). نسختان من الخدمة لا تصدران مرتين: القفل ثم الفهرس الفريد يمنعان ذلك.
/// </summary>
internal sealed partial class IssueJob(TenantDataSource db, InvoiceIssuer issuer, IConfiguration configuration, ILogger<IssueJob> logger) : BackgroundService
{
    /// <summary>يعيد عدد الفواتير التي صدرت. <paramref name="now"/> للاختبار.</summary>
    public async Task<int> RunOnceAsync(DateTimeOffset now, CancellationToken ct)
    {
        var due = new List<(Guid Tenant, Guid Year, DateOnly DueOn, DateOnly Day)>();
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        await using (var cmd = tx.CreateCommand("SELECT tenant_id, academic_year_id, due_on, local_day FROM fees.due_to_issue($1)"))
        {
            cmd.Parameters.AddWithValue(now.ToUniversalTime());
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                due.Add((reader.GetGuid(0), reader.GetGuid(1), reader.GetFieldValue<DateOnly>(2), reader.GetFieldValue<DateOnly>(3)));
            }
        }

        var issued = 0;
        foreach (var school in due.GroupBy(d => d.Tenant))
        {
            try
            {
                foreach (var (tenant, year, dueOn, _) in school)
                {
                    await using var tx = await db.BeginAsync(new TenantId(tenant), ct);
                    var result = await issuer.IssueInstallmentAsync(tx, year, dueOn, user: null, ct);
                    await tx.CommitAsync(ct);
                    issued += result.Invoices;
                    LogIssued(logger, tenant, dueOn, result.Invoices, result.Blocked);
                }

                await using (var tx = await db.BeginAsync(new TenantId(school.Key), ct))
                {
                    await using var cmd = tx.CreateCommand("UPDATE fees.settings SET auto_issued_on = $1");
                    cmd.Parameters.AddWithValue(school.First().Day);
                    await cmd.ExecuteNonQueryAsync(ct);
                    await tx.CommitAsync(ct);
                }
            }
            catch (IssueRefusedException e)
            {
                LogRefused(logger, school.Key, e.Code);
            }
            catch (Exception e) when (e is not OperationCanceledException || !ct.IsCancellationRequested)
            {
                LogFailed(logger, school.Key, e); // مدرسة واحدة لا توقف غيرها، وتُعاد في الدورة التالية
            }
        }

        return issued;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        var interval = configuration.GetValue("Fees:JobsInterval", TimeSpan.FromMinutes(10));
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                await RunOnceAsync(DateTimeOffset.UtcNow, stoppingToken);
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                return;
            }
#pragma warning disable CA1031 // الحلقة تستمر بعد أي عطل، وتسجله
            catch (Exception e)
#pragma warning restore CA1031
            {
                LogLoopFailed(logger, e);
            }

            await Task.Delay(interval, stoppingToken).ConfigureAwait(ConfigureAwaitOptions.SuppressThrowing);
        }
    }

    [LoggerMessage(Level = LogLevel.Information, Message = "Issued {Count} invoices of tenant {Tenant} due on {DueOn}; {Blocked} students are blocked.")]
    private static partial void LogIssued(ILogger logger, Guid tenant, DateOnly dueOn, int count, int blocked);

    [LoggerMessage(Level = LogLevel.Warning, Message = "Invoices of tenant {Tenant} were not issued: {Reason}.")]
    private static partial void LogRefused(ILogger logger, Guid tenant, string reason);

    [LoggerMessage(Level = LogLevel.Error, Message = "Issuing invoices of tenant {Tenant} failed; retrying at the next interval.")]
    private static partial void LogFailed(ILogger logger, Guid tenant, Exception exception);

    [LoggerMessage(Level = LogLevel.Error, Message = "The invoice issuing loop failed; retrying at the next interval.")]
    private static partial void LogLoopFailed(ILogger logger, Exception exception);
}
