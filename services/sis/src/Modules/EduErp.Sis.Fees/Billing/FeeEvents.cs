using System.Globalization;
using EduErp.Platform.Messaging;
using EduErp.Sis.Contracts;

namespace EduErp.Sis.Fees.Billing;

/// <summary>حدثا الرسوم في هذه المرحلة، كما في عقدهما. المبالغ نصوص عشرية، فلا يضيع كسر في قارئ يستعمل العائم.</summary>
internal static class FeeEvents
{
    public sealed record Line(Guid StudentId, string ItemCode, decimal Amount, decimal Discount, string TaxCode, decimal TaxRate, decimal TaxAmount);

    public static OutboxEvent InvoiceIssued(
        Guid invoiceId, string number, DateTimeOffset issuedAt, DateOnly dueOn, Guid guardianId, string yearCode, int installment, string currency,
        IReadOnlyList<Line> lines, TaxDocumentStatus? eInvoice) =>
        new("fee-invoice", "FeeInvoiceIssued", 1, "FeeInvoice", invoiceId.ToString(), 1, new
        {
            invoice_id = invoiceId,
            number,
            issued_at = issuedAt,
            due_on = dueOn.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture),
            guardian_profile_id = guardianId,
            academic_year = yearCode,
            installment_no = installment,
            currency,
            subtotal = Money(lines.Sum(l => l.Amount)),
            discount_total = Money(lines.Sum(l => l.Discount)),
            tax_total = Money(lines.Sum(l => l.TaxAmount)),
            total = Money(lines.Sum(l => l.Amount - l.Discount + l.TaxAmount)),
            lines = lines.Select(l => new
            {
                student_id = l.StudentId,
                fee_item_code = l.ItemCode,
                amount = Money(l.Amount),
                discount = Money(l.Discount),
                tax_code = l.TaxCode,
                tax_rate = Money(l.TaxRate),
                tax_amount = Money(l.TaxAmount),
            }).ToArray(),
            e_invoice = eInvoice is null ? null : new { system = "zatca", uuid = eInvoice.Uuid, counter = eInvoice.Counter, status = eInvoice.Status },
        });

    /// <summary>إصدار السجل = 1 للفاتورة، ويزيد واحدًا مع كل إشعار عليها.</summary>
    public static OutboxEvent CreditNoteIssued(
        Guid creditNoteId, string number, Guid invoiceId, int ordinal, DateTimeOffset issuedAt, string currency, decimal subtotal, decimal tax, string reason) =>
        new("fee-invoice", "FeeCreditNoteIssued", 1, "FeeInvoice", invoiceId.ToString(), 1 + ordinal, new
        {
            credit_note_id = creditNoteId,
            number,
            invoice_id = invoiceId,
            issued_at = issuedAt,
            currency,
            subtotal = Money(subtotal),
            tax_total = Money(tax),
            total = Money(subtotal + tax),
            reason_code = reason,
        });

    private static string Money(decimal value) => value.ToString("0.00", CultureInfo.InvariantCulture);
}
