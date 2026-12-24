using System.Globalization;
using EduErp.Platform.Messaging;
using EduErp.Sis.Contracts;

namespace EduErp.Sis.Fees.Billing;

/// <summary>أحداث الرسوم، كما في عقدهما. المبالغ نصوص عشرية، فلا يضيع كسر في قارئ يستعمل العائم.</summary>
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

    /// <summary>التوزيع وقت التسجيل. ما يتغير بعده (رصيد طُبّق أو إشعار دائن) لا يغيّر الدفعة.</summary>
    public static OutboxEvent PaymentReceived(
        Guid paymentId, string receiptNumber, Guid guardianId, DateTimeOffset receivedAt, string currency, decimal amount, string method,
        IReadOnlyList<(Guid InvoiceId, decimal Amount)> allocations, decimal unallocated) =>
        new("fee-payment", "FeePaymentReceived", 1, "FeePayment", paymentId.ToString(), 1, new
        {
            payment_id = paymentId,
            receipt_number = receiptNumber,
            guardian_profile_id = guardianId,
            received_at = receivedAt,
            currency,
            amount = Money(amount),
            method,
            allocations = allocations.Select(a => new { invoice_id = a.InvoiceId, amount = Money(a.Amount) }).ToArray(),
            unallocated_amount = Money(unallocated),
        });

    /// <summary>إصدار السجل يزيد واحدًا مع كل رد من الدفعة، بعد إصدارها الأول.</summary>
    public static OutboxEvent PaymentRefunded(
        Guid refundId, string number, Guid paymentId, string receiptNumber, Guid guardianId, int ordinal, DateTimeOffset refundedAt, string currency, decimal amount, string way) =>
        new("fee-payment", "FeePaymentRefunded", 1, "FeePayment", paymentId.ToString(), 1 + ordinal, new
        {
            refund_id = refundId,
            number,
            payment_id = paymentId,
            receipt_number = receiptNumber,
            guardian_profile_id = guardianId,
            refunded_at = refundedAt,
            currency,
            amount = Money(amount),
            way,
        });

    private static string Money(decimal value) => value.ToString("0.00", CultureInfo.InvariantCulture);
}
