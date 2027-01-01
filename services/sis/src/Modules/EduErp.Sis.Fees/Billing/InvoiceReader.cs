using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using NpgsqlTypes;

namespace EduErp.Sis.Fees.Billing;

/// <summary>حالة المستند لدى الهيئة. فارغة للرصيد الافتتاحي، فهو لا يُبلَّغ.</summary>
internal sealed record InvoiceReporting(string Status, long Counter, Guid Uuid, DateTimeOffset? SubmittedAt, string? Error);

internal sealed record InvoiceLine(
    Guid Id, Guid StudentId, LocalizedText Item, decimal Amount, decimal Discount, IReadOnlyList<LocalizedText> Discounts,
    string TaxCode, decimal TaxRate, decimal TaxAmount, decimal Total, decimal CreditedAmount, decimal CreditedTax);

internal sealed record InvoiceStudent(Guid StudentId, LocalizedText Name, string Number, LocalizedText? Grade);

internal sealed record CreditNoteItem(
    Guid Id, string Number, Guid InvoiceId, string InvoiceNumber, LocalizedText Guardian, DateTimeOffset IssuedAt, string ReasonCode, string? Note,
    decimal Subtotal, decimal Tax, decimal Total, InvoiceReporting? Reporting);

internal sealed record InvoiceDetail(
    Guid Id, string Number, string YearCode, int InstallmentSeq, bool IsOpeningBalance, bool IsFinal, DateTimeOffset IssuedAt, DateOnly DueOn, string Currency,
    Guid GuardianId, LocalizedText Guardian, IReadOnlyList<InvoiceStudent> Students, IReadOnlyList<InvoiceLine> Lines,
    decimal Subtotal, decimal Discount, decimal Tax, decimal Total, decimal Credited, decimal Paid, decimal Outstanding,
    InvoiceReporting? Reporting, IReadOnlyList<CreditNoteItem> CreditNotes, IReadOnlyList<InvoicePayment> Payments);

/// <summary>ما وصل إلى هذه الفاتورة من دفعة، وقد يكون جزءًا منها.</summary>
internal sealed record InvoicePayment(string ReceiptNumber, DateTimeOffset ReceivedAt, decimal Amount, string Method);

/// <summary>قراءة الفاتورة الصادرة بأسمائها وقت صدورها، للشاشة وللمستند المطبوع ولولي الأمر.</summary>
internal static class InvoiceReader
{
    public static async Task<(InvoiceDetail Invoice, InvoiceSnapshot Snapshot, string? Qr)?> ReadAsync(
        TenantTransaction tx, IEInvoicing eInvoicing, Guid invoiceId, CancellationToken ct, Guid? onlyGuardian = null)
    {
        InvoiceDetail invoice;
        InvoiceSnapshot snapshot;
        await using (var cmd = tx.CreateCommand("""
            SELECT i.number, y.code, i.installment_seq, i.is_opening_balance, i.issued_at, i.due_on, i.currency, i.guardian_profile_id, fees.shown(i.snapshot)::text,
                   i.subtotal, i.discount_total, i.tax_total, i.total, b.credited, b.paid, b.outstanding, i.is_final
            FROM fees.invoice i JOIN fees.v_invoice_balance b ON b.tenant_id = i.tenant_id AND b.invoice_id = i.id
            JOIN academic.academic_year y ON y.tenant_id = i.tenant_id AND y.id = i.academic_year_id
            WHERE i.id = $1 AND i.status = 'issued' AND ($2::uuid IS NULL OR i.guardian_profile_id = $2)
            """))
        {
            cmd.Parameters.AddWithValue(invoiceId);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)onlyGuardian ?? DBNull.Value);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            if (!await reader.ReadAsync(ct))
            {
                return null;
            }

            snapshot = InvoiceSnapshot.FromJson(reader.GetString(8));
            invoice = new InvoiceDetail(invoiceId, reader.GetString(0), reader.GetString(1), reader.GetInt16(2), reader.GetBoolean(3), reader.GetBoolean(16), reader.GetFieldValue<DateTimeOffset>(4),
                reader.GetFieldValue<DateOnly>(5), reader.GetString(6), reader.GetGuid(7), snapshot.Guardian,
                [.. snapshot.Students.Select(s => new InvoiceStudent(s.Id, s.Name, s.Number, s.Grade))], [],
                reader.GetDecimal(9), reader.GetDecimal(10), reader.GetDecimal(11), reader.GetDecimal(12), reader.GetDecimal(13), reader.GetDecimal(14), reader.GetDecimal(15), null, [], []);
        }

        var lines = new List<InvoiceLine>();
        await using (var cmd = tx.CreateCommand("""
            SELECT l.id, l.student_id, l.fee_item_id, l.amount, l.discount, coalesce(l.discount_type_ids, '{}'), l.tax_code, l.tax_rate, l.tax_amount,
                   coalesce(c.amount, 0), coalesce(c.tax, 0)
            FROM fees.invoice_line l
            LEFT JOIN fees.fee_item i ON i.tenant_id = l.tenant_id AND i.id = l.fee_item_id
            LEFT JOIN LATERAL (SELECT sum(n.amount) AS amount, sum(n.tax_amount) AS tax FROM fees.credit_note_line n
                               WHERE n.tenant_id = l.tenant_id AND n.invoice_line_id = l.id) c ON true
            WHERE l.invoice_id = $1 ORDER BY i.sort_order, i.code
            """))
        {
            cmd.Parameters.AddWithValue(invoiceId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                var (amount, discount, tax) = (reader.GetDecimal(3), reader.GetDecimal(4), reader.GetDecimal(8));
                lines.Add(new InvoiceLine(reader.GetGuid(0), reader.GetGuid(1), snapshot.NameOf(reader.GetGuid(2)), amount, discount,
                    [.. reader.GetFieldValue<Guid[]>(5).Select(id => snapshot.Discounts.First(d => d.Id == id).Name)],
                    reader.GetString(6), reader.GetDecimal(7), tax, amount - discount + tax, reader.GetDecimal(9), reader.GetDecimal(10)));
            }
        }

        var order = snapshot.Students.Select((s, i) => (s.Id, i)).ToDictionary(s => s.Id, s => s.i);
        var notes = await CreditNotesAsync(tx, eInvoicing, invoiceId, null, ct);
        var status = (await eInvoicing.GetStatusesAsync(tx, [invoiceId], ct)).GetValueOrDefault(invoiceId);
        return (invoice with { Lines = [.. lines.OrderBy(l => order[l.StudentId])], CreditNotes = notes, Payments = await PaymentsAsync(tx, invoiceId, ct), Reporting = Reporting(status) }, snapshot, status?.QrPayload);
    }

    public static async Task<List<InvoicePayment>> PaymentsAsync(TenantTransaction tx, Guid invoiceId, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT p.receipt_number, p.received_at, sum(a.amount), p.method FROM fees.allocation a JOIN fees.payment p ON p.tenant_id = a.tenant_id AND p.id = a.payment_id
            WHERE a.invoice_id = $1 GROUP BY p.id HAVING sum(a.amount) > 0 ORDER BY p.received_at, p.receipt_number
            """);
        cmd.Parameters.AddWithValue(invoiceId);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var payments = new List<InvoicePayment>();
        while (await reader.ReadAsync(ct))
        {
            payments.Add(new InvoicePayment(reader.GetString(0), reader.GetFieldValue<DateTimeOffset>(1), reader.GetDecimal(2), reader.GetString(3)));
        }

        return payments;
    }

    /// <summary>أحدث الإشعارات في العام، أو إشعارات فاتورة بعينها.</summary>
    public static async Task<List<CreditNoteItem>> CreditNotesAsync(TenantTransaction tx, IEInvoicing eInvoicing, Guid? invoiceId, Guid? yearId, CancellationToken ct, Guid? creditNoteId = null)
    {
        var notes = new List<CreditNoteItem>();
        await using (var cmd = tx.CreateCommand("""
            SELECT c.id, c.number, c.invoice_id, i.number, coalesce(i.snapshot->'guardian', '{}')::text, c.issued_at, c.reason_code, c.note, c.subtotal, c.tax_total, c.total
            FROM fees.credit_note c JOIN fees.invoice i ON i.tenant_id = c.tenant_id AND i.id = c.invoice_id
            WHERE ($1::uuid IS NULL OR c.invoice_id = $1) AND ($2::uuid IS NULL OR i.academic_year_id = $2) AND ($3::uuid IS NULL OR c.id = $3)
            ORDER BY c.issued_at DESC, c.number DESC LIMIT 100
            """))
        {
            cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)invoiceId ?? DBNull.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)yearId ?? DBNull.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)creditNoteId ?? DBNull.Value);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                notes.Add(new CreditNoteItem(reader.GetGuid(0), reader.GetString(1), reader.GetGuid(2), reader.GetString(3), LocalizedText.FromJson(reader.GetString(4)),
                    reader.GetFieldValue<DateTimeOffset>(5), reader.GetString(6), await reader.IsDBNullAsync(7, ct) ? null : reader.GetString(7),
                    reader.GetDecimal(8), reader.GetDecimal(9), reader.GetDecimal(10), null));
            }
        }

        var statuses = await eInvoicing.GetStatusesAsync(tx, [.. notes.Select(n => n.Id)], ct);
        return [.. notes.Select(n => n with { Reporting = Reporting(statuses.GetValueOrDefault(n.Id)) })];
    }

    public static InvoiceReporting? Reporting(TaxDocumentStatus? s) => s is null ? null : new(s.Status, s.Counter, s.Uuid, s.SubmittedAt, s.Error);
}
