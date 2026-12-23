using System.Diagnostics.Metrics;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Fees.Collection.Gateway;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Logging;
using NpgsqlTypes;

namespace EduErp.Sis.Fees.Collection;

/// <summary>فرق وجدته المطابقة. Subject رقم المستند، أو معرّف ولي الأمر، أو معرّف الدفعة عند البوابة.</summary>
internal sealed record Difference(string Kind, string Subject, decimal? Expected, decimal? Actual, string? Detail);

/// <summary>GatewayPayments فارغة: لا بوابة متصلة، أو لم تُجب (وهذا يظهر فرقًا gateway_unanswered).</summary>
internal sealed record ReconciliationRun(
    Guid Id, DateOnly LocalDay, string Trigger, DateTimeOffset StartedAt, DateTimeOffset FinishedAt, int Guardians, int Documents, int? GatewayPayments,
    decimal Outstanding, decimal Credit, int DifferenceCount, IReadOnlyList<Difference> Differences);

internal sealed record ReconciliationStatus(ReconciliationRun? Last);

/// <summary>
/// المطابقة اليومية: تعيد حساب كل رصيد من مصدره (الفواتير والإشعارات والدفعات والتوزيع) وتقارنه بالمحفوظ، وتراجع المجاميع
/// والترقيم والخزائن، وتقارن دفعات البوابة بإيصالاتنا في الاتجاهين. لا تصحح شيئًا: أي فرق خلل يُحقَّق فيه، وتنبيه فوري.
/// كل فحص استعلام واحد، فهو يرى لحظة واحدة وإن سُجّلت دفعات أثناءه.
/// </summary>
internal sealed partial class Reconciliation : IDisposable
{
    public const string MeterName = "EduErp.Fees";
    private const int MaxStored = 500;

    private readonly TenantDataSource _db;
    private readonly IPaymentGateway _gateway;
    private readonly Checkouts _checkouts;
    private readonly ILogger<Reconciliation> _logger;
    private readonly Meter _meter;
    private readonly Counter<long> _differences;
    private readonly Counter<long> _runs;

    public Reconciliation(TenantDataSource db, IPaymentGateway gateway, Checkouts checkouts, IMeterFactory meters, ILogger<Reconciliation> logger)
    {
        (_db, _gateway, _checkouts, _logger) = (db, gateway, checkouts, logger);
        _meter = meters.Create(MeterName);
        _differences = _meter.CreateCounter<long>("edu.fees.reconciliation.differences", "{difference}", "فروق وجدتها المطابقة اليومية");
        _runs = _meter.CreateCounter<long>("edu.fees.reconciliation.runs", "{run}", "مطابقات اكتملت");
        _differences.Add(0); // يبدأ بصفر فيرى التنبيه أول فرق
        _runs.Add(0);
    }

    public void Dispose() => _meter.Dispose();

    public Task<int> RunDueAsync(DateTimeOffset now, CancellationToken ct) => RunDueAsync(now, null, ct);

    /// <summary>من الثانية بعد منتصف الليل بتوقيت المدرسة، مرة في اليوم. يعيد عدد المدارس التي طوبقت.</summary>
    public async Task<int> RunDueAsync(DateTimeOffset now, Guid? only, CancellationToken ct)
    {
        var due = new List<(Guid Tenant, DateOnly Day)>();
        await using (var tx = await _db.BeginWithoutTenantAsync(ct))
        await using (var cmd = tx.CreateCommand("SELECT tenant_id, local_day FROM fees.due_to_reconcile($1)"))
        {
            cmd.Parameters.AddWithValue(now.ToUniversalTime());
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                due.Add((reader.GetGuid(0), reader.GetFieldValue<DateOnly>(1)));
            }
        }

        var done = 0;
        foreach (var (tenant, day) in due.Where(d => only is null || d.Tenant == only))
        {
            try
            {
                // يُحجز اليوم أولًا: نسختان من الخدمة لا تطابقان المدرسة نفسها مرتين
                await using (var tx = await _db.BeginAsync(new TenantId(tenant), ct))
                await using (var cmd = tx.CreateCommand("UPDATE fees.settings SET reconciled_on = $1 WHERE reconciled_on IS DISTINCT FROM $1"))
                {
                    cmd.Parameters.AddWithValue(day);
                    if (await cmd.ExecuteNonQueryAsync(ct) == 0)
                    {
                        continue;
                    }

                    await tx.CommitAsync(ct);
                }

                await RunAsync(new TenantId(tenant), "schedule", now, ct);
                done++;
            }
#pragma warning disable CA1031 // مدرسة واحدة لا توقف غيرها
            catch (Exception e) when (e is not OperationCanceledException || !ct.IsCancellationRequested)
#pragma warning restore CA1031
            {
                LogFailed(_logger, tenant, e);
                await using var tx = await _db.BeginAsync(new TenantId(tenant), CancellationToken.None);
                await using var cmd = tx.CreateCommand("UPDATE fees.settings SET reconciled_on = NULL"); // تُعاد في الدورة التالية
                await cmd.ExecuteNonQueryAsync(CancellationToken.None);
                await tx.CommitAsync(CancellationToken.None);
            }
        }

        return done;
    }

    public async Task<ReconciliationRun> RunAsync(TenantId tenant, string trigger, DateTimeOffset now, CancellationToken ct)
    {
        var started = DateTimeOffset.UtcNow;
        var found = new List<Difference>();
        var gatewayPayments = await GatewayAsync(tenant, now, found, ct); // قبل قاعدتنا: دفعة وصلت الآن تكون عندنا حين نبحث عنها
        await using var tx = await _db.BeginAsync(tenant, ct);
        await SchoolWide.HintAsync(tx, ct);
        foreach (var (kind, sql) in Checks)
        {
            await using var cmd = tx.CreateCommand(sql);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                found.Add(new Difference(kind, reader.GetString(0), await Money(reader, 1), await Money(reader, 2), await reader.IsDBNullAsync(3, ct) ? null : reader.GetString(3)));
            }
        }

        ReconciliationRun run;
        await using (var cmd = tx.CreateCommand("""
            WITH totals AS (SELECT count(*)::int AS guardians, coalesce(sum(outstanding), 0) AS outstanding, coalesce(sum(credit), 0) AS credit FROM fees.guardian_balance),
                 documents AS (SELECT ((SELECT count(*) FROM fees.invoice WHERE status = 'issued') + (SELECT count(*) FROM fees.credit_note)
                                     + (SELECT count(*) FROM fees.payment WHERE status = 'succeeded'))::int AS n)
            INSERT INTO fees.reconciliation (id, tenant_id, local_day, trigger, started_at, finished_at, guardians, documents, gateway_payments, outstanding, credit, differences)
            SELECT $1, $2, ($3::timestamptz AT TIME ZONE (SELECT timezone FROM ref.organization))::date, $4, $5, clock_timestamp(), t.guardians, d.n, $6, t.outstanding, t.credit, $7
            FROM totals t, documents d RETURNING local_day, finished_at, guardians, documents, outstanding, credit
            """))
        {
            var id = Guid.CreateVersion7();
            cmd.Parameters.AddWithValue(id);
            cmd.Parameters.AddWithValue(tenant.Value);
            cmd.Parameters.AddWithValue(now.ToUniversalTime());
            cmd.Parameters.AddWithValue(trigger);
            cmd.Parameters.AddWithValue(started);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Integer, (object?)gatewayPayments ?? DBNull.Value);
            cmd.Parameters.AddWithValue(found.Count);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            await reader.ReadAsync(ct);
            run = new ReconciliationRun(id, reader.GetFieldValue<DateOnly>(0), trigger, started, reader.GetFieldValue<DateTimeOffset>(1), reader.GetInt32(2), reader.GetInt32(3),
                gatewayPayments, reader.GetDecimal(4), reader.GetDecimal(5), found.Count, [.. found.Take(MaxStored)]);
        }

        await using (var cmd = tx.CreateCommand("""
            INSERT INTO fees.reconciliation_difference (tenant_id, reconciliation_id, kind, subject, expected, actual, detail)
            SELECT $1, $2, * FROM unnest($3::text[], $4::text[], $5::numeric[], $6::numeric[], $7::text[])
            """))
        {
            cmd.Parameters.AddWithValue(tenant.Value);
            cmd.Parameters.AddWithValue(run.Id);
            cmd.Parameters.AddWithValue(run.Differences.Select(d => d.Kind).ToArray());
            cmd.Parameters.AddWithValue(run.Differences.Select(d => d.Subject).ToArray());
            cmd.Parameters.AddWithValue(run.Differences.Select(d => d.Expected).ToArray());
            cmd.Parameters.AddWithValue(run.Differences.Select(d => d.Actual).ToArray());
            cmd.Parameters.Add(new() { Value = run.Differences.Select(d => d.Detail).ToArray(), NpgsqlDbType = NpgsqlDbType.Array | NpgsqlDbType.Text });
            await cmd.ExecuteNonQueryAsync(ct);
        }

        await tx.CommitAsync(ct);
        _runs.Add(1);
        if (found.Count > 0)
        {
            _differences.Add(found.Count);
            var kinds = string.Join(", ", found.Select(d => d.Kind).Distinct());
            LogDifferences(_logger, tenant.Value, found.Count, kinds, run.Id);
        }
        else
        {
            LogClean(_logger, tenant.Value, run.Guardians, run.Documents);
        }

        return run;

        async Task<decimal?> Money(Npgsql.NpgsqlDataReader reader, int i) => await reader.IsDBNullAsync(i, ct) ? null : reader.GetDecimal(i);
    }

    /// <summary>كل فحص يعيد: الموضوع، المتوقع من المصدر، المحفوظ، تفصيل. لا صفوف = لا فرق.</summary>
    private static readonly (string Kind, string Sql)[] Checks =
    [
        ("guardian_balance", """
            SELECT coalesce(b.guardian_profile_id, s.guardian_profile_id)::text,
                   coalesce(s.billed - s.credited - s.allocated, 0), coalesce(b.outstanding, 0),
                   format('billed %s/%s, credited %s/%s, received %s/%s, refunded %s/%s, allocated %s/%s', s.billed, b.billed, s.credited, b.credited, s.received, b.received,
                          s.refunded, b.refunded, s.allocated, b.allocated)
            FROM fees.guardian_balance b FULL JOIN fees.v_guardian_source s USING (tenant_id, guardian_profile_id)
            WHERE (coalesce(s.billed, 0), coalesce(s.credited, 0), coalesce(s.received, 0), coalesce(s.refunded, 0), coalesce(s.allocated, 0))
               IS DISTINCT FROM (coalesce(b.billed, 0), coalesce(b.credited, 0), coalesce(b.received, 0), coalesce(b.refunded, 0), coalesce(b.allocated, 0))
            """),
        ("invoice_lines", """
            SELECT i.number, coalesce(l.total, 0), i.total, NULL::text
            FROM fees.invoice i LEFT JOIN (SELECT invoice_id, sum(amount - discount + tax_amount) AS total FROM fees.invoice_line GROUP BY invoice_id) l ON l.invoice_id = i.id
            WHERE i.status = 'issued' AND i.total <> coalesce(l.total, 0)
            """),
        ("credit_note_lines", """
            SELECT c.number, coalesce(l.total, 0), c.total, NULL::text
            FROM fees.credit_note c LEFT JOIN (SELECT credit_note_id, sum(amount + tax_amount) AS total FROM fees.credit_note_line GROUP BY credit_note_id) l ON l.credit_note_id = c.id
            WHERE c.total <> coalesce(l.total, 0)
            """),
        ("invoice_overpaid", """
            SELECT i.number, i.total - coalesce(c.total, 0), a.total, NULL::text
            FROM fees.invoice i JOIN (SELECT invoice_id, sum(amount) AS total FROM fees.allocation GROUP BY invoice_id) a ON a.invoice_id = i.id
            LEFT JOIN (SELECT invoice_id, sum(total) AS total FROM fees.credit_note GROUP BY invoice_id) c ON c.invoice_id = i.id
            WHERE a.total > i.total - coalesce(c.total, 0) OR a.total < 0
            """),
        ("payment_overspent", """
            SELECT p.receipt_number, p.amount, coalesce(a.total, 0) + coalesce(r.total, 0), NULL::text
            FROM fees.payment p LEFT JOIN (SELECT payment_id, sum(amount) AS total FROM fees.allocation GROUP BY payment_id) a ON a.payment_id = p.id
            LEFT JOIN (SELECT payment_id, sum(amount) AS total FROM fees.credit_refund GROUP BY payment_id) r ON r.payment_id = p.id
            WHERE p.status = 'succeeded' AND coalesce(a.total, 0) + coalesce(r.total, 0) > p.amount
            """),
        ("credit_not_applied", """
            SELECT guardian_profile_id::text, 0::numeric, least(credit, outstanding), NULL::text FROM fees.guardian_balance WHERE credit > 0 AND outstanding > 0
            """),
        ("number_gap", """
            WITH used AS (
                SELECT 'FEE' AS code, number FROM fees.invoice WHERE number IS NOT NULL
                UNION ALL SELECT 'CN', number FROM fees.credit_note UNION ALL SELECT 'RC', receipt_number FROM fees.payment WHERE receipt_number IS NOT NULL
            ), parsed AS MATERIALIZED (SELECT code, split_part(number, '-', 2)::int AS year, split_part(number, '-', 3)::bigint AS n FROM used),
            seen AS (SELECT code, year, count(DISTINCT n) AS n, max(n) AS last FROM parsed GROUP BY code, year)
            SELECT coalesce(s.code, d.code) || '-' || coalesce(s.year, d.year), (coalesce(d.next_number, 1) - 1)::numeric, coalesce(s.n, 0)::numeric,
                   (SELECT string_agg(missing::text, ', ') FROM (
                        SELECT g AS missing FROM generate_series(1, greatest(coalesce(d.next_number, 1) - 1, coalesce(s.last, 0))) g
                        WHERE NOT EXISTS (SELECT 1 FROM parsed p WHERE p.code = coalesce(s.code, d.code) AND p.year = coalesce(s.year, d.year) AND p.n = g) LIMIT 20) m)
            FROM platform.document_series d FULL JOIN seen s ON s.code = d.code AND s.year = d.year
            WHERE coalesce(d.next_number, 1) - 1 <> coalesce(s.n, 0) OR coalesce(s.n, 0) <> coalesce(s.last, 0)
            """),
        ("till_total", """
            SELECT c.id::text, c.opening_float + coalesce(p.total, 0), c.expected_amount, 'till ' || c.till_number
            FROM fees.cash_session c LEFT JOIN (SELECT cash_session_id, sum(amount) AS total FROM fees.payment WHERE method = 'cash' AND status = 'succeeded' GROUP BY cash_session_id) p
                ON p.cash_session_id = c.id
            WHERE c.closed_at IS NOT NULL AND c.expected_amount <> c.opening_float + coalesce(p.total, 0)
            """),
    ];

    /// <summary>
    /// كشف البوابة ليومين مقابل إيصالاتنا. دفعة ناجحة هناك بلا إيصال هنا نحاول تسجيلها أولًا (إشعار ضاع)، وما بقي فرق.
    /// </summary>
    private async Task<int?> GatewayAsync(TenantId tenant, DateTimeOffset now, List<Difference> found, CancellationToken ct)
    {
        string? key;
        await using (var tx = await _db.BeginAsync(tenant, ct))
        {
            key = await _checkouts.KeyAsync(tx, ct);
        }

        if (key is null)
        {
            return null;
        }

        IReadOnlyList<GatewayPayment> theirs;
        try
        {
            theirs = [.. (await _gateway.ListPaymentsAsync(key, now.AddDays(-3), now.AddMinutes(5), ct)).Where(p => p.Paid || p.Refunded > 0 || p.Status == "refunded")];
            var receipts = await ReceiptsAsync(tenant, now, ct);
            foreach (var missing in theirs.Where(p => p.Paid && p.PageRef is not null && !receipts.ContainsKey(p.Ref)))
            {
                if (await CheckoutOfAsync(tenant, missing.PageRef!, ct) is { } checkout)
                {
                    await _checkouts.CompleteAsync(checkout, notified: false, now, ct);
                }
            }
        }
        catch (GatewayException e)
        {
            found.Add(new Difference("gateway_unanswered", MoyasarGateway.Name, null, null, e.Code));
            return null;
        }

        var ours = await ReceiptsAsync(tenant, now, ct);
        foreach (var payment in theirs)
        {
            var net = payment.Amount - payment.Refunded;
            if (!ours.TryGetValue(payment.Ref, out var receipt))
            {
                if (net > 0)
                {
                    found.Add(new Difference("gateway_payment_unrecorded", payment.Ref, net, 0, payment.PageRef));
                }
            }
            else if (receipt.Amount != net)
            {
                found.Add(new Difference("gateway_amount", receipt.Number, net, receipt.Amount, payment.Ref));
            }
        }

        var known = theirs.Select(p => p.Ref).ToHashSet();
        found.AddRange(ours.Where(o => o.Value.ReceivedAt > now.AddDays(-2) && o.Value.ReceivedAt < now && !known.Contains(o.Key))
            .Select(o => new Difference("receipt_not_at_gateway", o.Value.Number, 0, o.Value.Amount, o.Key)));
        return theirs.Count;
    }

    private async Task<Dictionary<string, (string Number, decimal Amount, DateTimeOffset ReceivedAt)>> ReceiptsAsync(TenantId tenant, DateTimeOffset now, CancellationToken ct)
    {
        await using var tx = await _db.BeginAsync(tenant, ct);
        await using var cmd = tx.CreateCommand("SELECT gateway_ref, receipt_number, amount, received_at FROM fees.payment WHERE gateway_ref IS NOT NULL AND status = 'succeeded' AND received_at > $1");
        cmd.Parameters.AddWithValue(now.AddDays(-4).ToUniversalTime());
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var receipts = new Dictionary<string, (string, decimal, DateTimeOffset)>();
        while (await reader.ReadAsync(ct))
        {
            receipts[reader.GetString(0)] = (reader.GetString(1), reader.GetDecimal(2), reader.GetFieldValue<DateTimeOffset>(3));
        }

        return receipts;
    }

    private async Task<Guid?> CheckoutOfAsync(TenantId tenant, string pageRef, CancellationToken ct)
    {
        await using var tx = await _db.BeginAsync(tenant, ct);
        await using var cmd = tx.CreateCommand("SELECT id FROM fees.checkout WHERE gateway_ref = $1");
        cmd.Parameters.AddWithValue(pageRef);
        return await cmd.ExecuteScalarAsync(ct) as Guid?;
    }

    // ---------------------------------------------------------------- الواجهة

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/fees/reconciliation", async (TenantDataSource db, HttpContext http, CancellationToken ct) =>
            {
                await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
                return Results.Ok(new ReconciliationStatus(await LastAsync(tx, ct)));
            }).Returns<ReconciliationStatus>("getReconciliation", "Collection").RequireFeature("sis.fees").RequirePermission("sis.fees.read");

        endpoints.MapPost("/fees/reconciliation", async (Reconciliation reconciliation, TenantDataSource db, HttpContext http, CancellationToken ct) =>
            {
                var user = CurrentUser.From(http.User);
                var run = await reconciliation.RunAsync(user.RequireTenant(), "manual", DateTimeOffset.UtcNow, ct);
                await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
                await AuditTrail.RecordAsync(tx, user, "billing", "fees.reconciliation.run", "reconciliation", run.Id.ToString(), cancellationToken: ct);
                await tx.CommitAsync(ct);
                return Results.Ok(run);
            }).Returns<ReconciliationRun>("runReconciliation", "Collection").RequireFeature("sis.fees").RequirePermission("sis.fees.manage");
    }

    private static async Task<ReconciliationRun?> LastAsync(TenantTransaction tx, CancellationToken ct)
    {
        ReconciliationRun run;
        await using (var cmd = tx.CreateCommand("""
            SELECT id, local_day, trigger, started_at, finished_at, guardians, documents, gateway_payments, outstanding, credit, differences
            FROM fees.reconciliation ORDER BY started_at DESC LIMIT 1
            """))
        {
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            if (!await reader.ReadAsync(ct))
            {
                return null;
            }

            run = new ReconciliationRun(reader.GetGuid(0), reader.GetFieldValue<DateOnly>(1), reader.GetString(2), reader.GetFieldValue<DateTimeOffset>(3), reader.GetFieldValue<DateTimeOffset>(4),
                reader.GetInt32(5), reader.GetInt32(6), await reader.IsDBNullAsync(7, ct) ? null : reader.GetInt32(7), reader.GetDecimal(8), reader.GetDecimal(9), reader.GetInt32(10), []);
        }

        var differences = new List<Difference>();
        await using var read = tx.CreateCommand("SELECT kind, subject, expected, actual, detail FROM fees.reconciliation_difference WHERE reconciliation_id = $1 ORDER BY kind, subject LIMIT 50");
        read.Parameters.AddWithValue(run.Id);
        await using var rows = await read.ExecuteReaderAsync(ct);
        while (await rows.ReadAsync(ct))
        {
            differences.Add(new Difference(rows.GetString(0), rows.GetString(1), await rows.IsDBNullAsync(2, ct) ? null : rows.GetDecimal(2),
                await rows.IsDBNullAsync(3, ct) ? null : rows.GetDecimal(3), await rows.IsDBNullAsync(4, ct) ? null : rows.GetString(4)));
        }

        return run with { Differences = differences };
    }

    [LoggerMessage(Level = LogLevel.Critical, Message = "Reconciliation of tenant {Tenant} found {Count} differences ({Kinds}); run {Run}.")]
    private static partial void LogDifferences(ILogger logger, Guid tenant, int count, string kinds, Guid run);

    [LoggerMessage(Level = LogLevel.Information, Message = "Reconciliation of tenant {Tenant} is clean: {Guardians} guardians, {Documents} documents.")]
    private static partial void LogClean(ILogger logger, Guid tenant, int guardians, int documents);

    [LoggerMessage(Level = LogLevel.Error, Message = "Reconciliation of tenant {Tenant} failed.")]
    private static partial void LogFailed(ILogger logger, Guid tenant, Exception exception);
}
