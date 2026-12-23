using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Fees.Billing;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Fees.Collection;

/// <summary>أحدث قسط صدر في العام المفتوح: صافي فواتيره بعد الإشعارات، وما سُدد منها.</summary>
internal sealed record InstallmentCollection(int Seq, DateOnly DueOn, decimal Billed, decimal Collected);

/// <summary>أرقام التحصيل للرئيسية. Arrears: ما بقي من الأرصدة الافتتاحية، وRemindersToday: تذكيرات كُتبت اليوم.</summary>
internal sealed record CollectionSummary(
    string Currency, InstallmentCollection? Installment, decimal Outstanding, decimal Overdue, int OverdueGuardians, decimal Arrears, int ArrearsGuardians, int RemindersToday);

internal static class SummaryEndpoint
{
    public static void Map(IEndpointRouteBuilder endpoints) =>
        endpoints.MapGet("/fees/summary", async (TenantDataSource db, HttpContext http, CancellationToken ct) =>
            {
                await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
                var currency = (await FeeSetupStore.ReadOptionsAsync(tx, ct)).Currency;
                var today = await InvoiceIssuer.SchoolTodayAsync(tx, InvoiceIssuer.Now(), ct);
                await SchoolWide.HintAsync(tx, ct);
                await using var cmd = tx.CreateCommand("""
                    WITH credits AS (SELECT invoice_id, sum(total) AS total FROM fees.credit_note GROUP BY invoice_id),
                         paid AS (SELECT invoice_id, sum(amount) AS total FROM fees.allocation GROUP BY invoice_id),
                         invoices AS MATERIALIZED (
                             SELECT i.guardian_profile_id, i.academic_year_id, i.installment_seq, i.is_opening_balance, i.is_final, i.due_on,
                                    i.total - coalesce(c.total, 0) AS billed, coalesce(p.total, 0) AS paid
                             FROM fees.invoice i LEFT JOIN credits c ON c.invoice_id = i.id LEFT JOIN paid p ON p.invoice_id = i.id WHERE i.status = 'issued'),
                         current AS (
                             SELECT i.installment_seq AS seq, min(i.due_on) AS due_on, sum(i.billed) AS billed, sum(i.paid) AS paid
                             FROM invoices i JOIN academic.academic_year y ON y.id = i.academic_year_id AND y.status = 'open'
                             WHERE NOT i.is_opening_balance AND NOT i.is_final GROUP BY i.installment_seq ORDER BY i.installment_seq DESC LIMIT 1)
                    SELECT (SELECT seq FROM current), (SELECT due_on FROM current), (SELECT billed FROM current), (SELECT paid FROM current),
                           coalesce(sum(billed - paid), 0), coalesce(sum(billed - paid) FILTER (WHERE due_on < $1), 0),
                           count(DISTINCT guardian_profile_id) FILTER (WHERE due_on < $1 AND billed > paid)::int,
                           coalesce(sum(billed - paid) FILTER (WHERE is_opening_balance), 0), count(DISTINCT guardian_profile_id) FILTER (WHERE is_opening_balance AND billed > paid)::int,
                           (SELECT count(*)::int FROM fees.guardian_message m WHERE m.template_code LIKE 'fees.reminder%' AND m.status <> 'skipped'
                                AND (m.created_at AT TIME ZONE (SELECT timezone FROM ref.organization))::date = $1)
                    FROM invoices
                    """);
                cmd.Parameters.AddWithValue(today);
                await using var reader = await cmd.ExecuteReaderAsync(ct);
                await reader.ReadAsync(ct);
                return Results.Ok(new CollectionSummary(currency,
                    await reader.IsDBNullAsync(0, ct) ? null : new InstallmentCollection(reader.GetInt16(0), reader.GetFieldValue<DateOnly>(1), reader.GetDecimal(2), reader.GetDecimal(3)),
                    reader.GetDecimal(4), reader.GetDecimal(5), reader.GetInt32(6), reader.GetDecimal(7), reader.GetInt32(8), reader.GetInt32(9)));
            }).Returns<CollectionSummary>("getCollectionSummary", "Collection").RequireFeature("sis.fees").RequirePermission("sis.fees.read");
}
