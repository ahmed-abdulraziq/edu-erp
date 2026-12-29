using System.Globalization;
using EduErp.Platform.Data;

namespace EduErp.Core.Commerce.Billing;

/// <summary>سطر فاتورة. المبلغ قبل الضريبة، وسالب للخصم وحده.</summary>
internal sealed record BillLine(Guid Tenant, string Kind, string Ar, string En, DateOnly From, DateOnly To, decimal Quantity, decimal Amount, DateOnly? MeasuredOn = null);

internal sealed record IssuedInvoice(Guid Id, string Number, decimal Total);

internal sealed class BillingException(string code, string message) : Exception(message)
{
    public string Code { get; } = code;
}

/// <summary>
/// إصدار فواتيرنا وإشعاراتها. الفاتورة تصدر كاملة في معاملة واحدة ولا تتغير بعدها، وتنتظر اعتماد الهيئة قبل أن تراها المدرسة.
/// </summary>
internal static class Invoices
{
    private sealed record Money(decimal Outstanding, decimal Paid, decimal Total, decimal Credited);

    public static async Task<string> NextNumberAsync(DataTransaction tx, string series, string prefix, DateTimeOffset now, CancellationToken ct)
    {
        var year = Days.Of(now).Year;
        await using var cmd = tx.Command("""
            INSERT INTO commerce.document_series (code, fiscal_year, next_number) VALUES ($1, $2, 2)
            ON CONFLICT (code, fiscal_year) DO UPDATE SET next_number = commerce.document_series.next_number + 1 RETURNING next_number - 1
            """, series, year);
        var number = (long)(await cmd.ExecuteScalarAsync(ct))!;
        return string.Create(CultureInfo.InvariantCulture, $"{prefix}-{year}-{number:0000}");
    }

    /// <summary>فارغ: لا شيء يُفوتر (خصم كامل)، فلا فاتورة بصفر.</summary>
    public static async Task<IssuedInvoice?> IssueAsync(
        DataTransaction tx, Subscription subscription, string reason, DateOnly from, DateOnly to, DateOnly due, IReadOnlyList<BillLine> lines, DateTimeOffset now, CancellationToken ct)
    {
        lines = [.. lines.Where(l => l.Amount != 0)];
        if (subscription.Group && lines.Count > 0)
        {
            // فاتورة المجموعة: كل سطر باسم مدرسته
            var names = (await tx.Command("SELECT t.id, COALESCE(o.name->>'ar', o.name->>'en'), COALESCE(o.name->>'en', o.name->>'ar') FROM org.tenant t JOIN org.organization o ON o.id = t.organization_id WHERE t.id = ANY ($1)",
                lines.Select(l => l.Tenant).Distinct().ToArray()).ListAsync(r => (Tenant: r.GetGuid(0), Ar: r.GetString(1), En: r.GetString(2)), ct)).ToDictionary(n => n.Tenant);
            lines = [.. lines.Select(l => l with { Ar = $"{names[l.Tenant].Ar}: {l.Ar}", En = $"{names[l.Tenant].En}: {l.En}" })];
        }

        var net = lines.Sum(l => l.Amount);
        if (net <= 0)
        {
            return null;
        }

        var tax = Pricing.Tax(net);
        var id = Guid.CreateVersion7();
        await tx.Command("""
            INSERT INTO commerce.saas_invoice (id, customer_account_id, period_start, period_end, currency, subtotal_amount, tax_amount, status, reason)
            VALUES ($1, $2, $3, $4, 'SAR', $5, $6, 'draft', $7)
            """, id, subscription.Account, from, to, net, tax, reason).RunAsync(ct);
        var taxLeft = tax;
        for (var i = 0; i < lines.Count; i++)
        {
            var line = lines[i];
            var lineTax = i == lines.Count - 1 ? taxLeft : Pricing.Tax(line.Amount); // المجموع يطابق ضريبة الفاتورة، والفرق هللات في الأخير
            taxLeft -= lineTax;
            await tx.Command("""
                INSERT INTO commerce.saas_invoice_line (invoice_id, subscription_id, tenant_id, kind, description, description_en, service_start, service_end, quantity, unit_price, amount, tax_code, tax_rate, tax_amount, usage_measured_on)
                VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, 'S', $12, $13, $14)
                """, id, subscription.Id, line.Tenant, line.Kind, line.Ar, line.En, line.From, line.To, line.Quantity, Math.Round(line.Amount / line.Quantity, 4), line.Amount, Pricing.TaxRate, lineTax,
                Sql.Null(line.MeasuredOn)).RunAsync(ct);
        }

        var number = await NextNumberAsync(tx, "saas_invoice", "INV", now, ct);
        var ready = await tx.Command("""
            UPDATE commerce.saas_invoice i SET status = 'issued', number = $2, issued_at = $3, due_on = $4, e_invoice_status = 'pending', seller = u.seller,
                   buyer = jsonb_build_object('name', a.billing_name, 'vat_number', a.tax_registration) || a.billing_address
            FROM commerce.signing_unit u, commerce.customer_account a WHERE i.id = $1 AND u.status = 'active' AND a.id = i.customer_account_id
            """, id, number, now.ToUniversalTime(), due).RunAsync(ct);
        return ready == 1 ? new IssuedInvoice(id, number, net + tax) : throw new BillingException("seller_not_registered", "Our own e-invoicing registration is missing.");
    }

    /// <summary>
    /// إشعار دائن بمبلغ قبل الضريبة. الكامل يأخذ ما بقي من الضريبة بالهللة. وما دُفع فوق المستحق بعده يُرد بتحويل.
    /// </summary>
    public static async Task<IssuedInvoice> CreditAsync(DataTransaction tx, Guid invoice, decimal? amount, string reason, string reasonEn, Guid? by, DateTimeOffset now, CancellationToken ct)
    {
        await tx.Command("SELECT 1 FROM commerce.saas_invoice WHERE id = $1 FOR UPDATE", invoice).RunAsync(ct);
        var found = await tx.Command("""
            SELECT i.subtotal_amount, i.tax_amount, i.e_invoice_status, coalesce(sum(n.subtotal_amount), 0), coalesce(sum(n.tax_amount), 0)
            FROM commerce.saas_invoice i LEFT JOIN commerce.credit_note n ON n.invoice_id = i.id WHERE i.id = $1 AND i.status <> 'draft' GROUP BY i.id
            """, invoice).ListAsync(r => (Net: r.GetDecimal(0), Tax: r.GetDecimal(1), Clearance: r.GetString(2), Credited: r.GetDecimal(3), CreditedTax: r.GetDecimal(4)), ct);
        if (found.Count == 0)
        {
            throw new BillingException("not_found", "Unknown invoice.");
        }

        var i = found[0];
        if (i.Clearance != "cleared")
        {
            throw new BillingException("invoice_not_cleared", "The tax authority has not cleared this invoice yet.");
        }

        var left = i.Net - i.Credited;
        var net = amount ?? left;
        if (net <= 0 || net > left)
        {
            throw new BillingException("exceeds_invoice", "More than what is left of the invoice.");
        }

        var tax = net == left ? i.Tax - i.CreditedTax : Math.Min(Pricing.Tax(net), i.Tax - i.CreditedTax);
        var id = Guid.CreateVersion7();
        var number = await NextNumberAsync(tx, "saas_credit_note", "CRN", now, ct);
        await tx.Command("""
            INSERT INTO commerce.credit_note (id, invoice_id, number, subtotal_amount, tax_amount, reason, reason_en, issued_at, issued_by, e_invoice_status)
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, 'pending')
            """, id, invoice, number, net, tax, reason, reasonEn, now.ToUniversalTime(), Sql.Null(by)).RunAsync(ct);
        await tx.Command("UPDATE commerce.saas_invoice SET credited_amount = credited_amount + $2 WHERE id = $1", invoice, net + tax).RunAsync(ct);
        if (net == left)
        {
            await tx.Command("UPDATE commerce.saas_invoice_line SET voided = true WHERE invoice_id = $1", invoice).RunAsync(ct);
        }

        await SettleAsync(tx, invoice, now, ct);
        return new IssuedInvoice(id, number, net + tax);
    }

    /// <summary>
    /// دفعة وصلت. المفتاح مرجعها عند من أوصلها، فلا تُسجل مرتين: خطأ إن سُجلت من قبل يُعاد false.
    /// </summary>
    public static async Task<bool> PayAsync(
        DataTransaction tx, Guid invoice, decimal amount, string method, string provider, string reference, Guid? checkout, Guid? card, Guid? by, string? note, DateTimeOffset receivedAt, DateTimeOffset now, CancellationToken ct)
    {
        await tx.Command("SELECT 1 FROM commerce.saas_invoice WHERE id = $1 FOR UPDATE", invoice).RunAsync(ct);
        var added = await tx.Command("""
            INSERT INTO commerce.saas_payment (invoice_id, payment_method_id, amount, status, received_at, provider, provider_ref, method, checkout_id, recorded_by, note)
            VALUES ($1, $2, $3, 'succeeded', $4, $5, $6, $7, $8, $9, $10) ON CONFLICT (provider, provider_ref) DO NOTHING
            """, invoice, Sql.Null(card), amount, receivedAt.ToUniversalTime(), provider, reference, method, Sql.Null(checkout), Sql.Null(by), Sql.Null(note)).RunAsync(ct);
        if (added == 0)
        {
            return false;
        }

        await tx.Command("UPDATE commerce.saas_invoice SET amount_paid = amount_paid + $2 WHERE id = $1", invoice, amount).RunAsync(ct);
        await SettleAsync(tx, invoice, now, ct);
        return true;
    }

    /// <summary>حالة الفاتورة من مبالغها، لا من ترتيب ما حدث.</summary>
    private static async Task SettleAsync(DataTransaction tx, Guid invoice, DateTimeOffset now, CancellationToken ct)
    {
        var m = (await tx.Command("SELECT outstanding, amount_paid, subtotal_amount + tax_amount, credited_amount FROM commerce.saas_invoice WHERE id = $1", invoice)
            .ListAsync(r => new Money(r.GetDecimal(0), r.GetDecimal(1), r.GetDecimal(2), r.GetDecimal(3)), ct)).Single();
        var status = m.Outstanding > 0 ? m.Paid > 0 ? "partially_paid" : "issued" : m.Credited == m.Total ? "void" : "paid";
        await tx.Command("UPDATE commerce.saas_invoice SET status = $2::commerce.invoice_status, paid_at = CASE WHEN $2 IN ('paid', 'void') THEN COALESCE(paid_at, $3) END WHERE id = $1", invoice, status, now.ToUniversalTime()).RunAsync(ct);
        if (m.Outstanding == 0)
        {
            await tx.Command("UPDATE commerce.saas_checkout SET next_check_at = least(next_check_at, now()) WHERE invoice_id = $1 AND status = 'open'", invoice).RunAsync(ct);
        }
    }
}

/// <summary>اليوم يوم السعودية، أيًا كانت ساعة الخادم.</summary>
internal static class Days
{
    public static readonly TimeSpan Riyadh = TimeSpan.FromHours(3);

    public static DateOnly Of(DateTimeOffset at) => DateOnly.FromDateTime(at.ToOffset(Riyadh).DateTime);

    public static string Text(this DateOnly day) => day.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);

    /// <summary>في وصف السطور: الشرطة المائلة لا تقلب ترتيب الأرقام وسط العربية.</summary>
    public static string Ar(this DateOnly day) => day.ToString("dd/MM/yyyy", CultureInfo.InvariantCulture);

    public static string En(this DateOnly day) => day.ToString("d MMM yyyy", CultureInfo.InvariantCulture);

    public static string Text(this decimal amount) => amount.ToString("#,##0.00", CultureInfo.InvariantCulture);
}
