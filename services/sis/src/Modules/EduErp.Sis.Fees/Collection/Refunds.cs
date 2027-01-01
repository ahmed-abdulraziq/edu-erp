using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;
using EduErp.Platform.Moyasar;
using EduErp.Sis.Contracts;
using EduErp.Sis.Fees.Billing;
using EduErp.Sis.Fees.Collection.Gateway;
using EduErp.Sis.Fees.Documents;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Logging;
using Npgsql;
using NpgsqlTypes;

namespace EduErp.Sis.Fees.Collection;

/// <summary>سند صرف. pending: طُلب من البوابة ولم نعرف نتيجته بعد، والمبلغ محجوز. Till لمن صُرف نقدًا.</summary>
internal sealed record RefundItem(
    Guid Id, string Number, DateTimeOffset RequestedAt, DateTimeOffset? FinishedAt, Guid GuardianId, LocalizedText Guardian, Guid PaymentId, string ReceiptNumber, string PaymentMethod,
    decimal Amount, string Currency, string Way, string Status, string Reason, string? Reference, int? Till, LocalizedText? RequestedBy, string? Error);

/// <summary>Total وTotalAmount لكل ما طابق، والمرفوض لا يدخل في المبلغ.</summary>
internal sealed record RefundPage(IReadOnlyList<RefundItem> Items, int Total, decimal TotalAmount);

/// <summary>دفعة بقي منها رصيد. Ways ما يصلح لردها، والأنسب أولًا.</summary>
internal sealed record RefundablePayment(Guid PaymentId, string ReceiptNumber, DateTimeOffset ReceivedAt, string Method, int? Till, decimal Amount, decimal Available, IReadOnlyList<string> Ways);

/// <summary>TillCash: النقد في خزينة الموظف الآن، وفارغ إن لم تكن له خزينة مفتوحة.</summary>
internal sealed record Refundable(Guid GuardianId, LocalizedText Guardian, string Currency, decimal Credit, decimal? TillCash, IReadOnlyList<RefundablePayment> Payments);

internal sealed record NewRefundRequest(Guid? RequestId, decimal? Amount, string? Way, string? Reason, string? Reference);

internal sealed class RefundRefusedException(string code, string message, string? field = null) : Exception(message)
{
    public string Code { get; } = code;

    public string? Field { get; } = field;
}

/// <summary>
/// الاسترداد: يُحجز المبلغ من رصيد الدفعة مع سنده قبل أن يخرج من المدرسة. النقد والتحويل يتمان في لحظتهما. والرد إلى
/// البطاقة قد ينقطع جوابه، فلا يُعاد طلبه إلا بعد سؤال البوابة عن الدفعة، وما رفضته يعود رصيدًا بقيد عكسي.
/// </summary>
internal sealed partial class Refunds(TenantDataSource db, IPaymentGateway gateway, Checkouts checkouts, ILogger<Refunds> logger)
{
    public const string ToCard = "gateway";
    public const string Cash = "cash";
    public const string Transfer = "bank_transfer";

    /// <summary>من يسأل البوابة عن رد يحجزه هذه المدة، وهي أطول من مهلة كل نداءاتها: نسختان لا تطلبان الرد نفسه معًا.</summary>
    private static readonly TimeSpan Lease = TimeSpan.FromMinutes(2);
    private static readonly TimeSpan Later = TimeSpan.FromMinutes(5);
    private const int MaxSends = 2;

    /// <summary>ما يصلح لرد هذه الدفعة. سداد لا يُرد عبر ميسر، والبطاقة لا تُرد عبرها إلا مرة، ونقد المدرسة لمن دفع فيها.</summary>
    private static IReadOnlyList<string> Ways(string method, bool online, bool returnedToCard) =>
        !online ? [Cash, Transfer] : method == "sadad" || returnedToCard ? [Transfer] : [ToCard, Transfer];

    public async Task<Guid> RequestAsync(TenantId tenant, Guid paymentId, NewRefundRequest request, CurrentUser user, CancellationToken ct)
    {
        Guid id;
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            id = await WriteAsync(tx, paymentId, request, user, ct);
            await tx.CommitAsync(ct);
        }

        if (request.Way == ToCard)
        {
            await SettleAsync(tenant, id, DateTimeOffset.UtcNow, ct);
        }

        return id;
    }

    private static async Task<Guid> WriteAsync(TenantTransaction tx, Guid paymentId, NewRefundRequest request, CurrentUser user, CancellationToken ct, bool found = false)
    {
        Guid guardian;
        await using (var cmd = tx.CreateCommand("SELECT guardian_profile_id FROM fees.payment WHERE id = $1 AND status = 'succeeded'"))
        {
            cmd.Parameters.AddWithValue(paymentId);
            guardian = await cmd.ExecuteScalarAsync(ct) as Guid? ?? throw new RefundRefusedException("not_found", "Unknown payment.");
        }

        // القفل أولًا: الطلب المكرر المتزامن ينتظر الأول، ثم يجد سنده
        await Payments.LockGuardianAsync(tx, guardian, ct);
        await using (var cmd = tx.CreateCommand("SELECT id, payment_id = $2 AND amount = $3 AND way = $4 FROM fees.refund WHERE request_id = $1"))
        {
            cmd.Parameters.AddWithValue(request.RequestId!.Value);
            cmd.Parameters.AddWithValue(paymentId);
            cmd.Parameters.AddWithValue(request.Amount!.Value);
            cmd.Parameters.AddWithValue(request.Way!);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            if (await reader.ReadAsync(ct))
            {
                return reader.GetBoolean(1) ? reader.GetGuid(0) : throw new RefundRefusedException("request_reused", "The request id belongs to another refund.");
            }
        }

        string currency, method;
        string? gatewayName, gatewayRef;
        decimal available;
        bool returned;
        await using (var cmd = tx.CreateCommand($"SELECT p.currency, p.method, p.gateway, p.gateway_ref, {Available}, {ReturnedToCard} FROM fees.payment p WHERE p.id = $1"))
        {
            cmd.Parameters.AddWithValue(paymentId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            await reader.ReadAsync(ct);
            (currency, method, gatewayName, gatewayRef, available, returned) = (reader.GetString(0), reader.GetString(1), await reader.IsDBNullAsync(2, ct) ? null : reader.GetString(2),
                await reader.IsDBNullAsync(3, ct) ? null : reader.GetString(3), reader.GetDecimal(4), reader.GetBoolean(5));
        }

        if (!Ways(method, gatewayName is not null, returned).Contains(request.Way))
        {
            throw new RefundRefusedException(returned && request.Way == ToCard ? "refunded_to_card_before" : "refund_way_not_possible", "This payment cannot be refunded this way.", "way");
        }

        if (request.Amount > available)
        {
            throw new RefundRefusedException("exceeds_credit", "The refund exceeds what is left of the payment.", "amount");
        }

        Guid? till = request.Way == Cash ? await TillAsync(tx, user.ProfileId!.Value, request.Amount.Value, ct) : null;
        var id = Guid.CreateVersion7();
        var now = InvoiceIssuer.Now();
        var number = (await InvoiceIssuer.NumbersAsync(tx, "RF", await Payments.ReceiptYearAsync(tx, ct), 1, ct))[0];
        var (card, reason) = (request.Way == ToCard, request.Reason!.Trim());
        var waits = card && !found;
        await using (var cmd = tx.CreateCommand("""
            INSERT INTO fees.refund (id, tenant_id, number, request_id, guardian_profile_id, payment_id, amount, currency, way, status, reason, reference, cash_session_id,
                                     gateway, gateway_ref, next_check_at, requested_by, requested_at, finished_at)
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18, $19)
            """))
        {
            cmd.Parameters.AddWithValue(id);
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(number);
            cmd.Parameters.AddWithValue(request.RequestId.Value);
            cmd.Parameters.AddWithValue(guardian);
            cmd.Parameters.AddWithValue(paymentId);
            cmd.Parameters.AddWithValue(request.Amount.Value);
            cmd.Parameters.AddWithValue(currency);
            cmd.Parameters.AddWithValue(request.Way!);
            cmd.Parameters.AddWithValue(waits ? "pending" : "succeeded");
            cmd.Parameters.AddWithValue(reason);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Text, request.Way == Transfer ? request.Reference!.Trim() : DBNull.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)till ?? DBNull.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Text, card ? gatewayName! : DBNull.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Text, card ? gatewayRef! : DBNull.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.TimestampTz, waits ? now : DBNull.Value);
            cmd.Parameters.AddWithValue(user.ProfileId!.Value);
            cmd.Parameters.AddWithValue(now);
            cmd.Parameters.AddWithValue(NpgsqlDbType.TimestampTz, waits ? DBNull.Value : now);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        await using (var cmd = tx.CreateCommand("""
            INSERT INTO fees.credit_refund (id, tenant_id, request_id, guardian_profile_id, payment_id, amount, refunded_on, note, recorded_by, refund_id)
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
            """))
        {
            cmd.Parameters.AddWithValue(Guid.CreateVersion7());
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(request.RequestId.Value);
            cmd.Parameters.AddWithValue(guardian);
            cmd.Parameters.AddWithValue(paymentId);
            cmd.Parameters.AddWithValue(request.Amount.Value);
            cmd.Parameters.AddWithValue(await InvoiceIssuer.SchoolTodayAsync(tx, now, ct));
            cmd.Parameters.AddWithValue(reason);
            cmd.Parameters.AddWithValue(user.ProfileId!.Value);
            cmd.Parameters.AddWithValue(id);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        await AuditTrail.RecordAsync(tx, user, "billing", "fees.refund.create", "refund", id.ToString(), cancellationToken: ct);
        if (!waits)
        {
            await AnnounceAsync(tx, id, ct);
        }

        return id;
    }

    /// <summary>رد جرى من لوحة البوابة بلا علمنا: يُكتب سنده بمبلغه عندها. يلزم أن يكون المبلغ رصيدًا، فمن رد ثمن فاتورة يصدر إشعارها الدائن أولًا.</summary>
    public async Task RecordFoundAsync(TenantId tenant, Guid paymentId, GatewayPayment theirs, CurrentUser user, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(tenant, ct);
        if (theirs.Refunded == 0)
        {
            throw new RefundRefusedException("already_recorded", "Nothing was refunded at the gateway.");
        }

        await WriteAsync(tx, paymentId, new NewRefundRequest(Guid.CreateVersion7(), theirs.Refunded, ToCard, "رُد من لوحة بوابة الدفع", null), user, ct, found: true);
        await tx.CommitAsync(ct);
    }

    /// <summary>خزينة الموظف المفتوحة وفيها ما يكفي. الصف مقفول حتى نهاية المعاملة، فلا تُقفل ولا يُصرف نقدها مرتين.</summary>
    private static async Task<Guid> TillAsync(TenantTransaction tx, Guid cashier, decimal amount, CancellationToken ct)
    {
        Guid till;
        await using (var cmd = tx.CreateCommand("SELECT id FROM fees.cash_session WHERE cashier_profile_id = $1 AND closed_at IS NULL FOR UPDATE"))
        {
            cmd.Parameters.AddWithValue(cashier);
            till = await cmd.ExecuteScalarAsync(ct) as Guid? ?? throw new RefundRefusedException("till_not_open", "Open your till before paying cash out.");
        }

        return await Tills.CashInAsync(tx, till, ct) >= amount ? till : throw new RefundRefusedException("till_short", "The till does not hold this much cash.", "amount");
    }

    /// <summary>تم الرد: رسالة ولي الأمر والحدث، مرة واحدة مع تغيّر الحالة.</summary>
    private static async Task AnnounceAsync(TenantTransaction tx, Guid id, CancellationToken ct)
    {
        Guid guardian, payment;
        OutboxEvent happened;
        await using (var cmd = tx.CreateCommand("""
            SELECT r.guardian_profile_id, r.payment_id, r.number, p.receipt_number, r.finished_at, r.currency, r.amount, r.way,
                   (SELECT count(*) FROM fees.refund x WHERE x.payment_id = r.payment_id AND x.status = 'succeeded')::int
            FROM fees.refund r JOIN fees.payment p ON p.tenant_id = r.tenant_id AND p.id = r.payment_id WHERE r.id = $1
            """))
        {
            cmd.Parameters.AddWithValue(id);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            await reader.ReadAsync(ct);
            (guardian, payment) = (reader.GetGuid(0), reader.GetGuid(1));
            happened = FeeEvents.PaymentRefunded(id, reader.GetString(2), payment, reader.GetString(3), guardian, reader.GetInt32(8), reader.GetFieldValue<DateTimeOffset>(4), reader.GetString(5),
                reader.GetDecimal(6), reader.GetString(7));
        }

        await GuardianMessages.AddAsync(tx, [GuardianMessages.Refund(guardian, payment, id)], ct);
        await Outbox.AddAsync(tx, happened, ct);
    }

    // ---------------------------------------------------------------- الرد عبر البوابة

    public Task<int> SettleWaitingAsync(DateTimeOffset now, CancellationToken ct) => SettleWaitingAsync(now, null, ct);

    /// <summary>ما لم نعرف نتيجته من الردود. يعيد عدد ما حُسم.</summary>
    public async Task<int> SettleWaitingAsync(DateTimeOffset now, Guid? only, CancellationToken ct)
    {
        var waiting = new List<(Guid Tenant, Guid Id)>();
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        await using (var cmd = tx.CreateCommand("SELECT tenant_id, refund_id FROM fees.waiting_refunds($1)"))
        {
            cmd.Parameters.AddWithValue(now.ToUniversalTime());
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                waiting.Add((reader.GetGuid(0), reader.GetGuid(1)));
            }
        }

        var settled = 0;
        foreach (var (tenant, id) in waiting.Where(w => only is null || w.Tenant == only))
        {
            settled += await SettleAsync(new TenantId(tenant), id, now, ct) ? 1 : 0;
        }

        return settled;
    }

    /// <summary>
    /// يسأل البوابة عن الدفعة أولًا دائمًا: إن كان المبلغ رُد فقد تم (ولو انقطع جواب طلبنا)، وإلا طُلب، بحد أقصى مرتين.
    /// </summary>
    public async Task<bool> SettleAsync(TenantId tenant, Guid id, DateTimeOffset now, CancellationToken ct)
    {
        string? key;
        string reference;
        decimal amount;
        int sends;
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            await using (var cmd = tx.CreateCommand("UPDATE fees.refund SET next_check_at = $2 WHERE id = $1 AND status = 'pending' AND next_check_at <= $3 RETURNING gateway_ref, amount, sends"))
            {
                cmd.Parameters.AddWithValue(id);
                cmd.Parameters.AddWithValue((now + Lease).ToUniversalTime());
                cmd.Parameters.AddWithValue(now.ToUniversalTime());
                await using var reader = await cmd.ExecuteReaderAsync(ct);
                if (!await reader.ReadAsync(ct))
                {
                    return false; // حُسم، أو يسأل عنه غيرنا
                }

                (reference, amount, sends) = (reader.GetString(0), reader.GetDecimal(1), reader.GetInt16(2));
            }

            key = await checkouts.KeyAsync(tx, ct);
            await tx.CommitAsync(ct);
        }

        try
        {
            if (key is null)
            {
                throw new GatewayException("gateway_not_connected", "The school's gateway account is not connected.");
            }

            var payment = await gateway.ReadPaymentAsync(key, reference, ct) ?? throw new GatewayException("gateway_not_found", "The gateway does not know the payment.");
            if (payment.Refunded == 0 && payment.Paid && sends < MaxSends)
            {
                await SendingAsync(tenant, id, ct);
                sends++;
                try
                {
                    payment = await gateway.RefundAsync(key, reference, amount, ct);
                }
                catch (GatewayException e) when (e.Code == "gateway_refused")
                {
                    payment = await gateway.ReadPaymentAsync(key, reference, ct) ?? payment;
                    if (payment.Refunded == 0)
                    {
                        return await FailAsync(tenant, id, e.Message, ct);
                    }
                }
            }

            return payment.Refunded == amount ? await SucceedAsync(tenant, id, ct)
                : await FailAsync(tenant, id, payment.Refunded > 0 ? "refunded_elsewhere" : "gateway_refused", ct); // رُد غير هذا المبلغ من لوحة البوابة، أو طلبناه مرتين ولم يحدث
        }
        catch (GatewayException e) when (sends == 0 && e.Code != "gateway_unavailable")
        {
            return await FailAsync(tenant, id, e.Code, ct); // لم نطلب شيئًا بعد، فلا مال خرج
        }
        catch (GatewayException e)
        {
            LogUnanswered(logger, id, e.Code);
            await using var tx = await db.BeginAsync(tenant, CancellationToken.None);
            await using var cmd = tx.CreateCommand("UPDATE fees.refund SET next_check_at = $2, error = $3 WHERE id = $1 AND status = 'pending'");
            cmd.Parameters.AddWithValue(id);
            cmd.Parameters.AddWithValue((now + Later).ToUniversalTime());
            cmd.Parameters.AddWithValue(e.Code);
            await cmd.ExecuteNonQueryAsync(CancellationToken.None);
            await tx.CommitAsync(CancellationToken.None);
            return false;
        }
    }

    /// <summary>يُكتب قبل الطلب: انقطاع بعده يعني أن المال قد يكون خرج.</summary>
    private async Task SendingAsync(TenantId tenant, Guid id, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(tenant, ct);
        await using var cmd = tx.CreateCommand("UPDATE fees.refund SET sends = sends + 1 WHERE id = $1 AND status = 'pending'");
        cmd.Parameters.AddWithValue(id);
        await cmd.ExecuteNonQueryAsync(ct);
        await tx.CommitAsync(ct);
    }

    private async Task<bool> SucceedAsync(TenantId tenant, Guid id, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(tenant, ct);
        await InvoiceIssuer.LockSharedAsync(tx, ct);
        if (await FinishAsync(tx, id, "succeeded", null, ct) is null)
        {
            return false;
        }

        await AnnounceAsync(tx, id, ct);
        await tx.CommitAsync(ct);
        return true;
    }

    /// <summary>المبلغ يعود إلى رصيد ولي الأمر، ثم إلى فاتورة صدرت له في الأثناء.</summary>
    private async Task<bool> FailAsync(TenantId tenant, Guid id, string error, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(tenant, ct);
        await InvoiceIssuer.LockAsync(tx, ct);
        if (await FinishAsync(tx, id, "failed", error.Length > 300 ? error[..300] : error, ct) is not { } guardian)
        {
            return false;
        }

        await using (var cmd = tx.CreateCommand("""
            INSERT INTO fees.credit_refund (id, tenant_id, request_id, guardian_profile_id, payment_id, amount, refunded_on, note, recorded_by, refund_id, reverses_id)
            SELECT $2, tenant_id, $2, guardian_profile_id, payment_id, -amount, refunded_on, note, recorded_by, refund_id, id FROM fees.credit_refund WHERE refund_id = $1 AND reverses_id IS NULL
            """))
        {
            cmd.Parameters.AddWithValue(id);
            cmd.Parameters.AddWithValue(Guid.CreateVersion7());
            await cmd.ExecuteNonQueryAsync(ct);
        }

        await Payments.ApplyCreditAsync(tx, [guardian], ct);
        await tx.CommitAsync(ct);
        LogFailed(logger, id, tenant.Value, error);
        return true;
    }

    private static async Task<Guid?> FinishAsync(TenantTransaction tx, Guid id, string status, string? error, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            UPDATE fees.refund SET status = $2, error = $3, next_check_at = NULL, finished_at = now() WHERE id = $1 AND status = 'pending' RETURNING guardian_profile_id
            """);
        cmd.Parameters.AddWithValue(id);
        cmd.Parameters.AddWithValue(status);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)error ?? DBNull.Value);
        return await cmd.ExecuteScalarAsync(ct) as Guid?;
    }

    // ---------------------------------------------------------------- القراءة

    private const string Available = """
        p.amount - coalesce((SELECT sum(a.amount) FROM fees.allocation a WHERE a.tenant_id = p.tenant_id AND a.payment_id = p.id), 0)
                 - coalesce((SELECT sum(c.amount) FROM fees.credit_refund c WHERE c.tenant_id = p.tenant_id AND c.payment_id = p.id), 0)
        """;

    private const string ReturnedToCard = "EXISTS (SELECT 1 FROM fees.refund f WHERE f.tenant_id = p.tenant_id AND f.payment_id = p.id AND f.way = 'gateway' AND f.status <> 'failed')";

    public static async Task<Refundable?> ReadRefundableAsync(TenantTransaction tx, Guid guardianId, Guid user, CancellationToken ct)
    {
        LocalizedText name;
        string currency;
        await using (var cmd = tx.CreateCommand("""
            SELECT coalesce(pe.display_name, '{}')::text, (SELECT currency FROM fees.settings)
            FROM fees.guardian_balance b LEFT JOIN ref.profile pr ON pr.profile_id = b.guardian_profile_id LEFT JOIN ref.person pe ON pe.person_id = pr.person_id WHERE b.guardian_profile_id = $1
            """))
        {
            cmd.Parameters.AddWithValue(guardianId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            if (!await reader.ReadAsync(ct))
            {
                return null;
            }

            (name, currency) = (LocalizedText.FromJson(reader.GetString(0)), reader.GetString(1));
        }

        var payments = new List<RefundablePayment>();
        await using (var cmd = tx.CreateCommand($"""
            SELECT * FROM (
                SELECT p.id, p.receipt_number, p.received_at, p.method, c.till_number, p.amount, {Available} AS available, p.gateway IS NOT NULL, {ReturnedToCard}
                FROM fees.payment p LEFT JOIN fees.cash_session c ON c.tenant_id = p.tenant_id AND c.id = p.cash_session_id
                WHERE p.guardian_profile_id = $1 AND p.status = 'succeeded') f
            WHERE available > 0 ORDER BY received_at DESC, receipt_number DESC
            """))
        {
            cmd.Parameters.AddWithValue(guardianId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                payments.Add(new RefundablePayment(reader.GetGuid(0), reader.GetString(1), reader.GetFieldValue<DateTimeOffset>(2), reader.GetString(3),
                    await reader.IsDBNullAsync(4, ct) ? null : reader.GetInt16(4), reader.GetDecimal(5), reader.GetDecimal(6), Ways(reader.GetString(3), reader.GetBoolean(7), reader.GetBoolean(8))));
            }
        }

        decimal? cash = await Tills.OpenIdAsync(tx, user, ct) is { } till ? await Tills.CashInAsync(tx, till, ct) : null;
        return new Refundable(guardianId, name, currency, payments.Sum(p => p.Available), cash, payments);
    }

    internal sealed record Filter(Guid? Id = null, Guid? GuardianId = null, Guid? PaymentId = null, string? Query = null, string? Status = null, int Limit = 1, int Offset = 0);

    public static async Task<RefundPage> ReadAsync(TenantTransaction tx, Filter filter, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            WITH matching AS (
                SELECT r.*, p.receipt_number, p.method, coalesce(g.display_name, '{}')::text AS guardian
                FROM fees.refund r JOIN fees.payment p ON p.tenant_id = r.tenant_id AND p.id = r.payment_id
                LEFT JOIN ref.profile gp ON gp.tenant_id = r.tenant_id AND gp.profile_id = r.guardian_profile_id LEFT JOIN ref.person g ON g.person_id = gp.person_id
                WHERE ($1::uuid IS NULL OR r.id = $1) AND ($2::uuid IS NULL OR r.guardian_profile_id = $2) AND ($3::uuid IS NULL OR r.payment_id = $3) AND ($5::text IS NULL OR r.status = $5)
                  AND ($4::text IS NULL OR r.number ILIKE '%' || $4 || '%' OR p.receipt_number ILIKE '%' || $4 || '%' OR r.reference ILIKE '%' || $4 || '%' OR g.display_name::text ILIKE '%' || $4 || '%'))
            SELECT m.id, m.number, m.requested_at, m.finished_at, m.guardian_profile_id, m.guardian, m.payment_id, m.receipt_number, m.method, m.amount, m.currency, m.way, m.status, m.reason,
                   m.reference, c.till_number, by.display_name::text, m.error, count(*) OVER ()::int, coalesce(sum(m.amount) FILTER (WHERE m.status <> 'failed') OVER (), 0)
            FROM matching m LEFT JOIN fees.cash_session c ON c.tenant_id = m.tenant_id AND c.id = m.cash_session_id
            LEFT JOIN ref.profile bp ON bp.tenant_id = m.tenant_id AND bp.profile_id = m.requested_by LEFT JOIN ref.person by ON by.person_id = bp.person_id
            ORDER BY m.requested_at DESC, m.number DESC LIMIT $6 OFFSET $7
            """);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)filter.Id ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)filter.GuardianId ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)filter.PaymentId ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)filter.Query ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)filter.Status ?? DBNull.Value);
        cmd.Parameters.AddWithValue(filter.Limit);
        cmd.Parameters.AddWithValue(filter.Offset);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var items = new List<RefundItem>();
        var (count, total) = (0, 0m);
        while (await reader.ReadAsync(ct))
        {
            string? Text(int i) => reader.IsDBNull(i) ? null : reader.GetString(i);
            (count, total) = (reader.GetInt32(18), reader.GetDecimal(19));
            items.Add(new RefundItem(reader.GetGuid(0), reader.GetString(1), reader.GetFieldValue<DateTimeOffset>(2), await reader.IsDBNullAsync(3, ct) ? null : reader.GetFieldValue<DateTimeOffset>(3),
                reader.GetGuid(4), LocalizedText.FromJson(reader.GetString(5)), reader.GetGuid(6), reader.GetString(7), reader.GetString(8), reader.GetDecimal(9), reader.GetString(10),
                reader.GetString(11), reader.GetString(12), reader.GetString(13), Text(14), await reader.IsDBNullAsync(15, ct) ? null : reader.GetInt16(15),
                Text(16) is { } by ? LocalizedText.FromJson(by) : null, Text(17)));
        }

        return new RefundPage(items, count, total);
    }

    // ---------------------------------------------------------------- الواجهة

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/fees/accounts/{guardianId:guid}/refundable", RefundableAsync).Returns<Refundable>("getRefundable", "Collection").RequireFeature("sis.fees").RequirePermission("sis.fees.issue");
        endpoints.MapPost("/fees/payments/{paymentId:guid}/refunds", CreateAsync).Returns<RefundItem>("refundPayment", "Collection", StatusCodes.Status201Created)
            .RequireFeature("sis.fees").RequirePermission("sis.fees.issue");
        endpoints.MapGet("/fees/refunds", ListAsync).Returns<RefundPage>("listRefunds", "Collection").RequireFeature("sis.fees").RequirePermission("sis.fees.read");
        endpoints.MapGet("/fees/refunds/{refundId:guid}/pdf", PdfAsync).WithName("downloadRefundPdf").WithTags("Collection")
            .Produces<IFormFile>(StatusCodes.Status200OK, "application/pdf").ProducesProblem(StatusCodes.Status404NotFound).RequireFeature("sis.fees").RequirePermission("sis.fees.read");
    }

    private static async Task<IResult> RefundableAsync(Guid guardianId, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        return await ReadRefundableAsync(tx, guardianId, user.ProfileId!.Value, ct) is { } found ? Results.Ok(found) : ApiProblems.NotFound();
    }

    private static async Task<IResult> CreateAsync(Guid paymentId, NewRefundRequest request, Refunds refunds, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var errors = new Dictionary<string, string[]>();
        if (request.RequestId is null || request.RequestId == Guid.Empty)
        {
            errors["request_id"] = ["A unique id for this request."];
        }

        if (request.Amount is not { } amount || amount <= 0 || amount >= 10_000_000 || FeeCalculator.Round(amount) != amount)
        {
            errors["amount"] = ["A positive amount in halalas."];
        }

        if (request.Way is not (ToCard or Cash or Transfer))
        {
            errors["way"] = ["gateway, cash or bank_transfer."];
        }

        if (string.IsNullOrWhiteSpace(request.Reason) || request.Reason.Length > 500)
        {
            errors["reason"] = ["Required, at most 500 characters."];
        }

        if (request.Way == Transfer && (string.IsNullOrWhiteSpace(request.Reference) || request.Reference.Length > 100))
        {
            errors["reference"] = ["The transfer number, at most 100 characters."];
        }

        if (errors.Count > 0)
        {
            return ApiProblems.Invalid(errors);
        }

        var user = CurrentUser.From(http.User);
        try
        {
            var id = await refunds.RequestAsync(user.RequireTenant(), paymentId, request, user, ct);
            await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
            return Results.Created($"/fees/refunds/{id}", (await ReadAsync(tx, new Filter(Id: id), ct)).Items[0]);
        }
        catch (RefundRefusedException e)
        {
            return e.Code == "not_found" ? ApiProblems.NotFound() : ApiProblems.Conflict(e.Code, e.Message, e.Field);
        }
        catch (PostgresException e) when (e.ConstraintName == "refund_tenant_id_request_id_key")
        {
            return ApiProblems.Conflict("request_reused", "The request id belongs to another refund.");
        }
    }

    private static async Task<IResult> ListAsync(
        string? q, string? status, [FromQuery(Name = "guardian_id")] Guid? guardianId, int? page, [FromQuery(Name = "page_size")] int? pageSize, TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        var size = Math.Clamp(pageSize ?? 50, 1, 200);
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        return Results.Ok(await ReadAsync(tx, new Filter(GuardianId: guardianId, Query: string.IsNullOrWhiteSpace(q) ? null : q.Trim(), Status: status, Limit: size, Offset: (Math.Max(page ?? 1, 1) - 1) * size), ct));
    }

    private static async Task<IResult> PdfAsync(Guid refundId, TenantDataSource db, FeeDocument document, IEInvoicing eInvoicing, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        // لا سند مطبوع لما لم يخرج ماله
        if ((await ReadAsync(tx, new Filter(Id: refundId), ct)).Items is not [{ Status: "succeeded" } refund])
        {
            return ApiProblems.NotFound();
        }

        var seller = (await eInvoicing.GetStateAsync(tx, ct)).Seller;
        var model = new RefundModel(refund, seller, await CollectEndpoints.SchoolAsync(tx, ct), await SchoolTrial.IsOnAsync(tx, ct));
        await AuditTrail.RecordAsync(tx, user, "data_access", "fees.refund.read", "refund", refundId.ToString(), cancellationToken: ct);
        await tx.CommitAsync(ct);
        return Results.File(document.RenderRefund(model), "application/pdf", $"{refund.Number}.pdf");
    }

    [LoggerMessage(Level = LogLevel.Warning, Message = "The gateway did not answer about refund {Refund}: {Reason}. It stays pending.")]
    private static partial void LogUnanswered(ILogger logger, Guid refund, string reason);

    [LoggerMessage(Level = LogLevel.Error, Message = "Refund {Refund} of tenant {Tenant} was not made: {Reason}. The amount is credit again.")]
    private static partial void LogFailed(ILogger logger, Guid refund, Guid tenant, string reason);
}
