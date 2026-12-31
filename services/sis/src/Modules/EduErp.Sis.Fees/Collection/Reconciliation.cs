using System.Diagnostics.Metrics;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Platform.Moyasar;
using EduErp.Sis.Fees.Collection.Gateway;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Logging;
using Npgsql;
using NpgsqlTypes;

namespace EduErp.Sis.Fees.Collection;

/// <summary>فرق وجدته المطابقة. Subject رقم المستند، أو معرّف ولي الأمر، أو معرّف الدفعة عند البوابة. والمتوقع في فروق البوابة ما عندها.</summary>
internal sealed record Difference(string Kind, string Subject, decimal? Expected, decimal? Actual, string? Detail, Guid? GuardianId = null, LocalizedText? Guardian = null);

/// <summary>GatewayPayments فارغة: لا بوابة متصلة، أو لم تُجب (وهذا يظهر فرقًا gateway_unanswered).</summary>
internal sealed record ReconciliationRun(
    Guid Id, DateOnly LocalDay, string Trigger, DateTimeOffset StartedAt, DateTimeOffset FinishedAt, int Guardians, int Documents, int? GatewayPayments,
    decimal Outstanding, decimal Credit, int DifferenceCount, IReadOnlyList<Difference> Differences);

/// <summary>يوم عند البوابة وعندنا. الدفعة تُحسب يوم إيصالها، فلا فرق من دفعة وصلت قبل منتصف الليل وسُجلت بعده.</summary>
internal sealed record GatewayDay(
    DateOnly Day, int TheirPayments, decimal TheirAmount, int OurPayments, decimal OurAmount, int SadadPayments, int TheirRefunds, decimal TheirRefunded, int OurRefunds, decimal OurRefunded, DateTimeOffset CheckedAt)
{
    public bool Matches => TheirPayments == OurPayments && TheirAmount == OurAmount && TheirRefunds == OurRefunds && TheirRefunded == OurRefunded;
}

/// <summary>Days: آخر أسبوعين، الأحدث أولًا، وفارغة بلا بوابة متصلة.</summary>
internal sealed record ReconciliationStatus(ReconciliationRun? Last, IReadOnlyList<GatewayDay> Days);

/// <summary>GuardianId لدفعة لا نعرف صاحبها. ولا يلزم لرد من دفعة نعرفها.</summary>
internal sealed record RecordFoundRequest(Guid? GuardianId, Guid? InvoiceId);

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
    private readonly Refunds _refunds;
    private readonly ILogger<Reconciliation> _logger;
    private readonly Meter _meter;
    private readonly Counter<long> _differences;
    private readonly Counter<long> _runs;

    public Reconciliation(TenantDataSource db, IPaymentGateway gateway, Checkouts checkouts, Refunds refunds, IMeterFactory meters, ILogger<Reconciliation> logger)
    {
        (_db, _gateway, _checkouts, _refunds, _logger) = (db, gateway, checkouts, refunds, logger);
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
            INSERT INTO fees.reconciliation_difference (tenant_id, reconciliation_id, kind, subject, expected, actual, detail, guardian_profile_id)
            SELECT $1, $2, * FROM unnest($3::text[], $4::text[], $5::numeric[], $6::numeric[], $7::text[], $8::uuid[])
            """))
        {
            cmd.Parameters.AddWithValue(tenant.Value);
            cmd.Parameters.AddWithValue(run.Id);
            cmd.Parameters.AddWithValue(run.Differences.Select(d => d.Kind).ToArray());
            cmd.Parameters.AddWithValue(run.Differences.Select(d => d.Subject).ToArray());
            cmd.Parameters.AddWithValue(run.Differences.Select(d => d.Expected).ToArray());
            cmd.Parameters.AddWithValue(run.Differences.Select(d => d.Actual).ToArray());
            cmd.Parameters.Add(new() { Value = run.Differences.Select(d => d.Detail).ToArray(), NpgsqlDbType = NpgsqlDbType.Array | NpgsqlDbType.Text });
            cmd.Parameters.AddWithValue(run.Differences.Select(d => d.GuardianId).ToArray());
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

        async Task<decimal?> Money(NpgsqlDataReader reader, int i) => await reader.IsDBNullAsync(i, ct) ? null : reader.GetDecimal(i);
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
                UNION ALL SELECT 'RF', number FROM fees.refund
            ), parsed AS MATERIALIZED (SELECT code, split_part(number, '-', 2)::int AS year, split_part(number, '-', 3)::bigint AS n FROM used),
            seen AS (SELECT code, year, count(DISTINCT n) AS n, max(n) AS last FROM parsed GROUP BY code, year)
            SELECT coalesce(s.code, d.code) || '-' || coalesce(s.year, d.year), (coalesce(d.next_number, 1) - 1 - left_out.n)::numeric, coalesce(s.n, 0)::numeric,
                   (SELECT string_agg(missing::text, ', ') FROM (
                        SELECT g AS missing FROM generate_series(1, greatest(coalesce(d.next_number, 1) - 1, coalesce(s.last, 0))) g
                        WHERE NOT EXISTS (SELECT 1 FROM parsed p WHERE p.code = coalesce(s.code, d.code) AND p.year = coalesce(s.year, d.year) AND p.n = g) AND NOT g <@ coalesce(d.skipped, '{}') LIMIT 20) m)
            FROM (SELECT * FROM platform.document_series WHERE code IN ('FEE', 'CN', 'RC', 'RF')) d FULL JOIN seen s ON s.code = d.code AND s.year = d.year
            CROSS JOIN LATERAL (SELECT coalesce(sum(upper(r) - lower(r)), 0) AS n FROM unnest(d.skipped) r) left_out -- تُركت بعد فقدان المنطقة (V0049)
            WHERE coalesce(d.next_number, 1) - 1 - left_out.n <> coalesce(s.n, 0) OR coalesce(s.last, 0) > coalesce(d.next_number, 1) - 1
            """),
        ("till_total", """
            SELECT c.id::text, c.opening_float + coalesce(p.total, 0) - coalesce(r.total, 0), c.expected_amount, 'till ' || c.till_number
            FROM fees.cash_session c LEFT JOIN (SELECT cash_session_id, sum(amount) AS total FROM fees.payment WHERE method = 'cash' AND status = 'succeeded' GROUP BY cash_session_id) p
                ON p.cash_session_id = c.id
            LEFT JOIN (SELECT cash_session_id, sum(amount) AS total FROM fees.refund WHERE cash_session_id IS NOT NULL GROUP BY cash_session_id) r ON r.cash_session_id = c.id
            WHERE c.closed_at IS NOT NULL AND c.expected_amount <> c.opening_float + coalesce(p.total, 0) - coalesce(r.total, 0)
            """),
        ("refund_ledger", """
            SELECT r.number, CASE WHEN r.status = 'failed' THEN 0 ELSE r.amount END, coalesce(l.total, 0), r.status
            FROM fees.refund r LEFT JOIN (SELECT refund_id, sum(amount) AS total FROM fees.credit_refund WHERE refund_id IS NOT NULL GROUP BY refund_id) l ON l.refund_id = r.id
            WHERE coalesce(l.total, 0) <> CASE WHEN r.status = 'failed' THEN 0 ELSE r.amount END
            """),
    ];

    private sealed record Receipt(string Number, decimal Amount, DateTimeOffset ReceivedAt, Guid Guardian, string? RefundNumber, decimal Refunded, bool RefundPending, DateTimeOffset? RefundedAt);

    /// <summary>
    /// كشف البوابة مقابل إيصالاتنا وما رددناه، في الاتجاهين. دفعة ناجحة هناك بلا إيصال هنا نحاول تسجيلها أولًا (إشعار ضاع)،
    /// وما بقي فرق. الكشف بما تغيّر، من آخر مطابقة وأبعد: فلا يفوت يوم انقطعت فيه البوابة، ولا رد من دفعة قديمة.
    /// </summary>
    private async Task<int?> GatewayAsync(TenantId tenant, DateTimeOffset now, List<Difference> found, CancellationToken ct)
    {
        string? key;
        var from = now.AddDays(-3);
        await using (var tx = await _db.BeginAsync(tenant, ct))
        {
            key = await _checkouts.KeyAsync(tx, ct);
            await using var cmd = tx.CreateCommand("SELECT max(started_at) FROM fees.reconciliation WHERE gateway_payments IS NOT NULL");
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            await reader.ReadAsync(ct);
            if (!await reader.IsDBNullAsync(0, ct) && reader.GetFieldValue<DateTimeOffset>(0).AddDays(-1) is var last && last < from)
            {
                from = last > now.AddDays(-90) ? last : now.AddDays(-90);
            }
        }

        if (key is null)
        {
            return null;
        }

        IReadOnlyList<GatewayPayment> theirs;
        Dictionary<string, Receipt> ours;
        try
        {
            theirs = [.. (await _gateway.ListPaymentsAsync(key, from, now.AddMinutes(5), ct)).Where(p => p.Paid || p.Refunded > 0)];
            ours = await ReceiptsAsync(tenant, from, theirs, ct);
            var missing = theirs.Where(p => p.Paid && !ours.ContainsKey(p.Ref)).ToList();
            foreach (var payment in missing)
            {
                if (await _checkouts.FindAsync(tenant, payment.Ref, payment.PageRef, ct) is { } checkout)
                {
                    await _checkouts.CompleteAsync(checkout, notified: false, now, ct);
                }
            }

            ours = missing.Count == 0 ? ours : await ReceiptsAsync(tenant, from, theirs, ct);
        }
        catch (GatewayException e)
        {
            found.Add(new Difference("gateway_unanswered", MoyasarGateway.Name, null, null, e.Code));
            return null;
        }

        foreach (var payment in theirs)
        {
            if (!ours.TryGetValue(payment.Ref, out var receipt))
            {
                if (payment.Amount > payment.Refunded)
                {
                    found.Add(new Difference("gateway_payment_unrecorded", payment.Ref, payment.Amount - payment.Refunded, 0, payment.Method));
                }

                continue;
            }

            if (receipt.Amount != payment.Amount)
            {
                found.Add(new Difference("gateway_amount", receipt.Number, payment.Amount, receipt.Amount, payment.Ref, receipt.Guardian));
            }

            if (receipt.RefundPending)
            {
                continue; // نسأل عنه كل دقائق، ولم يُحسم بعد
            }

            if (payment.Refunded != receipt.Refunded)
            {
                found.Add(payment.Refunded > receipt.Refunded
                    ? new Difference("gateway_refund_unrecorded", receipt.Number, payment.Refunded, receipt.Refunded, payment.Ref, receipt.Guardian)
                    : new Difference("refund_not_at_gateway", receipt.RefundNumber!, payment.Refunded, receipt.Refunded, payment.Ref, receipt.Guardian));
            }
        }

        var known = theirs.Select(p => p.Ref).ToHashSet();
        found.AddRange(ours.Where(o => o.Value.ReceivedAt > from.AddDays(1) && o.Value.ReceivedAt < now && !known.Contains(o.Key))
            .Select(o => new Difference("receipt_not_at_gateway", o.Value.Number, 0, o.Value.Amount, o.Key, o.Value.Guardian)));
        await SaveDaysAsync(tenant, from, now, theirs, ours, ct);
        return theirs.Count;
    }

    /// <summary>إيصالاتنا من البوابة في المدة، ومعها كل ما في كشفها ولو كان أقدم، وما رددناه منها عبرها.</summary>
    private async Task<Dictionary<string, Receipt>> ReceiptsAsync(TenantId tenant, DateTimeOffset from, IReadOnlyList<GatewayPayment> theirs, CancellationToken ct)
    {
        await using var tx = await _db.BeginAsync(tenant, ct);
        await using var cmd = tx.CreateCommand("""
            SELECT p.gateway_ref, p.receipt_number, p.amount, p.received_at, p.guardian_profile_id, r.number, CASE WHEN r.status = 'succeeded' THEN r.amount ELSE 0 END, coalesce(r.status = 'pending', false), r.finished_at
            FROM fees.payment p LEFT JOIN fees.refund r ON r.tenant_id = p.tenant_id AND r.payment_id = p.id AND r.way = 'gateway' AND r.status <> 'failed'
            WHERE p.gateway_ref IS NOT NULL AND p.status = 'succeeded' AND (p.received_at > $1 OR r.finished_at > $1 OR p.gateway_ref = ANY($2))
            """);
        cmd.Parameters.AddWithValue(from.ToUniversalTime());
        cmd.Parameters.AddWithValue(theirs.Select(p => p.Ref).ToArray());
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var receipts = new Dictionary<string, Receipt>();
        while (await reader.ReadAsync(ct))
        {
            receipts[reader.GetString(0)] = new Receipt(reader.GetString(1), reader.GetDecimal(2), reader.GetFieldValue<DateTimeOffset>(3), reader.GetGuid(4),
                await reader.IsDBNullAsync(5, ct) ? null : reader.GetString(5), await reader.IsDBNullAsync(6, ct) ? 0 : reader.GetDecimal(6), reader.GetBoolean(7),
                await reader.IsDBNullAsync(8, ct) ? null : reader.GetFieldValue<DateTimeOffset>(8));
        }

        return receipts;
    }

    /// <summary>مجاميع كل يوم كامل في المدة، واليوم الجاري.</summary>
    private async Task SaveDaysAsync(TenantId tenant, DateTimeOffset from, DateTimeOffset now, IReadOnlyList<GatewayPayment> theirs, Dictionary<string, Receipt> ours, CancellationToken ct)
    {
        await using var tx = await _db.BeginAsync(tenant, ct);
        var zone = await Reports.ReportEndpoints.ZoneAsync(tx, ct);
        DateOnly Day(DateTimeOffset at) => DateOnly.FromDateTime(TimeZoneInfo.ConvertTime(at, zone).DateTime);
        var paid = theirs.ToLookup(p => Day(ours.TryGetValue(p.Ref, out var receipt) ? receipt.ReceivedAt : p.CreatedAt));
        var refunded = theirs.Where(p => p.Refunded > 0).ToLookup(p => Day(ours.GetValueOrDefault(p.Ref)?.RefundedAt ?? p.ChangedAt));
        var received = ours.Values.ToLookup(o => Day(o.ReceivedAt));
        var returned = ours.Values.Where(o => o is { RefundedAt: not null, Refunded: > 0 }).ToLookup(o => Day(o.RefundedAt!.Value));
        for (var day = Day(from).AddDays(1); day <= Day(now); day = day.AddDays(1))
        {
            await using var cmd = tx.CreateCommand("""
                INSERT INTO fees.gateway_day (tenant_id, local_day, their_payments, their_amount, our_payments, our_amount, sadad_payments, their_refunds, their_refunded, our_refunds, our_refunded, checked_at)
                VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12)
                ON CONFLICT (tenant_id, local_day) DO UPDATE SET their_payments = excluded.their_payments, their_amount = excluded.their_amount, our_payments = excluded.our_payments,
                    our_amount = excluded.our_amount, sadad_payments = excluded.sadad_payments, their_refunds = excluded.their_refunds, their_refunded = excluded.their_refunded,
                    our_refunds = excluded.our_refunds, our_refunded = excluded.our_refunded, checked_at = excluded.checked_at
                """);
            cmd.Parameters.AddWithValue(tenant.Value);
            cmd.Parameters.AddWithValue(day);
            cmd.Parameters.AddWithValue(paid[day].Count());
            cmd.Parameters.AddWithValue(paid[day].Sum(p => p.Amount));
            cmd.Parameters.AddWithValue(received[day].Count());
            cmd.Parameters.AddWithValue(received[day].Sum(o => o.Amount));
            cmd.Parameters.AddWithValue(paid[day].Count(p => p.Method == "sadad"));
            cmd.Parameters.AddWithValue(refunded[day].Count());
            cmd.Parameters.AddWithValue(refunded[day].Sum(p => p.Refunded));
            cmd.Parameters.AddWithValue(returned[day].Count());
            cmd.Parameters.AddWithValue(returned[day].Sum(o => o.Refunded));
            cmd.Parameters.AddWithValue(now.ToUniversalTime());
            await cmd.ExecuteNonQueryAsync(ct);
        }

        await tx.CommitAsync(ct);
    }

    /// <summary>
    /// «سجّلها»: ما وجدته المطابقة عند البوابة وليس عندنا. دفعة تُسجَّل لولي الأمر الذي اختاره الموظف، ورد جرى من لوحة
    /// البوابة يُسجَّل بسنده. المبلغ والعملة والطريقة من البوابة نفسها، لا من الطلب.
    /// </summary>
    public async Task RecordFoundAsync(TenantId tenant, string reference, RecordFoundRequest request, CurrentUser user, CancellationToken ct)
    {
        string? key;
        Guid? recorded;
        await using (var tx = await _db.BeginAsync(tenant, ct))
        {
            key = await _checkouts.KeyAsync(tx, ct) ?? throw new GatewayException("gateway_not_connected", "The school's gateway account is not connected.");
            await using var cmd = tx.CreateCommand("SELECT id FROM fees.payment WHERE gateway_ref = $1");
            cmd.Parameters.AddWithValue(reference);
            recorded = await cmd.ExecuteScalarAsync(ct) as Guid?;
        }

        var payment = await _gateway.ReadPaymentAsync(key, reference, ct) ?? throw new GatewayException("not_found", "The gateway does not know the payment.");
        if (recorded is { } id)
        {
            await _refunds.RecordFoundAsync(tenant, id, payment, user, ct);
            return;
        }

        if (!payment.Paid && payment.Refunded == 0)
        {
            throw new GatewayException("gateway_payment_not_paid", "The gateway says this payment is not paid.");
        }

        await using var write = await _db.BeginAsync(tenant, ct);
        await using (var cmd = write.CreateCommand("""
            SELECT EXISTS (SELECT 1 FROM fees.invoice WHERE guardian_profile_id = $1 AND status = 'issued' AND ($2::uuid IS NULL OR id = $2) AND currency = $3)
            """))
        {
            cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)request.GuardianId ?? DBNull.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)request.InvoiceId ?? DBNull.Value);
            cmd.Parameters.AddWithValue(payment.Currency);
            if (!(bool)(await cmd.ExecuteScalarAsync(ct))!)
            {
                throw new GatewayException("not_found", "Unknown guardian or invoice.");
            }
        }

        await Payments.RecordAsync(write, new NewPayment(request.GuardianId!.Value, payment.Amount, payment.Method, request.InvoiceId, PaymentSource.Online(MoyasarGateway.Name, payment.Ref, null)), user, ct);
        await write.CommitAsync(ct);
    }

    // ---------------------------------------------------------------- الواجهة

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/fees/reconciliation", async (TenantDataSource db, HttpContext http, CancellationToken ct) =>
            {
                await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
                return Results.Ok(await StatusAsync(tx, ct));
            }).Returns<ReconciliationStatus>("getReconciliation", "Collection").RequireFeature("sis.fees").RequirePermission("sis.fees.read").RequireWholeSchool();

        endpoints.MapPost("/fees/reconciliation", async (Reconciliation reconciliation, TenantDataSource db, HttpContext http, CancellationToken ct) =>
            {
                var user = CurrentUser.From(http.User);
                var run = await reconciliation.RunAsync(user.RequireTenant(), "manual", DateTimeOffset.UtcNow, ct);
                await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
                await AuditTrail.RecordAsync(tx, user, "billing", "fees.reconciliation.run", "reconciliation", run.Id.ToString(), cancellationToken: ct);
                var status = await StatusAsync(tx, ct);
                await tx.CommitAsync(ct);
                return Results.Ok(status);
            }).Returns<ReconciliationStatus>("runReconciliation", "Collection").RequireFeature("sis.fees").RequirePermission("sis.fees.manage");

        endpoints.MapPost("/fees/reconciliation/gateway-payments/{reference}/record", async (string reference, RecordFoundRequest request, Reconciliation reconciliation, TenantDataSource db, HttpContext http, CancellationToken ct) =>
            {
                var user = CurrentUser.From(http.User);
                try
                {
                    await reconciliation.RecordFoundAsync(user.RequireTenant(), reference, request, user, ct);
                }
                catch (GatewayException e)
                {
                    return e.Code == "not_found" ? ApiProblems.NotFound() : ApiProblems.Conflict(e.Code, e.Message);
                }
                catch (RefundRefusedException e)
                {
                    return ApiProblems.Conflict(e.Code, e.Message);
                }
                catch (PostgresException e) when (e.SqlState == PostgresErrorCodes.UniqueViolation)
                {
                    return ApiProblems.Conflict("already_recorded", "It is recorded now.");
                }

                // المطابقة ثانية: الفرق يختفي لأنه زال، لا لأننا أخفيناه
                await reconciliation.RunAsync(user.RequireTenant(), "manual", DateTimeOffset.UtcNow, ct);
                await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
                return Results.Ok(await StatusAsync(tx, ct));
            }).Returns<ReconciliationStatus>("recordGatewayPayment", "Collection").RequireFeature("sis.fees").RequirePermission("sis.fees.manage");
    }

    private static async Task<ReconciliationStatus> StatusAsync(TenantTransaction tx, CancellationToken ct)
    {
        var last = await LastAsync(tx, ct);
        var days = new List<GatewayDay>();
        await using var cmd = tx.CreateCommand("""
            SELECT local_day, their_payments, their_amount, our_payments, our_amount, sadad_payments, their_refunds, their_refunded, our_refunds, our_refunded, checked_at
            FROM fees.gateway_day ORDER BY local_day DESC LIMIT 14
            """);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        while (await reader.ReadAsync(ct))
        {
            days.Add(new GatewayDay(reader.GetFieldValue<DateOnly>(0), reader.GetInt32(1), reader.GetDecimal(2), reader.GetInt32(3), reader.GetDecimal(4), reader.GetInt32(5), reader.GetInt32(6), reader.GetDecimal(7),
                reader.GetInt32(8), reader.GetDecimal(9), reader.GetFieldValue<DateTimeOffset>(10)));
        }

        return new ReconciliationStatus(last, days);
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
        await using var read = tx.CreateCommand("""
            SELECT d.kind, d.subject, d.expected, d.actual, d.detail, d.guardian_profile_id, pe.display_name::text FROM fees.reconciliation_difference d
            LEFT JOIN ref.profile p ON p.profile_id = d.guardian_profile_id LEFT JOIN LATERAL (SELECT (SELECT n.display_name FROM ref.person n WHERE n.person_id = p.person_id) AS display_name) pe ON true
            WHERE d.reconciliation_id = $1 ORDER BY d.kind, d.subject LIMIT 50
            """);
        read.Parameters.AddWithValue(run.Id);
        await using var rows = await read.ExecuteReaderAsync(ct);
        while (await rows.ReadAsync(ct))
        {
            differences.Add(new Difference(rows.GetString(0), rows.GetString(1), await rows.IsDBNullAsync(2, ct) ? null : rows.GetDecimal(2),
                await rows.IsDBNullAsync(3, ct) ? null : rows.GetDecimal(3), await rows.IsDBNullAsync(4, ct) ? null : rows.GetString(4),
                await rows.IsDBNullAsync(5, ct) ? null : rows.GetGuid(5), await rows.IsDBNullAsync(6, ct) ? null : LocalizedText.FromJson(rows.GetString(6))));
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
