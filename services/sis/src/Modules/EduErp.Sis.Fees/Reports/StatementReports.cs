using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using EduErp.Sis.Fees.Billing;
using NpgsqlTypes;

namespace EduErp.Sis.Fees.Reports;

/// <summary>Kind: ‏invoice أو credit_note أو payment أو refund. Charge يزيد ما على ولي الأمر، وPaid ينقصه. Balance بعد الحركة، والسالب رصيد له.</summary>
internal sealed record StatementEntry(
    DateOnly Date, string Kind, string Number, int InstallmentSeq, bool IsOpeningBalance, bool IsFinal, string? Method, decimal Charge, decimal Paid, decimal Balance);

internal sealed record GuardianStatement(
    Guid GuardianId, LocalizedText Guardian, IReadOnlyList<LocalizedText> Students, string Currency, DateOnly From, DateOnly To,
    decimal OpeningBalance, decimal Charged, decimal Paid, decimal ClosingBalance, IReadOnlyList<StatementEntry> Entries);

internal static class StatementReports
{
    /// <summary>بلا مدة: من أول حركة إلى اليوم. اليوم الذي تُحسب عليه الحركة يومها بتوقيت المدرسة.</summary>
    public static async Task<GuardianStatement?> ReadAsync(TenantTransaction tx, Guid guardian, DateOnly? from, DateOnly? to, CancellationToken ct)
    {
        var today = await InvoiceIssuer.SchoolTodayAsync(tx, InvoiceIssuer.Now(), ct);
        LocalizedText name;
        List<LocalizedText> students;
        string currency;
        await using (var cmd = tx.CreateCommand("""
            SELECT coalesce(pe.display_name, '{}')::text, (SELECT currency FROM fees.settings),
                   ARRAY(SELECT s.legal_name::text FROM student.student s WHERE s.id IN (
                       SELECT g.student_id FROM student.guardian_link g WHERE g.guardian_profile_id = $1 AND g.is_financially_responsible AND g.valid_to IS NULL
                       UNION SELECT l.student_id FROM fees.invoice i JOIN fees.invoice_line l ON l.tenant_id = i.tenant_id AND l.invoice_id = i.id WHERE i.guardian_profile_id = $1 AND i.status = 'issued')
                       ORDER BY s.birth_date, s.student_number)
            FROM ref.profile pr LEFT JOIN LATERAL (SELECT (SELECT n.display_name FROM ref.person n WHERE n.person_id = pr.person_id) AS display_name) pe ON true
            WHERE pr.profile_id = $1 AND (EXISTS (SELECT 1 FROM fees.guardian_balance WHERE guardian_profile_id = $1) OR EXISTS (SELECT 1 FROM student.guardian_link WHERE guardian_profile_id = $1))
            """))
        {
            cmd.Parameters.AddWithValue(guardian);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            if (!await reader.ReadAsync(ct))
            {
                return null;
            }

            name = LocalizedText.FromJson(reader.GetString(0));
            currency = await reader.IsDBNullAsync(1, ct) ? "SAR" : reader.GetString(1);
            students = [.. reader.GetFieldValue<string[]>(2).Select(LocalizedText.FromJson)];
        }

        var end = to ?? today;
        await using var read = tx.CreateCommand("""
            WITH z AS (SELECT coalesce((SELECT timezone FROM ref.organization), 'Asia/Riyadh') AS zone),
            mine AS MATERIALIZED (SELECT * FROM fees.invoice WHERE guardian_profile_id = $1 AND status = 'issued'),
            paid AS MATERIALIZED (SELECT * FROM fees.payment WHERE guardian_profile_id = $1 AND status = 'succeeded'),
            moves AS (
                SELECT i.issued_at AS at, (i.issued_at AT TIME ZONE z.zone)::date AS day, 1 AS rank, 'invoice' AS kind, i.number, i.installment_seq, i.is_opening_balance, i.is_final, NULL::text AS method, i.total AS charge, 0::numeric AS paid
                FROM mine i, z
                UNION ALL SELECT c.issued_at, (c.issued_at AT TIME ZONE z.zone)::date, 2, 'credit_note', c.number, i.installment_seq, i.is_opening_balance, i.is_final, NULL, 0, c.total
                FROM fees.credit_note c JOIN mine i ON i.id = c.invoice_id, z
                UNION ALL SELECT p.received_at, (p.received_at AT TIME ZONE z.zone)::date, 3, 'payment', p.receipt_number, 0, false, false, p.method, 0, p.amount FROM paid p, z
                UNION ALL SELECT r.recorded_at, r.refunded_on, 4, 'refund', coalesce(f.number, p.receipt_number), 0, false, false, NULL, r.amount, 0
                FROM fees.credit_refund r JOIN paid p ON p.id = r.payment_id LEFT JOIN fees.refund f ON f.tenant_id = r.tenant_id AND f.id = r.refund_id
                WHERE f.status IS DISTINCT FROM 'failed' -- رد رفضته البوابة وعكسه لا يظهران
            )
            SELECT day, kind, number, installment_seq, is_opening_balance, is_final, method, charge, paid FROM moves WHERE $2::date IS NULL OR day <= $2 ORDER BY day, at, rank, number
            """);
        read.Parameters.AddWithValue(guardian);
        read.Parameters.AddWithValue(NpgsqlDbType.Date, end);
        var entries = new List<StatementEntry>();
        decimal opening = 0, balance = 0;
        DateOnly? first = null;
        await using (var reader = await read.ExecuteReaderAsync(ct))
        {
            while (await reader.ReadAsync(ct))
            {
                var (day, charge, paid) = (reader.GetFieldValue<DateOnly>(0), reader.GetDecimal(7), reader.GetDecimal(8));
                first ??= day;
                balance += charge - paid;
                if (day < from)
                {
                    opening = balance;
                    continue;
                }

                entries.Add(new StatementEntry(day, reader.GetString(1), reader.GetString(2), reader.GetInt32(3), reader.GetBoolean(4), reader.GetBoolean(5),
                    await reader.IsDBNullAsync(6, ct) ? null : reader.GetString(6), charge, paid, balance));
            }
        }

        return new GuardianStatement(guardian, name, students, currency, from ?? first ?? end, end, opening, entries.Sum(e => e.Charge), entries.Sum(e => e.Paid), balance, entries);
    }

    public static ReportSheet Sheet(GuardianStatement r, ReportLanguage t, LocalizedText school)
    {
        string What(StatementEntry e) => e.Kind switch
        {
            "invoice" => ReportEndpoints.InstallmentName(t, e.InstallmentSeq, e.IsOpeningBalance, e.IsFinal),
            "credit_note" => $"{t.Pick("إشعار دائن", "Credit note")} · {ReportEndpoints.InstallmentName(t, e.InstallmentSeq, e.IsOpeningBalance, e.IsFinal)}",
            "payment" => $"{t.Pick("دفعة", "Payment")} · {ReportEndpoints.MethodName(t, e.Method!)}",
            _ => t.Pick("رد رصيد", "Credit refund"),
        };
        return new ReportSheet(t.Pick("كشف حساب", "Statement"), $"{t.Pick("كشف حساب", "Account statement")}: {t.Pick(r.Guardian)}",
            [
                $"{t.Pick(school)} · {string.Join(t.Pick("، ", ", "), r.Students.Select(s => t.Pick(s)))}",
                t.Pick($"من {t.Day(r.From)} إلى {t.Day(r.To)}. المبالغ بعملة {r.Currency}.", $"From {t.Day(r.From)} to {t.Day(r.To)}. Amounts in {r.Currency}."),
                t.Pick($"الرصيد أول المدة: {r.OpeningBalance:#,##0.00}. الرصيد السالب لولي الأمر.", $"Balance at the start: {r.OpeningBalance:#,##0.00}. A negative balance is in the guardian's favor."),
            ],
            [
                new(t.Pick("التاريخ", "Date"), ReportFormat.Date, 14), new(t.Pick("البيان", "Details"), Width: 34), new(t.Pick("الرقم", "Number"), Width: 24),
                new(t.Pick("عليه", "Charges"), ReportFormat.Money), new(t.Pick("له", "Payments"), ReportFormat.Money), new(t.Pick("الرصيد", "Balance"), ReportFormat.Money),
            ],
            [.. r.Entries.Select(e => (IReadOnlyList<object?>)[e.Date, What(e), e.Number, e.Charge == 0 ? null : e.Charge, e.Paid == 0 ? null : e.Paid, e.Balance])],
            [null, t.Pick("الإجمالي", "Total"), null, r.Charged, r.Paid, r.ClosingBalance]);
    }
}
