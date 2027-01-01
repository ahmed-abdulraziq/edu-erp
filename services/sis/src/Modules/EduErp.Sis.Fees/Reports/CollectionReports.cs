using System.Globalization;
using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using EduErp.Sis.Fees.Billing;
using NpgsqlTypes;

namespace EduErp.Sis.Fees.Reports;

/// <summary>Installment: رقم القسط، أو final للفواتير الختامية، أو all. Nationality: ‏SA أو other.</summary>
internal sealed record CollectionFilter(string? Installment, Guid? GradeId, string? Nationality);

internal sealed record InstallmentOption(int Seq, DateOnly DueOn);

/// <summary>Billed صافي الفواتير بعد الإشعارات الدائنة. Remaining = NotDue + Overdue.</summary>
internal sealed record CollectionRow(Guid GradeId, LocalizedText Grade, int Students, decimal Billed, decimal Collected, decimal Remaining, decimal NotDue, decimal Overdue);

internal sealed record CollectionTotals(int Students, int Invoices, decimal Billed, decimal Collected, decimal Remaining, decimal NotDue, decimal Overdue, int OverdueGuardians);

/// <summary>التحصيل حسب الصف. الأرصدة الافتتاحية خارج الجدول، فلا قسط لها ولا صف من هذا العام.</summary>
internal sealed record CollectionReport(
    DateOnly AsOf, string Currency, string? Year, string Installment, IReadOnlyList<InstallmentOption> Installments, IReadOnlyList<CollectionRow> Rows, CollectionTotals Totals,
    decimal OpeningArrears, int OpeningGuardians);

internal static class CollectionReports
{
    public static async Task<CollectionReport?> ReadAsync(TenantTransaction tx, CollectionFilter filter, CancellationToken ct)
    {
        if (filter.Nationality is not (null or "SA" or "other"))
        {
            return null;
        }

        var today = await InvoiceIssuer.SchoolTodayAsync(tx, InvoiceIssuer.Now(), ct);
        var currency = (await FeeSetupStore.ReadOptionsAsync(tx, ct)).Currency;
        Guid? year = null;
        string? code = null;
        await using (var cmd = tx.CreateCommand("SELECT id, code FROM academic.academic_year ORDER BY (status = 'open') DESC, starts_on DESC LIMIT 1"))
        await using (var reader = await cmd.ExecuteReaderAsync(ct))
        {
            if (await reader.ReadAsync(ct))
            {
                (year, code) = (reader.GetGuid(0), reader.GetString(1));
            }
        }

        var options = new List<InstallmentOption>();
        await using (var cmd = tx.CreateCommand("""
            SELECT installment_seq, min(due_on) FROM fees.invoice WHERE academic_year_id = $1 AND status = 'issued' AND NOT is_opening_balance AND NOT is_final GROUP BY installment_seq ORDER BY installment_seq
            """))
        {
            cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)year ?? DBNull.Value);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                options.Add(new InstallmentOption(reader.GetInt16(0), reader.GetFieldValue<DateOnly>(1)));
            }
        }

        // بلا اختيار: أحدث قسط صدر، كما في اللوحة
        var installment = filter.Installment ?? (options.Count > 0 ? options[^1].Seq.ToString(CultureInfo.InvariantCulture) : "all");
        short? seq = short.TryParse(installment, NumberStyles.None, CultureInfo.InvariantCulture, out var n) ? n : null;
        if (seq is null && installment is not ("all" or "final"))
        {
            return null;
        }

        await using var read = tx.CreateCommand($$"""
            WITH inv AS MATERIALIZED (
                SELECT i.id, i.guardian_profile_id, i.due_on, coalesce(p.paid, 0) AS paid
                FROM fees.invoice i LEFT JOIN (SELECT invoice_id, sum(amount) AS paid FROM fees.allocation GROUP BY invoice_id) p ON p.invoice_id = i.id
                WHERE i.academic_year_id = $1 AND i.status = 'issued' AND NOT i.is_opening_balance
                  AND ($2 = 'all' OR ($2 = 'final' AND i.is_final) OR (NOT i.is_final AND i.installment_seq = $3))
            ), {{InvoiceShares.Cte}}, parts AS (
                SELECT inv.id, inv.guardian_profile_id, inv.due_on, x.student_id, x.net, x.paid FROM shares x JOIN inv ON inv.id = x.invoice_id
            ), placed AS (
                SELECT DISTINCT ON (e.student_id) e.student_id, p.grade_id FROM student.enrollment e JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id
                WHERE e.academic_year_id = $1 ORDER BY e.student_id, p.valid_from DESC
            )
            SELECT g.id, g.name::text, count(DISTINCT x.student_id)::int, count(DISTINCT x.id)::int, coalesce(sum(x.net), 0), coalesce(sum(x.paid), 0),
                   coalesce(sum(x.net - x.paid) FILTER (WHERE x.due_on >= $4), 0), coalesce(sum(x.net - x.paid) FILTER (WHERE x.due_on < $4), 0),
                   count(DISTINCT x.guardian_profile_id) FILTER (WHERE x.due_on < $4 AND x.net > x.paid)::int
            FROM parts x JOIN placed d ON d.student_id = x.student_id JOIN academic.grade g ON g.id = d.grade_id JOIN student.student s ON s.id = x.student_id
            WHERE ($5::uuid IS NULL OR g.id = $5) AND ($6::text IS NULL OR ($6 = 'SA') = (s.nationality = 'SA'))
            GROUP BY GROUPING SETS ((g.id, g.name, g.grade_order), ()) ORDER BY g.grade_order NULLS LAST
            """);
        read.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)year ?? DBNull.Value);
        read.Parameters.AddWithValue(installment);
        read.Parameters.AddWithValue(NpgsqlDbType.Smallint, (object?)seq ?? DBNull.Value);
        read.Parameters.AddWithValue(today);
        read.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)filter.GradeId ?? DBNull.Value);
        read.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)filter.Nationality ?? DBNull.Value);
        var rows = new List<CollectionRow>();
        var totals = new CollectionTotals(0, 0, 0, 0, 0, 0, 0, 0);
        await using (var reader = await read.ExecuteReaderAsync(ct))
        {
            while (await reader.ReadAsync(ct))
            {
                var (students, billed, collected, notDue, overdue) = (reader.GetInt32(2), reader.GetDecimal(4), reader.GetDecimal(5), reader.GetDecimal(6), reader.GetDecimal(7));
                if (reader.IsDBNull(0))
                {
                    totals = new CollectionTotals(students, reader.GetInt32(3), billed, collected, notDue + overdue, notDue, overdue, reader.GetInt32(8));
                }
                else
                {
                    rows.Add(new CollectionRow(reader.GetGuid(0), LocalizedText.FromJson(reader.GetString(1)), students, billed, collected, notDue + overdue, notDue, overdue));
                }
            }
        }

        await using var opening = tx.CreateCommand($$"""
            WITH inv AS MATERIALIZED (
                SELECT i.id, i.guardian_profile_id, coalesce(p.paid, 0) AS paid
                FROM fees.invoice i LEFT JOIN (SELECT invoice_id, sum(amount) AS paid FROM fees.allocation GROUP BY invoice_id) p ON p.invoice_id = i.id
                WHERE i.is_opening_balance AND i.status = 'issued'
            ), {{InvoiceShares.Cte}}
            SELECT coalesce(sum(x.net - x.paid), 0), count(DISTINCT inv.guardian_profile_id)::int
            FROM shares x JOIN inv ON inv.id = x.invoice_id JOIN student.student s ON s.id = x.student_id WHERE x.net > x.paid
            """);
        await using var arrears = await opening.ExecuteReaderAsync(ct);
        await arrears.ReadAsync(ct);
        return new CollectionReport(today, currency, code, installment, options, rows, totals, arrears.GetDecimal(0), arrears.GetInt32(1));
    }

    public static decimal? Rate(decimal collected, decimal billed) => billed == 0 ? null : collected / billed;

    public static ReportSheet Sheet(CollectionReport r, ReportLanguage t, LocalizedText school)
    {
        var which = r.Installment switch
        {
            "all" => t.Pick("كل الأقساط", "All installments"),
            "final" => t.Pick("الفواتير الختامية", "Final invoices"),
            var seq => t.Pick($"القسط {seq}", $"Installment {seq}"),
        };
        var total = r.Totals;
        return new ReportSheet(t.Pick("التحصيل", "Collection"), t.Pick("التحصيل حسب الصف", "Collection by grade"),
            [
                $"{t.Pick(school)} · {r.Year} · {which}",
                t.Pick($"البيانات حتى {t.Day(r.AsOf)}. المبالغ بعملة {r.Currency}، بعد الإشعارات الدائنة وشاملة الضريبة.", $"As of {t.Day(r.AsOf)}. Amounts in {r.Currency}, after credit notes and including VAT."),
                t.Pick($"خارج الجدول: أرصدة افتتاحية لم تُسدد {r.OpeningArrears:#,##0.00} على {r.OpeningGuardians} ولي أمر.",
                    $"Not in the table: unpaid opening balances of {r.OpeningArrears:#,##0.00} for {r.OpeningGuardians} guardians."),
            ],
            [
                new(t.Pick("الصف", "Grade"), Width: 24), new(t.Pick("الطلاب", "Students"), ReportFormat.Number, 10), new(t.Pick("المفوتر", "Billed"), ReportFormat.Money),
                new(t.Pick("المحصّل", "Collected"), ReportFormat.Money), new(t.Pick("المتبقي", "Remaining"), ReportFormat.Money), new(t.Pick("لم يحن موعده", "Not due yet"), ReportFormat.Money),
                new(t.Pick("فات موعده", "Overdue"), ReportFormat.Money), new(t.Pick("نسبة التحصيل", "Collection rate"), ReportFormat.Percent, 14),
            ],
            [.. r.Rows.Select(x => (IReadOnlyList<object?>)[t.Pick(x.Grade), x.Students, x.Billed, x.Collected, x.Remaining, x.NotDue, x.Overdue, Rate(x.Collected, x.Billed)])],
            [t.Pick("الإجمالي", "Total"), total.Students, total.Billed, total.Collected, total.Remaining, total.NotDue, total.Overdue, Rate(total.Collected, total.Billed)]);
    }
}
