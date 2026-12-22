using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Core.Commerce;

internal sealed record PlanItem(string Code, string Product, LocalizedText Name, string PricingMetric, decimal? MinimumCharge);

/// <summary>اللوحة الداخلية: الخطط المنشورة، لاختيار خطة الاشتراك عند إنشاء المدرسة.</summary>
internal static class PlanEndpoints
{
    public static void Map(IEndpointRouteBuilder endpoints) =>
        endpoints.MapGet("/ops/plans", ListAsync).Returns<IReadOnlyList<PlanItem>>("listPlans", "Ops").RequireOperator();

    private static async Task<IResult> ListAsync(OpsDataSource db, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await using var cmd = tx.CreateCommand("""
            SELECT DISTINCT ON (p.code) p.code, p.product::text, p.name::text, p.pricing_metric::text, pr.minimum_charge
            FROM commerce.plan p LEFT JOIN commerce.plan_price pr ON pr.plan_id = p.id AND pr.currency = 'SAR'
            WHERE p.status = 'published'
            ORDER BY p.code, p.plan_version DESC
            """);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        var items = new List<PlanItem>();
        while (await reader.ReadAsync(ct))
        {
            items.Add(new PlanItem(reader.GetString(0), reader.GetString(1), LocalizedText.FromJson(reader.GetString(2)),
                reader.GetString(3), reader.IsDBNull(4) ? null : reader.GetDecimal(4)));
        }

        return Results.Ok(items);
    }
}
