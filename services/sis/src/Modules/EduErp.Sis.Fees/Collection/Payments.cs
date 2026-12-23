using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;
using EduErp.Sis.Fees.Billing;
using NpgsqlTypes;

namespace EduErp.Sis.Fees.Collection;

/// <summary>من أين جاءت الدفعة: خزينة موظف، أو محاولة دفع إلكتروني جلبناها من البوابة.</summary>
internal sealed record PaymentSource(Guid? CashSessionId, Guid? RequestId, string? Reference, string? Gateway, string? GatewayRef, Guid? CheckoutId)
{
    public static PaymentSource Till(Guid session, Guid request, string? reference) => new(session, request, reference, null, null, null);

    public static PaymentSource Online(string gateway, string gatewayRef, Guid checkout) => new(null, null, null, gateway, gatewayRef, checkout);
}

internal sealed record NewPayment(Guid GuardianId, decimal Amount, string Method, Guid? InvoiceId, PaymentSource Source);

internal sealed record PaymentAllocation(Guid InvoiceId, string InvoiceNumber, decimal Amount);

internal sealed record RecordedPayment(Guid Id, string ReceiptNumber, DateTimeOffset ReceivedAt, IReadOnlyList<PaymentAllocation> Allocations, decimal Unallocated);

/// <summary>
/// تسجيل الدفعة: الإيصال برقمه التالي، والتوزيع، والحدث، ورسالة ولي الأمر، كلها في معاملة واحدة، فلا رقم إيصال بلا دفعة.
/// الأقفال: مشترك على المدرسة (الإصدار والإشعار الدائن يأخذانه وحدهما)، ثم حصري على ولي الأمر، ثم صف عدّاد الإيصالات.
/// </summary>
internal static class Payments
{
    public static async Task<RecordedPayment> RecordAsync(TenantTransaction tx, NewPayment payment, CurrentUser? user, CancellationToken ct)
    {
        await LockGuardianAsync(tx, payment.GuardianId, ct);
        var open = await OpenInvoicesAsync(tx, [payment.GuardianId], ct);
        if (payment.InvoiceId is { } chosen)
        {
            open = [.. open.Where(i => i.Id == chosen), .. open.Where(i => i.Id != chosen)];
        }

        var id = Guid.CreateVersion7();
        var now = InvoiceIssuer.Now();
        var currency = (await FeeSetupStore.ReadOptionsAsync(tx, ct)).Currency;
        var receipt = (await InvoiceIssuer.NumbersAsync(tx, "RC", await ReceiptYearAsync(tx, ct), 1, ct))[0];
        await using (var cmd = tx.CreateCommand("""
            INSERT INTO fees.payment (id, tenant_id, receipt_number, guardian_profile_id, amount, currency, method, status, received_at, cash_session_id,
                                      gateway, gateway_ref, recorded_by, request_id, reference, checkout_id)
            VALUES ($1, $2, $3, $4, $5, $6, $7, 'succeeded', $8, $9, $10, $11, $12, $13, $14, $15)
            """))
        {
            cmd.Parameters.AddWithValue(id);
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(receipt);
            cmd.Parameters.AddWithValue(payment.GuardianId);
            cmd.Parameters.AddWithValue(payment.Amount);
            cmd.Parameters.AddWithValue(currency);
            cmd.Parameters.AddWithValue(payment.Method);
            cmd.Parameters.AddWithValue(now);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)payment.Source.CashSessionId ?? DBNull.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)payment.Source.Gateway ?? DBNull.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)payment.Source.GatewayRef ?? DBNull.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)user?.ProfileId ?? DBNull.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)payment.Source.RequestId ?? DBNull.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)payment.Source.Reference ?? DBNull.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)payment.Source.CheckoutId ?? DBNull.Value);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        var left = payment.Amount;
        var rows = new List<AllocationRow>();
        foreach (var invoice in open)
        {
            if (left == 0)
            {
                break;
            }

            var amount = Math.Min(left, invoice.Outstanding);
            var reason = invoice.Id != payment.InvoiceId ? "auto_oldest_first" : payment.Source.CashSessionId is null ? "payer_choice" : "cashier_choice";
            rows.Add(new AllocationRow(id, invoice.Id, amount, null, reason));
            left -= amount;
        }

        await WriteAsync(tx, rows, ct);
        var allocations = rows.Select(r => new PaymentAllocation(r.InvoiceId, open.First(i => i.Id == r.InvoiceId).Number, r.Amount)).ToList();
        await Outbox.AddAsync(tx, FeeEvents.PaymentReceived(id, receipt, payment.GuardianId, now, currency, payment.Amount, payment.Method,
            [.. allocations.Select(a => (a.InvoiceId, a.Amount))], left), ct);
        await GuardianMessages.AddAsync(tx, [GuardianMessages.Receipt(payment.GuardianId, id)], ct);
        if (user is not null)
        {
            await AuditTrail.RecordAsync(tx, user, "billing", "fees.payment.record", "payment", id.ToString(), cancellationToken: ct);
        }

        return new RecordedPayment(id, receipt, now, allocations, left);
    }

    /// <summary>
    /// الرصيد الدائن على الفواتير المفتوحة، الأقدم فالأقدم. يُستدعى بعد إصدار فواتير، وبعد إشعار دائن حرّر مالًا:
    /// فلا يبقى لولي أمر رصيد دائن وعليه فاتورة مفتوحة. المستدعي يحمل القفل الحصري للمدرسة.
    /// </summary>
    public static async Task<decimal> ApplyCreditAsync(TenantTransaction tx, IReadOnlyCollection<Guid> guardians, CancellationToken ct)
    {
        var credits = new List<(Guid Payment, Guid Guardian, decimal Left)>();
        await using (var cmd = tx.CreateCommand("""
            WITH owed AS MATERIALIZED (SELECT guardian_profile_id FROM fees.guardian_balance WHERE guardian_profile_id = ANY($1) AND credit > 0 AND outstanding > 0),
                 paid AS MATERIALIZED (SELECT p.id, p.tenant_id, p.guardian_profile_id, p.amount, p.receipt_number FROM fees.payment p JOIN owed USING (guardian_profile_id) WHERE p.status = 'succeeded')
            SELECT * FROM (
                SELECT p.id, p.guardian_profile_id, p.receipt_number,
                       p.amount - coalesce((SELECT sum(a.amount) FROM fees.allocation a WHERE a.tenant_id = p.tenant_id AND a.payment_id = p.id), 0)
                                - coalesce((SELECT sum(r.amount) FROM fees.credit_refund r WHERE r.tenant_id = p.tenant_id AND r.payment_id = p.id), 0) AS free
                FROM paid p) f
            WHERE free > 0 ORDER BY receipt_number
            """))
        {
            cmd.Parameters.AddWithValue(guardians.ToArray());
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                credits.Add((reader.GetGuid(0), reader.GetGuid(1), reader.GetDecimal(3)));
            }
        }

        if (credits.Count == 0)
        {
            return 0;
        }

        var open = (await OpenInvoicesAsync(tx, [.. credits.Select(c => c.Guardian).Distinct()], ct)).ToLookup(i => i.GuardianId);
        var rows = new List<AllocationRow>();
        foreach (var guardian in credits.GroupBy(c => c.Guardian))
        {
            var invoices = new Queue<OpenInvoice>(open[guardian.Key]);
            foreach (var (payment, _, free) in guardian)
            {
                var left = free;
                while (left > 0 && invoices.TryPeek(out var invoice))
                {
                    var taken = rows.Where(r => r.InvoiceId == invoice.Id).Sum(r => r.Amount);
                    var amount = Math.Min(left, invoice.Outstanding - taken);
                    rows.Add(new AllocationRow(payment, invoice.Id, amount, null, "credit_balance_applied"));
                    left -= amount;
                    if (taken + amount == invoice.Outstanding)
                    {
                        invoices.Dequeue();
                    }
                }
            }
        }

        await WriteAsync(tx, rows, ct);
        return rows.Sum(r => r.Amount);
    }

    /// <summary>إشعار دائن على فاتورة مدفوعة: ما زاد عن صافيها يُسحب من أحدث توزيع عليها، فيعود رصيدًا دائنًا لولي الأمر.</summary>
    public static async Task ReleaseExcessAsync(TenantTransaction tx, Guid invoiceId, CancellationToken ct)
    {
        decimal excess;
        await using (var cmd = tx.CreateCommand("SELECT -outstanding FROM fees.v_invoice_balance WHERE invoice_id = $1"))
        {
            cmd.Parameters.AddWithValue(invoiceId);
            excess = (decimal)(await cmd.ExecuteScalarAsync(ct))!;
        }

        if (excess <= 0)
        {
            return;
        }

        var rows = new List<AllocationRow>();
        await using (var cmd = tx.CreateCommand("""
            SELECT a.id, a.payment_id, a.amount + coalesce((SELECT sum(r.amount) FROM fees.allocation r WHERE r.reverses_id = a.id), 0)
            FROM fees.allocation a WHERE a.invoice_id = $1 AND a.reverses_id IS NULL ORDER BY a.created_at DESC, a.id DESC
            """))
        {
            cmd.Parameters.AddWithValue(invoiceId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (excess > 0 && await reader.ReadAsync(ct))
            {
                var amount = Math.Min(excess, reader.GetDecimal(2));
                if (amount > 0)
                {
                    rows.Add(new AllocationRow(reader.GetGuid(1), invoiceId, -amount, reader.GetGuid(0), "reversal"));
                    excess -= amount;
                }
            }
        }

        await WriteAsync(tx, rows, ct);
    }

    internal sealed record OpenInvoice(Guid Id, string Number, Guid GuardianId, decimal Outstanding);

    /// <summary>الفواتير التي عليها باقٍ، الأقدم استحقاقًا أولًا.</summary>
    private static async Task<List<OpenInvoice>> OpenInvoicesAsync(TenantTransaction tx, Guid[] guardians, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            WITH mine AS MATERIALIZED (SELECT id, number, guardian_profile_id, due_on, issued_at FROM fees.invoice WHERE guardian_profile_id = ANY($1) AND status = 'issued')
            SELECT m.id, m.number, m.guardian_profile_id, b.outstanding
            FROM mine m JOIN LATERAL (SELECT outstanding FROM fees.v_invoice_balance v WHERE v.invoice_id = m.id) b ON b.outstanding > 0
            ORDER BY m.due_on, m.issued_at, m.number
            """);
        cmd.Parameters.AddWithValue(guardians);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var open = new List<OpenInvoice>();
        while (await reader.ReadAsync(ct))
        {
            open.Add(new OpenInvoice(reader.GetGuid(0), reader.GetString(1), reader.GetGuid(2), reader.GetDecimal(3)));
        }

        return open;
    }

    private sealed record AllocationRow(Guid PaymentId, Guid InvoiceId, decimal Amount, Guid? Reverses, string Reason);

    private static async Task WriteAsync(TenantTransaction tx, List<AllocationRow> rows, CancellationToken ct)
    {
        if (rows.Count == 0)
        {
            return;
        }

        await using var cmd = tx.CreateCommand("""
            INSERT INTO fees.allocation (id, tenant_id, payment_id, invoice_id, amount, reverses_id, reason)
            SELECT id, $1, payment, invoice, amount, reverses, reason
            FROM unnest($2::uuid[], $3::uuid[], $4::uuid[], $5::numeric[], $6::uuid[], $7::text[]) AS t (id, payment, invoice, amount, reverses, reason)
            """);
        cmd.Parameters.AddWithValue(tx.Tenant.Value);
        cmd.Parameters.AddWithValue(rows.Select(_ => Guid.CreateVersion7()).ToArray());
        cmd.Parameters.AddWithValue(rows.Select(r => r.PaymentId).ToArray());
        cmd.Parameters.AddWithValue(rows.Select(r => r.InvoiceId).ToArray());
        cmd.Parameters.AddWithValue(rows.Select(r => r.Amount).ToArray());
        cmd.Parameters.AddWithValue(rows.Select(r => r.Reverses).ToArray());
        cmd.Parameters.AddWithValue(rows.Select(r => r.Reason).ToArray());
        await cmd.ExecuteNonQueryAsync(ct);
    }

    public static async Task LockGuardianAsync(TenantTransaction tx, Guid guardian, CancellationToken ct)
    {
        await InvoiceIssuer.LockSharedAsync(tx, ct);
        await using var cmd = tx.CreateCommand("SELECT pg_advisory_xact_lock(hashtextextended('fees.guardian:' || $1::text || $2::text, 0))");
        cmd.Parameters.AddWithValue(tx.Tenant.Value);
        cmd.Parameters.AddWithValue(guardian);
        await cmd.ExecuteNonQueryAsync(ct);
    }

    /// <summary>سنة الترقيم: سنة بداية العام المفتوح، وبين عامين آخر عام.</summary>
    private static async Task<int> ReceiptYearAsync(TenantTransaction tx, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("SELECT left(code, 4)::int FROM academic.academic_year WHERE status <> 'planned' ORDER BY status = 'open' DESC, starts_on DESC LIMIT 1");
        return await cmd.ExecuteScalarAsync(ct) is int year ? year : InvoiceIssuer.Now().Year;
    }
}
