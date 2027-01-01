using EduErp.Platform;
using EduErp.Platform.Audit;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace EduErp.Sis.Admissions;

/// <summary>
/// حذف بيانات من لم يُسجَّل بعد المدة التي ضبطتها المدرسة: الطلب وملفاته ومواعيده وسجله، ويبقى سطر يثبت الحذف بلا أي بيان شخصي.
/// يعمل ولو توقفت الميزة أو الاشتراك: الوعد لولي الأمر لا للمدرسة.
/// </summary>
internal sealed partial class AdmissionRetention(TenantDataSource db, IFileStore files, IConfiguration configuration, ILogger<AdmissionRetention> logger) : BackgroundService
{
    private const int Batch = 200;

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        using var timer = new PeriodicTimer(configuration.GetValue("Admissions:RetentionInterval", TimeSpan.FromHours(1)));
        do
        {
            try
            {
                await RunAsync(DateTimeOffset.UtcNow, null, stoppingToken);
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
        while (await NextAsync(timer, stoppingToken));
    }

    private static async Task<bool> NextAsync(PeriodicTimer timer, CancellationToken ct)
    {
        try
        {
            return await timer.WaitForNextTickAsync(ct);
        }
        catch (OperationCanceledException)
        {
            return false;
        }
    }

    /// <summary>يعيد عدد ما حُذف. <paramref name="only"/> لاختبار مدرسة وحدها.</summary>
    public async Task<int> RunAsync(DateTimeOffset now, Guid? only, CancellationToken ct)
    {
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            await using var cmd = tx.CreateCommand("SELECT admission.clear_expired($1)");
            cmd.Parameters.AddWithValue(now.ToUniversalTime());
            await cmd.ExecuteNonQueryAsync(ct);
            await tx.CommitAsync(ct);
        }

        var deleted = 0;
        while (true)
        {
            var due = await DueAsync(now, ct);
            var mine = due.Where(d => only is null || d.Tenant == only).ToList();
            foreach (var (tenant, id, reason) in mine)
            {
                await using var tx = await db.BeginAsync(new TenantId(tenant), ct);
                // قد يكون عاد إليه ولي الأمر أو سجّله الموظف بين القراءة والقفل: يُسأل ثانية وهو مقفل
                await tx.Command("SELECT 1 FROM admission.application WHERE id = $1 FOR UPDATE", id).ListAsync(r => 0, ct);
                if ((await tx.Command("SELECT 1 FROM admission.to_delete($1, 100000) d WHERE d.id = $2", now.ToUniversalTime(), id).ListAsync(r => 0, ct)).Count == 0)
                {
                    continue;
                }

                await DeleteAsync(tx, id, reason, files, ct);
                await AuditTrail.RecordSystemAsync(tx, "admin", "admission.deleted", "admission.application", id.ToString(), ct);
                await tx.CommitAsync(ct);
                deleted++;
            }

            if (due.Count < Batch || mine.Count == 0)
            {
                break;
            }
        }

        if (deleted > 0)
        {
            LogDeleted(logger, deleted);
        }

        return deleted;
    }

    private async Task<List<(Guid Tenant, Guid Id, string Reason)>> DueAsync(DateTimeOffset now, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand("SELECT tenant_id, id, reason FROM admission.to_delete($1, $2)");
        cmd.Parameters.AddWithValue(now.ToUniversalTime());
        cmd.Parameters.AddWithValue(Batch);
        return await cmd.ListAsync(r => (r.GetGuid(0), r.GetGuid(1), r.GetString(2)), ct);
    }

    /// <summary>الملفات لا يفتحها أحد بعدها، ويُمحى محتواها من المخزن بعد أن تخرج لحظة الحذف من نافذة الاستعادة.</summary>
    public static async Task DeleteAsync(TenantTransaction tx, Guid id, string reason, IFileStore files, CancellationToken ct)
    {
        var stored = await tx.Command("SELECT file_id FROM admission.attachment WHERE application_id = $1", id).ListAsync(r => r.GetGuid(0), ct);
        await tx.Command("""
            INSERT INTO admission.deletion (tenant_id, number, last_status, academic_year_id, grade_id, campus_unit_id, submitted_at, files, reason)
            SELECT tenant_id, number, status, academic_year_id, grade_id, campus_unit_id, submitted_at, $2, $3 FROM admission.application WHERE id = $1
            """, id, (short)stored.Count, reason).RunAsync(ct);
        await tx.Command("DELETE FROM admission.application WHERE id = $1", id).RunAsync(ct);
        foreach (var file in stored)
        {
            await files.DeleteAsync(tx, file, ct);
        }
    }

    [LoggerMessage(Level = LogLevel.Error, Message = "Deleting expired admission applications failed; it will run again.")]
    private static partial void LogFailed(ILogger logger, Exception exception);

    [LoggerMessage(Level = LogLevel.Information, Message = "Deleted {Count} expired admission applications.")]
    private static partial void LogDeleted(ILogger logger, int count);
}
