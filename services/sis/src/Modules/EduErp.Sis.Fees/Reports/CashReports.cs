using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using EduErp.Sis.Fees.Billing;
using EduErp.Sis.Fees.Collection;
using NpgsqlTypes;

namespace EduErp.Sis.Fees.Reports;

internal sealed record CashReceipt(
    Guid Id, string ReceiptNumber, DateTimeOffset ReceivedAt, LocalizedText Guardian, string Method, bool Online, int? Till, LocalizedText? Cashier, string? Reference, decimal Amount);

/// <summary>مبلغ رُد في هذا اليوم. الرد إلى البطاقة يُحسب يوم أكدته البوابة.</summary>
internal sealed record CashRefund(Guid Id, string Number, DateTimeOffset RefundedAt, LocalizedText Guardian, string ReceiptNumber, string Way, int? Till, LocalizedText? PaidBy, string? Reference, decimal Amount);

/// <summary>خزينة استقبلت في هذا اليوم أو فُتحت فيه. DayAmount: إيصالات هذا اليوم وحده. والعد والفرق لإقفالها كله، ولو امتدت ليومين.</summary>
internal sealed record CashTill(
    int Number, LocalizedText? Cashier, DateTimeOffset OpenedAt, DateTimeOffset? ClosedAt, decimal OpeningFloat, int DayReceipts, decimal DayAmount, decimal DayCash, decimal DayRefunded,
    decimal? ExpectedCash, decimal? CountedCash, decimal? Difference, string? CloseNote);

internal sealed record CashReport(DateOnly Date, LocalizedText Hijri, string Currency, IReadOnlyList<MethodTotal> Methods, int Receipts, decimal Total, decimal OnlineTotal, IReadOnlyList<CashTill> Tills, IReadOnlyList<CashReceipt> Payments,
    decimal Refunded, IReadOnlyList<CashRefund> Refunds);

/// <summary>الخزينة اليومية: كل ما استُلم وما رُد في يوم بتوقيت المدرسة، من الخزائن وبوابة الدفع.</summary>
internal static class CashReports
{
    public static async Task<CashReport> ReadAsync(TenantTransaction tx, DateOnly? date, CancellationToken ct)
    {
        var day = date ?? await InvoiceIssuer.SchoolTodayAsync(tx, InvoiceIssuer.Now(), ct);
        var currency = (await FeeSetupStore.ReadOptionsAsync(tx, ct)).Currency;
        const string Bounds = "WITH z AS (SELECT coalesce((SELECT timezone FROM ref.organization), 'Asia/Riyadh') AS zone), d AS MATERIALIZED (SELECT $1::timestamp AT TIME ZONE zone AS start, ($1::timestamp + interval '1 day') AT TIME ZONE zone AS stop FROM z)";
        // تقرير الفرع خزائنه وحدها: الدفع الإلكتروني وخزائن المدرسة في تقرير المدرسة كلها، فمجموعهما مع الفروع يومها كله
        const string OwnTills = "(platform.current_campuses() IS NULL OR c.id IS NOT NULL)";
        // بحث بالمفتاح لا ربط: انظر SchoolWide
        static string Named(string profile, string person) => $"LEFT JOIN LATERAL (SELECT (SELECT n.display_name FROM ref.person n WHERE n.person_id = {profile}.person_id) AS display_name) {person} ON true";
        var payments = new List<CashReceipt>();
        await using (var cmd = tx.CreateCommand($$"""
            {{Bounds}}
            SELECT p.id, p.receipt_number, p.received_at, coalesce(g.display_name, '{}')::text, p.method, p.gateway IS NOT NULL, c.till_number, k.display_name::text, p.reference, p.amount
            FROM fees.payment p LEFT JOIN fees.cash_session c ON c.id = p.cash_session_id
            LEFT JOIN ref.profile gp ON gp.profile_id = p.guardian_profile_id {{Named("gp", "g")}}
            LEFT JOIN ref.profile kp ON kp.profile_id = c.cashier_profile_id {{Named("kp", "k")}}
            WHERE p.status = 'succeeded' AND p.received_at >= (SELECT start FROM d) AND p.received_at < (SELECT stop FROM d) AND {{OwnTills}} ORDER BY p.received_at, p.receipt_number
            """))
        {
            cmd.Parameters.AddWithValue(NpgsqlDbType.Timestamp, day.ToDateTime(TimeOnly.MinValue));
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                payments.Add(new CashReceipt(reader.GetGuid(0), reader.GetString(1), reader.GetFieldValue<DateTimeOffset>(2), LocalizedText.FromJson(reader.GetString(3)), reader.GetString(4), reader.GetBoolean(5),
                    reader.IsDBNull(6) ? null : reader.GetInt16(6), reader.IsDBNull(7) ? null : LocalizedText.FromJson(reader.GetString(7)), reader.IsDBNull(8) ? null : reader.GetString(8), reader.GetDecimal(9)));
            }
        }

        var refunds = new List<CashRefund>();
        await using (var cmd = tx.CreateCommand($$"""
            {{Bounds}}
            SELECT r.id, r.number, r.finished_at, coalesce(g.display_name, '{}')::text, p.receipt_number, r.way, c.till_number, k.display_name::text, r.reference, r.amount
            FROM fees.refund r JOIN fees.payment p ON p.id = r.payment_id LEFT JOIN fees.cash_session c ON c.id = r.cash_session_id
            LEFT JOIN ref.profile gp ON gp.profile_id = r.guardian_profile_id {{Named("gp", "g")}}
            LEFT JOIN ref.profile kp ON kp.profile_id = r.requested_by {{Named("kp", "k")}}
            WHERE r.status = 'succeeded' AND r.finished_at >= (SELECT start FROM d) AND r.finished_at < (SELECT stop FROM d) AND {{OwnTills}} ORDER BY r.finished_at, r.number
            """))
        {
            cmd.Parameters.AddWithValue(NpgsqlDbType.Timestamp, day.ToDateTime(TimeOnly.MinValue));
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                refunds.Add(new CashRefund(reader.GetGuid(0), reader.GetString(1), reader.GetFieldValue<DateTimeOffset>(2), LocalizedText.FromJson(reader.GetString(3)), reader.GetString(4), reader.GetString(5),
                    reader.IsDBNull(6) ? null : reader.GetInt16(6), reader.IsDBNull(7) ? null : LocalizedText.FromJson(reader.GetString(7)), reader.IsDBNull(8) ? null : reader.GetString(8), reader.GetDecimal(9)));
            }
        }

        var tills = new List<CashTill>();
        await using (var cmd = tx.CreateCommand($$"""
            {{Bounds}}, day AS (
                SELECT cash_session_id, count(*)::int AS n, sum(amount) AS amount, coalesce(sum(amount) FILTER (WHERE method = 'cash'), 0) AS cash FROM fees.payment
                WHERE status = 'succeeded' AND cash_session_id IS NOT NULL AND received_at >= (SELECT start FROM d) AND received_at < (SELECT stop FROM d) GROUP BY cash_session_id),
            paid_out AS (
                SELECT cash_session_id, sum(amount) AS amount FROM fees.refund
                WHERE cash_session_id IS NOT NULL AND finished_at >= (SELECT start FROM d) AND finished_at < (SELECT stop FROM d) GROUP BY cash_session_id)
            SELECT c.till_number, k.display_name::text, c.opened_at, c.closed_at, c.opening_float, coalesce(day.n, 0), coalesce(day.amount, 0), coalesce(day.cash, 0),
                   c.expected_amount, c.counted_amount, c.difference, c.close_note, coalesce(o.amount, 0)
            FROM fees.cash_session c LEFT JOIN day ON day.cash_session_id = c.id LEFT JOIN paid_out o ON o.cash_session_id = c.id LEFT JOIN ref.profile kp ON kp.profile_id = c.cashier_profile_id {{Named("kp", "k")}}
            WHERE day.n IS NOT NULL OR o.amount IS NOT NULL OR (c.opened_at >= (SELECT start FROM d) AND c.opened_at < (SELECT stop FROM d)) ORDER BY c.till_number, c.opened_at
            """))
        {
            cmd.Parameters.AddWithValue(NpgsqlDbType.Timestamp, day.ToDateTime(TimeOnly.MinValue));
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                decimal? Money(int i) => reader.IsDBNull(i) ? null : reader.GetDecimal(i);
                tills.Add(new CashTill(reader.GetInt16(0), reader.IsDBNull(1) ? null : LocalizedText.FromJson(reader.GetString(1)), reader.GetFieldValue<DateTimeOffset>(2),
                    reader.IsDBNull(3) ? null : reader.GetFieldValue<DateTimeOffset>(3), reader.GetDecimal(4), reader.GetInt32(5), reader.GetDecimal(6), reader.GetDecimal(7), reader.GetDecimal(12),
                    Money(8), Money(9), Money(10), reader.IsDBNull(11) ? null : reader.GetString(11)));
            }
        }

        return new CashReport(day, DualDate.HijriLocalized(day), currency, [.. payments.GroupBy(p => p.Method).Select(g => new MethodTotal(g.Key, g.Count(), g.Sum(p => p.Amount))).OrderByDescending(m => m.Amount)],
            payments.Count, payments.Sum(p => p.Amount), payments.Where(p => p.Online).Sum(p => p.Amount), tills, payments, refunds.Sum(x => x.Amount), refunds);
    }

    public static async Task<IReadOnlyList<ReportSheet>> SheetsAsync(TenantTransaction tx, CashReport r, ReportLanguage t, LocalizedText school, CancellationToken ct)
    {
        var zone = await ReportEndpoints.ZoneAsync(tx, ct);
        DateTime? At(DateTimeOffset? at) => at is { } value ? ReportEndpoints.Local(value, zone) : null;
        string[] notes = [$"{t.Pick(school)} · {t.Day(r.Date)}", t.Pick($"المبالغ بعملة {r.Currency}.", $"Amounts in {r.Currency}.")];
        var receipts = new ReportSheet(t.Pick("الإيصالات", "Receipts"), t.Pick("الخزينة اليومية: الإيصالات", "Daily cash: receipts"), notes,
            [
                new(t.Pick("الإيصال", "Receipt"), Width: 22), new(t.Pick("الوقت", "Time"), ReportFormat.DateTime, 18), new(t.Pick("ولي الأمر", "Guardian"), Width: 32), new(t.Pick("الطريقة", "Method")),
                new(t.Pick("المصدر", "Source"), Width: 26), new(t.Pick("المرجع", "Reference"), Width: 20), new(t.Pick("المبلغ", "Amount"), ReportFormat.Money),
            ],
            [.. r.Payments.Select(p => (IReadOnlyList<object?>)
            [
                p.ReceiptNumber, At(p.ReceivedAt), t.Pick(p.Guardian), ReportEndpoints.MethodName(t, p.Method),
                p.Online ? t.Pick("بوابة الدفع", "Online") : p.Till is { } till ? $"{t.Pick("الخزينة", "Till")} {till} · {t.Pick(p.Cashier)}" : null, p.Reference, p.Amount,
            ])],
            [t.Pick("الإجمالي", "Total"), null, null, null, null, null, r.Total]);
        var returned = new ReportSheet(t.Pick("المردود", "Refunds"), t.Pick("الخزينة اليومية: ما رُد إلى أولياء الأمور", "Daily cash: refunds"), notes,
            [
                new(t.Pick("السند", "Voucher"), Width: 22), new(t.Pick("الوقت", "Time"), ReportFormat.DateTime, 18), new(t.Pick("ولي الأمر", "Guardian"), Width: 32), new(t.Pick("من الإيصال", "From receipt"), Width: 22),
                new(t.Pick("الطريقة", "Method"), Width: 20), new(t.Pick("المرجع", "Reference"), Width: 20), new(t.Pick("المبلغ", "Amount"), ReportFormat.Money),
            ],
            [.. r.Refunds.Select(x => (IReadOnlyList<object?>)
            [
                x.Number, At(x.RefundedAt), t.Pick(x.Guardian), x.ReceiptNumber,
                x.Way switch { "gateway" => t.Pick("إلى البطاقة", "To the card"), "cash" => $"{t.Pick("نقد", "Cash")} · {t.Pick("الخزينة", "Till")} {x.Till}", _ => t.Pick("تحويل بنكي", "Bank transfer") }, x.Reference, x.Amount,
            ])],
            [t.Pick("الإجمالي", "Total"), null, null, null, null, null, r.Refunded]);
        var closing = new ReportSheet(t.Pick("الخزائن", "Tills"), t.Pick("الخزينة اليومية: الإقفال", "Daily cash: closing"), notes,
            [
                new(t.Pick("الخزينة", "Till"), ReportFormat.Number, 10), new(t.Pick("الموظف", "Cashier"), Width: 28), new(t.Pick("فُتحت", "Opened"), ReportFormat.DateTime, 18), new(t.Pick("أُقفلت", "Closed"), ReportFormat.DateTime, 18),
                new(t.Pick("إيصالات اليوم", "Receipts today"), ReportFormat.Number, 14), new(t.Pick("محصّل اليوم", "Collected today"), ReportFormat.Money), new(t.Pick("منه نقد", "Of which cash"), ReportFormat.Money), new(t.Pick("رُد نقدًا اليوم", "Refunded in cash today"), ReportFormat.Money),
                new(t.Pick("النقد المتوقع", "Expected cash"), ReportFormat.Money), new(t.Pick("المعدود", "Counted"), ReportFormat.Money), new(t.Pick("الفرق", "Difference"), ReportFormat.Money), new(t.Pick("ملاحظة", "Note"), Width: 30),
            ],
            [.. r.Tills.Select(x => (IReadOnlyList<object?>)[x.Number, t.Pick(x.Cashier), At(x.OpenedAt), At(x.ClosedAt), x.DayReceipts, x.DayAmount, x.DayCash, x.DayRefunded, x.ExpectedCash, x.CountedCash, x.Difference, x.CloseNote])]);
        return [receipts, returned, closing];
    }
}
