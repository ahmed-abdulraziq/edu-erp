using System.Text.Json.Serialization;
using EduErp.Platform;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using EduErp.Sis.Fees.Billing;

namespace EduErp.Sis.Fees.Reports;

/// <summary>ما فات موعده موزعًا بعمره بالأيام: 1–30، و31–60، و61–90، وأكثر.</summary>
internal sealed record ArrearsAging(decimal Days30, decimal Days60, decimal Days90, decimal Older);

internal sealed record ArrearsRow(Guid GuardianId, LocalizedText Guardian, int Students, int Invoices, DateOnly OldestDueOn, int DaysLate, decimal Overdue, ArrearsAging Aging)
{
    /// <summary>في الملف وحده: بها تُطابق المدرسة نظامها السابق، فأسماء أولياء الأمور تتكرر.</summary>
    [JsonIgnore]
    public string StudentNumbers { get; init; } = "";
}

internal sealed record ArrearsReport(DateOnly AsOf, string Currency, int Guardians, decimal Overdue, ArrearsAging Aging, IReadOnlyList<ArrearsRow> Rows);

/// <summary>من عليه مبالغ فات موعدها، الأكبر أولًا، ومعها الأرصدة الافتتاحية.</summary>
internal static class ArrearsReports
{
    private const string Late = """
        credits AS (SELECT invoice_id, sum(total) AS total FROM fees.credit_note GROUP BY invoice_id),
        paid AS (SELECT invoice_id, sum(amount) AS total FROM fees.allocation GROUP BY invoice_id),
        late AS MATERIALIZED (
            SELECT i.id AS invoice_id, i.guardian_profile_id, i.due_on, $1 - i.due_on AS days, i.total - coalesce(c.total, 0) - coalesce(p.total, 0) AS owed, i.snapshot->'students' AS students
            FROM fees.invoice i LEFT JOIN credits c ON c.invoice_id = i.id LEFT JOIN paid p ON p.invoice_id = i.id
            WHERE i.status = 'issued' AND i.due_on < $1 AND i.total - coalesce(c.total, 0) - coalesce(p.total, 0) > 0),
        children AS (SELECT guardian_profile_id, count(DISTINCT c->>'id')::int AS n, string_agg(DISTINCT c->>'number', '، ') AS numbers FROM late, jsonb_array_elements(students) c GROUP BY guardian_profile_id)
        """;

    // لموظف الفرع: نصيب أبناء فرعه وحدهم من كل فاتورة
    private const string LateOfCampus = $"""
        inv AS MATERIALIZED (
            SELECT i.id, i.guardian_profile_id, i.due_on, coalesce(p.total, 0) AS paid
            FROM fees.invoice i LEFT JOIN (SELECT invoice_id, sum(amount) AS total FROM fees.allocation GROUP BY invoice_id) p ON p.invoice_id = i.id WHERE i.status = 'issued' AND i.due_on < $1),
        {InvoiceShares.Cte},
        late AS MATERIALIZED (
            SELECT inv.id AS invoice_id, inv.guardian_profile_id, inv.due_on, $1 - inv.due_on AS days, x.net - x.paid AS owed, s.student_number
            FROM shares x JOIN inv ON inv.id = x.invoice_id JOIN student.student s ON s.id = x.student_id WHERE x.net > x.paid),
        children AS (SELECT guardian_profile_id, count(DISTINCT student_number)::int AS n, string_agg(DISTINCT student_number, '، ') AS numbers FROM late GROUP BY guardian_profile_id)
        """;

    public static async Task<ArrearsReport> ReadAsync(TenantTransaction tx, int? limit, int offset, CancellationToken ct)
    {
        var today = await InvoiceIssuer.SchoolTodayAsync(tx, InvoiceIssuer.Now(), ct);
        var currency = (await FeeSetupStore.ReadOptionsAsync(tx, ct)).Currency;
        await using var cmd = tx.CreateCommand($$"""
            WITH {{(CampusScope.Current is null ? Late : LateOfCampus)}}
            SELECT l.guardian_profile_id, coalesce(max(pe.display_name::text), '{}'), coalesce(max(ch.n), 0), count(DISTINCT l.invoice_id)::int, min(l.due_on), sum(l.owed) AS owed,
                   coalesce(sum(l.owed) FILTER (WHERE l.days <= 30), 0), coalesce(sum(l.owed) FILTER (WHERE l.days BETWEEN 31 AND 60), 0),
                   coalesce(sum(l.owed) FILTER (WHERE l.days BETWEEN 61 AND 90), 0), coalesce(sum(l.owed) FILTER (WHERE l.days > 90), 0),
                   count(DISTINCT l.guardian_profile_id)::int, coalesce(max(ch.numbers), '')
            FROM late l LEFT JOIN children ch USING (guardian_profile_id) LEFT JOIN ref.profile pr ON pr.profile_id = l.guardian_profile_id LEFT JOIN LATERAL (SELECT (SELECT n.display_name FROM ref.person n WHERE n.person_id = pr.person_id) AS display_name) pe ON true
            GROUP BY GROUPING SETS ((l.guardian_profile_id), ())
            ORDER BY l.guardian_profile_id IS NOT NULL, owed DESC, 2, 1
            """);
        cmd.Parameters.AddWithValue(today);
        var rows = new List<ArrearsRow>();
        // يُقرأ الكل ويُقطع هنا: متأخرو مدرسة واحدة مئات، والإجمالي يلزم كل صفحة
        ArrearsReport report = new(today, currency, 0, 0, new(0, 0, 0, 0), rows);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        for (var index = -1; await reader.ReadAsync(ct); index++)
        {
            var aging = new ArrearsAging(reader.GetDecimal(6), reader.GetDecimal(7), reader.GetDecimal(8), reader.GetDecimal(9));
            if (reader.IsDBNull(0))
            {
                report = report with { Guardians = reader.GetInt32(10), Overdue = reader.IsDBNull(5) ? 0 : reader.GetDecimal(5), Aging = aging };
            }
            else if (index >= offset && (limit is null || index < offset + limit))
            {
                var oldest = reader.GetFieldValue<DateOnly>(4);
                rows.Add(new ArrearsRow(reader.GetGuid(0), LocalizedText.FromJson(reader.GetString(1)), reader.GetInt32(2), reader.GetInt32(3), oldest, today.DayNumber - oldest.DayNumber,
                    reader.GetDecimal(5), aging)
                { StudentNumbers = reader.GetString(11) });
            }
        }

        return report;
    }

    public static ReportSheet Sheet(ArrearsReport r, ReportLanguage t, LocalizedText school) => new(
        t.Pick("المتأخرات", "Arrears"), t.Pick("المتأخرات حسب ولي الأمر", "Arrears by guardian"),
        [t.Pick(school), t.Pick($"ما فات موعده حتى {t.Day(r.AsOf)}، ومعه الأرصدة الافتتاحية. المبالغ بعملة {r.Currency}.", $"Overdue as of {t.Day(r.AsOf)}, including opening balances. Amounts in {r.Currency}.")],
        [
            new(t.Pick("ولي الأمر", "Guardian"), Width: 32), new(t.Pick("أرقام الطلاب", "Student numbers"), Width: 24), new(t.Pick("الأبناء", "Children"), ReportFormat.Number, 10), new(t.Pick("الفواتير", "Invoices"), ReportFormat.Number, 10),
            new(t.Pick("أقدم استحقاق", "Oldest due date"), ReportFormat.Date), new(t.Pick("أيام التأخر", "Days late"), ReportFormat.Number, 12), new(t.Pick("المتأخر", "Overdue"), ReportFormat.Money),
            new(t.Pick("حتى 30 يومًا", "Up to 30 days"), ReportFormat.Money), new(t.Pick("31–60", "31–60"), ReportFormat.Money), new(t.Pick("61–90", "61–90"), ReportFormat.Money),
            new(t.Pick("أكثر من 90", "Over 90"), ReportFormat.Money),
        ],
        [.. r.Rows.Select(x => (IReadOnlyList<object?>)[t.Pick(x.Guardian), x.StudentNumbers, x.Students, x.Invoices, x.OldestDueOn, x.DaysLate, x.Overdue, x.Aging.Days30, x.Aging.Days60, x.Aging.Days90, x.Aging.Older])],
        [t.Pick("الإجمالي", "Total"), null, null, null, null, null, r.Overdue, r.Aging.Days30, r.Aging.Days60, r.Aging.Days90, r.Aging.Older]);
}
