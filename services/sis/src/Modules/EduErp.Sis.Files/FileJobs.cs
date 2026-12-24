using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Platform.Files;
using EduErp.Platform.Security;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using NpgsqlTypes;

namespace EduErp.Sis.Files;

/// <summary>
/// عملان دوريان: حذف محتوى ما أُغلق من المخزن بعد أن تخرج لحظة إغلاقه من نافذة الاستعادة، وإعادة تغليف مفاتيح الملفات بعد تدوير مفتاح التطبيق.
/// </summary>
internal sealed partial class FileJobs(TenantDataSource db, FileStore files, IBlobStore blobs, FieldCipher cipher, IConfiguration configuration, ILogger<FileJobs> logger) : BackgroundService
{
    /// <summary>أطول من نافذة الاستعادة إلى لحظة (35 يومًا): كل لحظة تُستعاد إليها القاعدة ملفاتها في المخزن.</summary>
    public static readonly TimeSpan KeepAfterDelete = TimeSpan.FromDays(45);

    private const int Batch = 200;

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        using var timer = new PeriodicTimer(configuration.GetValue("Files:JobsInterval", TimeSpan.FromMinutes(30)));
        do
        {
            try
            {
                while (await PurgeAsync(DateTimeOffset.UtcNow, null, stoppingToken) + await RotateAsync(null, stoppingToken) >= Batch)
                {
                    // دفعة كاملة: ربما بقي غيرها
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

    public async Task<int> PurgeAsync(DateTimeOffset now, Guid? only, CancellationToken ct)
    {
        var purged = 0;
        foreach (var (tenant, id) in await FindAsync("SELECT tenant_id, id FROM files.to_purge($1, $2)", (now - KeepAfterDelete).ToUniversalTime(), ct))
        {
            if (only is not null && tenant != only)
            {
                continue;
            }

            await blobs.DeleteAsync(BlobStores.Key(tenant, id), ct);
            await using var tx = await db.BeginAsync(new TenantId(tenant), ct);
            purged += await tx.Command("UPDATE files.file SET purged_at = now() WHERE id = $1", id).RunAsync(ct);
            await tx.CommitAsync(ct);
        }

        return purged;
    }

    public async Task<int> RotateAsync(Guid? only, CancellationToken ct)
    {
        var rotated = 0;
        foreach (var (tenant, id) in await FindAsync("SELECT tenant_id, id FROM files.to_rotate($1, $2)", cipher.CurrentVersion, ct))
        {
            if (only is not null && tenant != only)
            {
                continue;
            }

            await using var tx = await db.BeginAsync(new TenantId(tenant), ct);
            if (await files.RewrapAsync(tx, id, ct))
            {
                await tx.CommitAsync(ct);
                rotated++;
            }
        }

        return rotated;
    }

    private async Task<List<(Guid Tenant, Guid Id)>> FindAsync(string sql, object argument, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand(sql);
        cmd.Parameters.Add(argument is short version ? new() { Value = version, NpgsqlDbType = NpgsqlDbType.Smallint } : new() { Value = argument });
        cmd.Parameters.AddWithValue(Batch);
        var found = new List<(Guid, Guid)>();
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        while (await reader.ReadAsync(ct))
        {
            found.Add((reader.GetGuid(0), reader.GetGuid(1)));
        }

        return found;
    }

    [LoggerMessage(Level = LogLevel.Error, Message = "File jobs failed; they will run again.")]
    private static partial void LogFailed(ILogger logger, Exception exception);
}
