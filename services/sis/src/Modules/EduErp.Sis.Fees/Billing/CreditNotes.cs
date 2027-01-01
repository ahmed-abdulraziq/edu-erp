using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;
using EduErp.Sis.Contracts;
using EduErp.Sis.Fees.Collection;
using NpgsqlTypes;

namespace EduErp.Sis.Fees.Billing;

internal sealed record CreditLineRequest(Guid InvoiceLineId, decimal Amount);

/// <summary>
/// RequestId يولده العميل: تكرار الطلب يعيد الإشعار نفسه. المبالغ قبل الضريبة. Release: يتيح إعادة إصدار قسط الطالب
/// بعد تصحيح سببه (الخطة أو الخصم أو المسؤول ماليًا)، وشرطه أن تُعاد فاتورته كاملة.
/// </summary>
internal sealed record CreditNoteRequest(Guid? RequestId, string? ReasonCode, string? Note, IReadOnlyList<CreditLineRequest>? Lines, bool Release);

internal sealed class CreditNoteRefusedException(string code, string message) : Exception(message)
{
    public string Code { get; } = code;
}

/// <summary>الإشعار الدائن: التصحيح الوحيد لفاتورة صادرة. يُحسب ويُرقَّم ويُوقَّع ويُنشر في معاملة واحدة.</summary>
internal sealed class CreditNotes(IEInvoicing eInvoicing, InvoiceIssuer issuer)
{
    /// <summary>أسباب ما يصدر من شاشة الفاتورة. withdrawal_prorate يصدر من الانسحاب وحده.</summary>
    public static readonly IReadOnlyDictionary<string, string> Reasons = new Dictionary<string, string>(StringComparer.Ordinal)
    {
        ["correction"] = "تصحيح فاتورة",
        ["discount_granted"] = "خصم مُنح بعد الإصدار",
        ["other"] = "سبب آخر",
    };

    public static string ReasonText(string code) => Reasons.GetValueOrDefault(code, "انسحاب الطالب");

    /// <summary>السبب كما يُكتب على المستند.</summary>
    public static string ReasonLine(string code, string? note) => string.IsNullOrWhiteSpace(note) ? ReasonText(code) : $"{ReasonText(code)}: {note.Trim()}";

    private sealed record Line(Guid Id, Guid StudentId, Guid ItemId, decimal Net, string TaxCode, decimal TaxRate, decimal Tax, decimal Credited, decimal CreditedTax);

    public async Task<Guid> IssueAsync(TenantTransaction tx, Guid invoiceId, CreditNoteRequest request, CurrentUser user, CancellationToken ct)
    {
        await InvoiceIssuer.LockAsync(tx, ct);
        await using (var cmd = tx.CreateCommand("SELECT id, invoice_id FROM fees.credit_note WHERE request_id = $1"))
        {
            cmd.Parameters.AddWithValue(request.RequestId!.Value);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            if (await reader.ReadAsync(ct))
            {
                return reader.GetGuid(1) == invoiceId ? reader.GetGuid(0) : throw new CreditNoteRefusedException("request_reused", "The request id belongs to another invoice.");
            }
        }

        string number, currency;
        bool opening, final;
        Guid guardian;
        int year, earlier;
        DateTimeOffset issuedAt;
        InvoiceSnapshot snapshot;
        await using (var cmd = tx.CreateCommand("""
            SELECT i.number, i.currency, i.is_opening_balance, left(y.code, 4)::int, i.issued_at, i.snapshot::text,
                   (SELECT count(*) FROM fees.credit_note c WHERE c.tenant_id = i.tenant_id AND c.invoice_id = i.id)::int, i.guardian_profile_id, i.is_final
            FROM fees.invoice i JOIN academic.academic_year y ON y.tenant_id = i.tenant_id AND y.id = i.academic_year_id
            WHERE i.id = $1 AND i.status = 'issued'
            """))
        {
            cmd.Parameters.AddWithValue(invoiceId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            if (!await reader.ReadAsync(ct))
            {
                throw new CreditNoteRefusedException("not_found", "Unknown invoice.");
            }

            (number, currency, opening, year, issuedAt, earlier, guardian, final) =
                (reader.GetString(0), reader.GetString(1), reader.GetBoolean(2), reader.GetInt32(3), reader.GetFieldValue<DateTimeOffset>(4), reader.GetInt32(6), reader.GetGuid(7), reader.GetBoolean(8));
            snapshot = InvoiceSnapshot.FromJson(reader.GetString(5));
        }

        if (final && request.Release)
        {
            throw new CreditNoteRefusedException("final_not_reissued", "The student has left: a final invoice is not issued again.");
        }

        if (!opening)
        {
            await issuer.RequireReadyAsync(tx, ct);
        }

        var lines = await ReadLinesAsync(tx, invoiceId, ct);
        var credited = new List<(Line Line, decimal Amount, decimal Tax)>();
        foreach (var asked in request.Lines!)
        {
            var line = lines.GetValueOrDefault(asked.InvoiceLineId) ?? throw new CreditNoteRefusedException("line_not_in_invoice", "A line is not of this invoice.");
            var (left, leftTax) = (line.Net - line.Credited, line.Tax - line.CreditedTax);
            if (asked.Amount > left)
            {
                throw new CreditNoteRefusedException("exceeds_line", "The credit exceeds what is left of the line.");
            }

            // آخر إشعار على السطر يأخذ باقي ضريبته، فلا تبقى هللة من التقريب على ولي الأمر
            credited.Add((line, asked.Amount, asked.Amount == left ? leftTax : Math.Min(FeeCalculator.Round(asked.Amount * line.TaxRate / 100m), leftTax)));
        }

        var freed = request.Release ? FreedStudents(lines, credited) : [];
        var id = Guid.CreateVersion7();
        var now = InvoiceIssuer.Now();
        var noteNumber = (await InvoiceIssuer.NumbersAsync(tx, "CN", year, 1, ct))[0];
        var (subtotal, tax) = (credited.Sum(c => c.Amount), credited.Sum(c => c.Tax));
        await WriteAsync(tx, id, noteNumber, invoiceId, now, subtotal, tax, request, credited, user, ct);
        if (freed.Count > 0)
        {
            await using var cmd = tx.CreateCommand("UPDATE fees.billed_installment SET released_by = $1 WHERE invoice_id = $2 AND student_id = ANY($3) AND released_by IS NULL");
            cmd.Parameters.AddWithValue(id);
            cmd.Parameters.AddWithValue(invoiceId);
            cmd.Parameters.AddWithValue(freed.ToArray());
            await cmd.ExecuteNonQueryAsync(ct);
        }

        if (!opening)
        {
            await eInvoicing.RegisterAsync(tx, [new TaxDocument(id, noteNumber, now, currency, snapshot.Guardian.Ar ?? snapshot.Guardian.En,
                [.. credited.Select(c => new TaxDocumentLine(snapshot.LineName(c.Line.ItemId, c.Line.StudentId), c.Amount, 0, c.Line.TaxCode, c.Line.TaxRate, c.Tax,
                    snapshot.CitizenId(c.Line.StudentId, c.Line.TaxCode)))],
                new CorrectedInvoice(number, issuedAt), ReasonLine(request.ReasonCode!, request.Note))], ct);
        }

        // فاتورة مدفوعة: ما زاد عن صافيها يعود رصيدًا لولي الأمر، ثم يُخصم من فواتيره المفتوحة إن وُجدت
        await Payments.ReleaseExcessAsync(tx, invoiceId, ct);
        await Payments.ApplyCreditAsync(tx, [guardian], ct);
        await Outbox.AddAsync(tx, FeeEvents.CreditNoteIssued(id, noteNumber, invoiceId, earlier + 1, now, currency, subtotal, tax, request.ReasonCode!), ct);
        await AuditTrail.RecordAsync(tx, user, "billing", "fees.credit_note.issue", "credit_note", id.ToString(), cancellationToken: ct);
        return id;
    }

    /// <summary>طلاب الإشعار الذين لم يبق من سطورهم في الفاتورة شيء.</summary>
    private static List<Guid> FreedStudents(Dictionary<Guid, Line> lines, List<(Line Line, decimal Amount, decimal Tax)> credited)
    {
        var now = credited.ToDictionary(c => c.Line.Id, c => c.Amount);
        var students = credited.Select(c => c.Line.StudentId).Distinct().ToList();
        return lines.Values.Where(l => students.Contains(l.StudentId)).All(l => l.Credited + now.GetValueOrDefault(l.Id) == l.Net)
            ? students
            : throw new CreditNoteRefusedException("release_needs_full_credit", "Credit all lines of the student to allow a new invoice.");
    }

    private static async Task<Dictionary<Guid, Line>> ReadLinesAsync(TenantTransaction tx, Guid invoiceId, CancellationToken ct)
    {
        await using var cmd = tx.CreateCommand("""
            SELECT l.id, l.student_id, l.fee_item_id, l.amount - l.discount, l.tax_code, l.tax_rate, l.tax_amount, coalesce(sum(c.amount), 0), coalesce(sum(c.tax_amount), 0)
            FROM fees.invoice_line l LEFT JOIN fees.credit_note_line c ON c.tenant_id = l.tenant_id AND c.invoice_line_id = l.id
            WHERE l.invoice_id = $1 GROUP BY l.id
            """);
        cmd.Parameters.AddWithValue(invoiceId);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var lines = new Dictionary<Guid, Line>();
        while (await reader.ReadAsync(ct))
        {
            lines[reader.GetGuid(0)] = new Line(reader.GetGuid(0), reader.GetGuid(1), reader.GetGuid(2), reader.GetDecimal(3), reader.GetString(4), reader.GetDecimal(5),
                reader.GetDecimal(6), reader.GetDecimal(7), reader.GetDecimal(8));
        }

        return lines;
    }

    private static async Task WriteAsync(
        TenantTransaction tx, Guid id, string number, Guid invoiceId, DateTimeOffset now, decimal subtotal, decimal tax, CreditNoteRequest request,
        List<(Line Line, decimal Amount, decimal Tax)> credited, CurrentUser user, CancellationToken ct)
    {
        await using (var cmd = tx.CreateCommand("""
            INSERT INTO fees.credit_note (id, tenant_id, number, invoice_id, issued_at, subtotal, tax_total, reason_code, issued_by, note, request_id)
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)
            """))
        {
            cmd.Parameters.AddWithValue(id);
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(number);
            cmd.Parameters.AddWithValue(invoiceId);
            cmd.Parameters.AddWithValue(now);
            cmd.Parameters.AddWithValue(subtotal);
            cmd.Parameters.AddWithValue(tax);
            cmd.Parameters.AddWithValue(request.ReasonCode!);
            cmd.Parameters.AddWithValue(user.ProfileId!.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Text, string.IsNullOrWhiteSpace(request.Note) ? DBNull.Value : request.Note.Trim());
            cmd.Parameters.AddWithValue(request.RequestId!.Value);
            await cmd.ExecuteNonQueryAsync(ct);
        }

        await using (var cmd = tx.CreateCommand("""
            INSERT INTO fees.credit_note_line (tenant_id, credit_note_id, invoice_line_id, amount, tax_amount)
            SELECT $1, $2, line, amount, tax FROM unnest($3::uuid[], $4::numeric[], $5::numeric[]) AS t (line, amount, tax)
            """))
        {
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(id);
            cmd.Parameters.AddWithValue(credited.Select(c => c.Line.Id).ToArray());
            cmd.Parameters.AddWithValue(credited.Select(c => c.Amount).ToArray());
            cmd.Parameters.AddWithValue(credited.Select(c => c.Tax).ToArray());
            await cmd.ExecuteNonQueryAsync(ct);
        }
    }
}
