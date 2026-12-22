using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Platform.Security;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using NpgsqlTypes;

namespace EduErp.Sis.Students;

/// <summary>
/// تدوير مفتاح الحقول الصحية: كل صف بمفتاح غير الحالي يُفك بمفتاحه ويعاد تشفيره بالحالي، صفًا صفًا في معاملة مستأجره.
/// خطوات التدوير: يُضاف المفتاح الجديد ويصير الحالي، فتكتب الكتابات الجديدة به وتعيد هذه المهمة تشفير القديم؛
/// وحين لا يبقى صف بالقديم (<see cref="RotateBatchAsync"/> تعيد صفرًا) يُحذف المفتاح القديم من الإعداد.
/// </summary>
internal sealed partial class HealthKeyRotation(
    TenantDataSource db, FieldCipher cipher, IOptions<FieldEncryptionOptions> options, ILogger<HealthKeyRotation> logger) : BackgroundService
{
    /// <summary>يعيد تشفير دفعة، ويعيد عدد ما أعاد تشفيره. الصف الذي مفتاحه غير متاح يُسجَّل ويُترك.</summary>
    public async Task<int> RotateBatchAsync(CancellationToken cancellationToken)
    {
        var pending = new List<(Guid Tenant, Guid Student)>();
        await using (var tx = await db.BeginWithoutTenantAsync(cancellationToken))
        {
            await using var cmd = tx.CreateCommand("SELECT tenant_id, student_id FROM student.health_records_to_rotate($1, $2)");
            cmd.Parameters.AddWithValue(NpgsqlDbType.Smallint, cipher.CurrentVersion);
            cmd.Parameters.AddWithValue(options.Value.RotationBatchSize);
            await using var reader = await cmd.ExecuteReaderAsync(cancellationToken);
            while (await reader.ReadAsync(cancellationToken))
            {
                pending.Add((reader.GetGuid(0), reader.GetGuid(1)));
            }
        }

        var rotated = 0;
        foreach (var (tenant, student) in pending)
        {
            if (await RotateOneAsync(tenant, student, cancellationToken))
            {
                rotated++;
            }
        }

        return rotated;
    }

    private async Task<bool> RotateOneAsync(Guid tenant, Guid student, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(new TenantId(tenant), ct);
        await using (var check = tx.CreateCommand("SELECT key_version FROM student.health_record WHERE student_id = $1 FOR UPDATE"))
        {
            check.Parameters.AddWithValue(student);
            var version = await check.ExecuteScalarAsync(ct) as short?;
            if (version is null || version == cipher.CurrentVersion)
            {
                return false; // كُتب بالمفتاح الحالي بعد اختياره
            }

            if (!cipher.CanRead(version.Value))
            {
                LogMissingKey(logger, version.Value);
                return false;
            }
        }

        var record = await HealthEndpoints.ReadAsync(tx, cipher, tenant, student, forUpdate: true, ct);
        await using var cmd = tx.CreateCommand("""
            UPDATE student.health_record SET allergies_enc = $2, conditions_enc = $3, medications_enc = $4, key_version = $5
            WHERE student_id = $1
            """);
        cmd.Parameters.AddWithValue(student);
        HealthEndpoints.AddEncrypted(cmd, cipher, tenant, student, "allergies", record!.Allergies);
        HealthEndpoints.AddEncrypted(cmd, cipher, tenant, student, "conditions", record.Conditions);
        HealthEndpoints.AddEncrypted(cmd, cipher, tenant, student, "medications", record.Medications);
        cmd.Parameters.AddWithValue(cipher.CurrentVersion);
        await cmd.ExecuteNonQueryAsync(ct);
        await tx.CommitAsync(ct);
        return true;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                int rotated;
                do
                {
                    rotated = await RotateBatchAsync(stoppingToken);
                    if (rotated > 0)
                    {
                        LogRotated(logger, rotated, cipher.CurrentVersion);
                    }
                }
                while (rotated == options.Value.RotationBatchSize);
            }
            catch (Exception e) when (e is not OperationCanceledException)
            {
                LogFailed(logger, e);
            }

            try
            {
                await Task.Delay(options.Value.RotationInterval, stoppingToken);
            }
            catch (OperationCanceledException)
            {
                return;
            }
        }
    }

    [LoggerMessage(Level = LogLevel.Information, Message = "Re-encrypted {Count} health records with key version {Version}.")]
    private static partial void LogRotated(ILogger logger, int count, short version);

    [LoggerMessage(Level = LogLevel.Error, Message = "Health records use key version {Version}, which is not configured; they cannot be read.")]
    private static partial void LogMissingKey(ILogger logger, short version);

    [LoggerMessage(Level = LogLevel.Error, Message = "Health key rotation failed; retrying at the next interval.")]
    private static partial void LogFailed(ILogger logger, Exception exception);
}
