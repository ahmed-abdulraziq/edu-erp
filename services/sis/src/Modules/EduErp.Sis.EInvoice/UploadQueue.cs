using System.Diagnostics;
using System.Diagnostics.Metrics;
using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Platform.Zatca;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using NpgsqlTypes;

namespace EduErp.Sis.EInvoice;

/// <summary>
/// طابور الإبلاغ: المستندات المنتظرة لكل المدارس، بترتيب سلسلة كل مدرسة، وعدة مدارس معًا، وبمعدل محدود للجميع. المستند يُحجز دقيقتين قبل إرساله
/// خارج المعاملة، فنسختان من الخدمة لا ترسلانه معًا، وما انقطع إرساله يعود وحده. العطل يُعاد بمهلة متزايدة حتى ساعة
/// (المهلة النظامية 24 ساعة)، والرفض نهائي ويظهر للمدرسة.
/// </summary>
internal sealed partial class UploadQueue(
    TenantDataSource db, SigningUnits units, IZatcaGateways gateways, IOptions<EInvoiceOptions> options, ILogger<UploadQueue> logger) : BackgroundService
{
    private static readonly TimeSpan[] Backoff = [TimeSpan.FromMinutes(1), TimeSpan.FromMinutes(5), TimeSpan.FromMinutes(15), TimeSpan.FromHours(1)];
    private const int BatchSize = 50;

    /// <summary>دفعات المدرسة في الدورة الواحدة، ثم تعود إلى آخر الصف: قسط مدرسة كبيرة لا يحجز فاتورة صدرت لغيرها.</summary>
    private const int BatchesPerTurn = 4;

    public const string MeterName = "EduErp.EInvoice";
    private static readonly Meter Meter = new(MeterName);
    private static readonly Counter<long> Documents = Meter.CreateCounter<long>("edu.einvoice.documents", "{document}", "مستندات أُرسلت للهيئة، بنتيجتها");
    private static double _oldestWaiting;
    private static readonly ObservableGauge<double> OldestWaiting = Meter.CreateObservableGauge("edu.einvoice.oldest_waiting", () => Volatile.Read(ref _oldestWaiting), "s", "عمر أقدم مستند لم يُبلَّغ");

    private readonly Lock _turns = new();
    private long _nextTurn = Stopwatch.GetTimestamp();

    private sealed record Claimed(long Icv, Guid Uuid, string Hash, byte[] File, int Attempts);

    /// <summary>يرسل ما حان إرساله الآن، ويعيد عدد ما أُبلغ.</summary>
    public async Task<int> RunOnceAsync(CancellationToken ct)
    {
        var reported = 0;
        var parallel = new ParallelOptions { MaxDegreeOfParallelism = Parallelism, CancellationToken = ct };
        await Parallel.ForEachAsync(await WaitingAsync(ct), parallel, async (tenant, token) => Interlocked.Add(ref reported, await TryTenantAsync(tenant, token)));
        return reported;
    }

    private int Parallelism => Math.Max(options.Value.ParallelSchools, 1);

    /// <summary>المدارس التي لها ما حان إرساله. ومعه عمر أقدم مستند منتظر، للتنبيه.</summary>
    private async Task<List<Guid>> WaitingAsync(CancellationToken ct)
    {
        var tenants = new List<Guid>();
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using (var cmd = tx.CreateCommand("SELECT tenant_id FROM einvoice.waiting_uploads()"))
        await using (var reader = await cmd.ExecuteReaderAsync(ct))
        {
            while (await reader.ReadAsync(ct))
            {
                tenants.Add(reader.GetGuid(0));
            }
        }

        await using var age = tx.CreateCommand("SELECT einvoice.oldest_waiting_seconds()");
        Volatile.Write(ref _oldestWaiting, (double)(await age.ExecuteScalarAsync(ct))!);
        return tenants;
    }

    /// <summary>دور مدرسة واحدة. مدرسة متعثرة لا توقف غيرها.</summary>
    private async Task<int> TryTenantAsync(Guid tenant, CancellationToken ct)
    {
        try
        {
            return await RunTenantAsync(new TenantId(tenant), ct);
        }
#pragma warning disable CA1031 // يُسجَّل، والمستند يعود بعد مدة حجزه
        catch (Exception e) when (!ct.IsCancellationRequested)
#pragma warning restore CA1031
        {
            LogTenantFailed(logger, tenant, e);
            return 0;
        }
    }

    /// <summary>ينتظر دوره في المعدل المشترك بين كل المدارس.</summary>
    private Task TurnAsync(CancellationToken ct)
    {
        TimeSpan wait;
        lock (_turns)
        {
            var now = Stopwatch.GetTimestamp();
            var turn = Math.Max(_nextTurn, now);
            _nextTurn = turn + (long)(Stopwatch.Frequency / Math.Max(options.Value.MaxUploadsPerSecond, 0.1));
            wait = Stopwatch.GetElapsedTime(now, turn);
        }

        return wait > TimeSpan.Zero ? Task.Delay(wait, ct) : Task.CompletedTask;
    }

    internal async Task<int> RunTenantAsync(TenantId tenant, CancellationToken ct)
    {
        var reported = 0;
        for (var turn = 0; turn < BatchesPerTurn; turn++)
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
                    if (unit.Environment != ZatcaEnvironments.Stub || options.Value.StubLatency > TimeSpan.Zero)
                    {
                        await TurnAsync(ct);
                    }

                    var result = await gateway.ReportAsync(unit.Token!, unit.Secret!, new OutgoingDocument(document.Uuid, document.Hash, EInvoicing.Decompress(document.File)), ct);
                    await RecordAsync(tenant, document, result, ct);
                    reported += result.Outcome == SubmissionResult.Reported ? 1 : 0;
                    if (result.Outcome == SubmissionResult.Retry)
                    {
                        return reported; // الواجهة متعثرة: لا فائدة من بقية الدفعة الآن
                    }
                }
            }
        }

        return reported;
    }

    private async Task<List<Claimed>> ClaimAsync(TenantTransaction tx, string environment, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            WITH next AS (SELECT tenant_id, icv FROM einvoice.zatca_document
                          WHERE status = 'pending' AND next_attempt_at <= now() AND created_at <= now() - $3 AND environment = $2 ORDER BY icv LIMIT $1 FOR UPDATE SKIP LOCKED),
                 taken AS (UPDATE einvoice.zatca_document d SET next_attempt_at = now() + interval '2 minutes', attempts = least(attempts + 1, 1000)
                           FROM next WHERE d.tenant_id = next.tenant_id AND d.icv = next.icv RETURNING d.tenant_id, d.icv, d.uuid, d.invoice_hash, d.attempts)
            SELECT t.icv, t.uuid, t.invoice_hash, f.xml_gzip, t.attempts FROM taken t JOIN einvoice.document_file f ON f.tenant_id = t.tenant_id AND f.icv = t.icv ORDER BY t.icv
            """);
        cmd.Parameters.AddWithValue(BatchSize);
        cmd.Parameters.AddWithValue(environment);
        cmd.Parameters.AddWithValue(options.Value.HoldFor);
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
        Documents.Add(1, new KeyValuePair<string, object?>("outcome", result.Outcome));
        if (result.Outcome == SubmissionResult.Rejected)
        {
            LogRejected(logger, tenant.Value, document.Icv, result.Error);
        }
        else if (result.Outcome == SubmissionResult.Retry)
        {
            LogRetry(logger, tenant.Value, document.Icv, document.Attempts, result.Error);
        }
    }

    /// <summary>
    /// كل مدرسة لها منتظر تبدأ حين يخلو مكان، ولا تنتظر أن ينتهي غيرها: مدرسة أصدرت أولًا لا تؤخر التي أصدرت بعدها بثانية.
    /// والأولوية لمن مضى على دورها أطول.
    /// </summary>
    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        var running = new Dictionary<Guid, Task<int>>();
        var lastTurn = new Dictionary<Guid, long>();
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                foreach (var tenant in (await WaitingAsync(stoppingToken)).Where(t => !running.ContainsKey(t)).OrderBy(t => lastTurn.GetValueOrDefault(t)).Take(Parallelism - running.Count).ToList())
                {
                    running[tenant] = TryTenantAsync(tenant, stoppingToken);
                }

                await Task.WhenAny([.. running.Values, Task.Delay(options.Value.PollInterval, stoppingToken)]);
                foreach (var (tenant, turn) in running.Where(r => r.Value.IsCompleted).ToList())
                {
                    running.Remove(tenant);
                    lastTurn[tenant] = Stopwatch.GetTimestamp();
                    if (await turn is > 0 and var reported)
                    {
                        LogReported(logger, reported, tenant);
                    }
                }
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                break;
            }
#pragma warning disable CA1031 // الحلقة تستمر بعد أي عطل، وتسجله
            catch (Exception e)
#pragma warning restore CA1031
            {
                LogFailed(logger, e);
                await Task.Delay(options.Value.PollInterval, stoppingToken).ConfigureAwait(ConfigureAwaitOptions.SuppressThrowing);
            }
        }

        await ((Task)Task.WhenAll(running.Values)).ConfigureAwait(ConfigureAwaitOptions.SuppressThrowing);
    }

    [LoggerMessage(Level = LogLevel.Information, Message = "Reported {Count} e-invoice documents of tenant {Tenant}.")]
    private static partial void LogReported(ILogger logger, int count, Guid tenant);

    [LoggerMessage(Level = LogLevel.Error, Message = "E-invoice document {Icv} of tenant {Tenant} was rejected: {Error}")]
    private static partial void LogRejected(ILogger logger, Guid tenant, long icv, string? error);

    [LoggerMessage(Level = LogLevel.Warning, Message = "E-invoice document {Icv} of tenant {Tenant} was not reported (attempt {Attempt}): {Error}; retrying later.")]
    private static partial void LogRetry(ILogger logger, Guid tenant, long icv, int attempt, string? error);

    [LoggerMessage(Level = LogLevel.Error, Message = "Reporting e-invoices of tenant {Tenant} failed.")]
    private static partial void LogTenantFailed(ILogger logger, Guid tenant, Exception exception);

    [LoggerMessage(Level = LogLevel.Error, Message = "The e-invoice upload loop failed; retrying.")]
    private static partial void LogFailed(ILogger logger, Exception exception);
}
