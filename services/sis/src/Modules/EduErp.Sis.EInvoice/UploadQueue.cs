using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Sis.EInvoice.Zatca;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using NpgsqlTypes;

namespace EduErp.Sis.EInvoice;

/// <summary>
/// طابور الإبلاغ: المستندات المنتظرة لكل المدارس، بترتيب سلسلة كل مدرسة، وبمعدل محدود. المستند يُحجز دقيقتين قبل إرساله
/// خارج المعاملة، فنسختان من الخدمة لا ترسلانه معًا، وما انقطع إرساله يعود وحده. العطل يُعاد بمهلة متزايدة حتى ساعة
/// (المهلة النظامية 24 ساعة)، والرفض نهائي ويظهر للمدرسة.
/// </summary>
internal sealed partial class UploadQueue(
    TenantDataSource db, SigningUnits units, IZatcaGateways gateways, IOptions<EInvoiceOptions> options, ILogger<UploadQueue> logger) : BackgroundService
{
    private static readonly TimeSpan[] Backoff = [TimeSpan.FromMinutes(1), TimeSpan.FromMinutes(5), TimeSpan.FromMinutes(15), TimeSpan.FromHours(1)];
    private const int BatchSize = 50;

    private sealed record Claimed(long Icv, Guid Uuid, string Hash, byte[] File, int Attempts);

    /// <summary>يرسل ما حان إرساله، ويعيد عدد ما أُبلغ. مدرسة متعثرة لا توقف غيرها.</summary>
    public async Task<int> RunOnceAsync(CancellationToken ct)
    {
        var tenants = new List<Guid>();
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        await using (var cmd = tx.CreateCommand("SELECT tenant_id FROM einvoice.waiting_uploads()"))
        await using (var reader = await cmd.ExecuteReaderAsync(ct))
        {
            while (await reader.ReadAsync(ct))
            {
                tenants.Add(reader.GetGuid(0));
            }
        }

        var reported = 0;
        foreach (var tenant in tenants)
        {
            try
            {
                reported += await RunTenantAsync(new TenantId(tenant), ct);
            }
            catch (Exception e) when (e is not OperationCanceledException || !ct.IsCancellationRequested)
            {
                LogTenantFailed(logger, tenant, e);
            }
        }

        return reported;
    }

    internal async Task<int> RunTenantAsync(TenantId tenant, CancellationToken ct)
    {
        var reported = 0;
        var pause = TimeSpan.FromSeconds(1 / Math.Max(options.Value.MaxUploadsPerSecond, 0.1));
        while (true)
        {
            OpenUnit? unit;
            List<Claimed> batch;
            await using (var tx = await db.BeginAsync(tenant, ct))
            {
                unit = await units.OpenAsync(tx, ct);
                batch = unit is null ? [] : await ClaimAsync(tx, unit.Environment, ct);
                await tx.CommitAsync(ct);
            }

            using (unit)
            {
                if (batch.Count == 0)
                {
                    return reported;
                }

                var gateway = gateways.For(unit!.Environment);
                foreach (var document in batch)
                {
                    var started = TimeProvider.System.GetTimestamp();
                    var result = await gateway.ReportAsync(unit.Token!, unit.Secret!, new OutgoingDocument(document.Uuid, document.Hash, EInvoicing.Decompress(document.File)), ct);
                    await RecordAsync(tenant, document, result, ct);
                    reported += result.Outcome == SubmissionResult.Reported ? 1 : 0;
                    if (result.Outcome == SubmissionResult.Retry)
                    {
                        return reported; // الواجهة متعثرة: لا فائدة من بقية الدفعة الآن
                    }

                    if (unit.Environment != ZatcaEnvironments.Stub && pause - TimeProvider.System.GetElapsedTime(started) is { Ticks: > 0 } rest)
                    {
                        await Task.Delay(rest, ct);
                    }
                }
            }
        }
    }

    private static async Task<List<Claimed>> ClaimAsync(TenantTransaction tx, string environment, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            WITH next AS (SELECT tenant_id, icv FROM einvoice.zatca_document
                          WHERE status = 'pending' AND next_attempt_at <= now() AND environment = $2 ORDER BY icv LIMIT $1 FOR UPDATE SKIP LOCKED),
                 taken AS (UPDATE einvoice.zatca_document d SET next_attempt_at = now() + interval '2 minutes', attempts = least(attempts + 1, 1000)
                           FROM next WHERE d.tenant_id = next.tenant_id AND d.icv = next.icv RETURNING d.tenant_id, d.icv, d.uuid, d.invoice_hash, d.attempts)
            SELECT t.icv, t.uuid, t.invoice_hash, f.xml_gzip, t.attempts FROM taken t JOIN einvoice.document_file f ON f.tenant_id = t.tenant_id AND f.icv = t.icv ORDER BY t.icv
            """);
        cmd.Parameters.AddWithValue(BatchSize);
        cmd.Parameters.AddWithValue(environment);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var batch = new List<Claimed>();
        while (await reader.ReadAsync(ct))
        {
            batch.Add(new Claimed(reader.GetInt64(0), reader.GetGuid(1), reader.GetString(2), reader.GetFieldValue<byte[]>(3), reader.GetInt16(4)));
        }

        return batch;
    }

    private async Task RecordAsync(TenantId tenant, Claimed document, SubmissionResult result, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(tenant, ct);
        await using var cmd = tx.CreateCommand("""
            UPDATE einvoice.zatca_document SET status = $2, submitted_at = CASE WHEN $2 = 'pending' THEN submitted_at ELSE now() END,
                   response = $3, last_error = $4, next_attempt_at = now() + $5
            WHERE icv = $1 AND status = 'pending'
            """);
        cmd.Parameters.AddWithValue(document.Icv);
        cmd.Parameters.AddWithValue(result.Outcome == SubmissionResult.Retry ? "pending" : result.Outcome);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, result.Response);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)result.Error ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Interval, Backoff[Math.Min(document.Attempts, Backoff.Length) - 1]);
        await cmd.ExecuteNonQueryAsync(ct);
        await tx.CommitAsync(ct);
        if (result.Outcome == SubmissionResult.Rejected)
        {
            LogRejected(logger, tenant.Value, document.Icv, result.Error);
        }
        else if (result.Outcome == SubmissionResult.Retry)
        {
            LogRetry(logger, tenant.Value, document.Icv, document.Attempts, result.Error);
        }
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                var reported = await RunOnceAsync(stoppingToken);
                if (reported > 0)
                {
                    LogReported(logger, reported);
                }

                await Task.Delay(options.Value.PollInterval, stoppingToken);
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
                await Task.Delay(options.Value.PollInterval, stoppingToken).ConfigureAwait(ConfigureAwaitOptions.SuppressThrowing);
            }
        }
    }

    [LoggerMessage(Level = LogLevel.Information, Message = "Reported {Count} e-invoice documents.")]
    private static partial void LogReported(ILogger logger, int count);

    [LoggerMessage(Level = LogLevel.Error, Message = "E-invoice document {Icv} of tenant {Tenant} was rejected: {Error}")]
    private static partial void LogRejected(ILogger logger, Guid tenant, long icv, string? error);

    [LoggerMessage(Level = LogLevel.Warning, Message = "E-invoice document {Icv} of tenant {Tenant} was not reported (attempt {Attempt}): {Error}; retrying later.")]
    private static partial void LogRetry(ILogger logger, Guid tenant, long icv, int attempt, string? error);

    [LoggerMessage(Level = LogLevel.Error, Message = "Reporting e-invoices of tenant {Tenant} failed.")]
    private static partial void LogTenantFailed(ILogger logger, Guid tenant, Exception exception);

    [LoggerMessage(Level = LogLevel.Error, Message = "The e-invoice upload loop failed; retrying.")]
    private static partial void LogFailed(ILogger logger, Exception exception);
}
