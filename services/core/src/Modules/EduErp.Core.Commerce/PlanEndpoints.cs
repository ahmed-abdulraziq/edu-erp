using EduErp.Core.Commerce.Billing;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Core.Commerce;

internal sealed record PlanItem(string Code, string Product, LocalizedText Name, string PricingMetric, decimal? MinimumCharge);

/// <summary>خطة كما يراها من لم يسجّل بعد: Net لعدد الطلاب المطلوب في السنة قبل الضريبة. وFeatures أسماء ما فيها، بلا حدود الاستهلاك.</summary>
internal sealed record PublicPlan(string Plan, LocalizedText Name, decimal Net, decimal Minimum, IReadOnlyList<PublicFeature> Features);

internal sealed record PublicFeature(string Code, LocalizedText Name);

/// <summary>الخطط المنشورة: للوحة الداخلية عند إنشاء المدرسة، وللصفحة التعريفية بسعرها كما يُحسب في العقد.</summary>
internal static class PlanEndpoints
{
    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/ops/plans", ListAsync).Returns<IReadOnlyList<PlanItem>>("listPlans", "Ops").RequireOperator();
        endpoints.MapGet("/plans", PublicAsync).Returns<IReadOnlyList<PublicPlan>>("getPublicPlans", "Plans").AllowAnonymous().RequireRateLimiting(PublicLimits.Plans)
            .OpenInEveryState("أسعارنا المعلنة، بلا مدرسة");
    }

    private static async Task<IResult> PublicAsync(int students, OpsDataSource db, CancellationToken ct)
    {
        if (students is < 1 or > 20_000)
        {
            return ApiProblems.Invalid(new() { ["students"] = ["1 to 20000."] });
        }

        await using var tx = await db.BeginWithoutTenantAsync(ct);
        var plans = new List<PublicPlan>();
        foreach (var offer in await Orders.OffersAsync(tx, students, 1, 1, Days.Of(DateTimeOffset.UtcNow), ct))
        {
            var id = (await Billing.Contracts.PlanAsync(tx, "sis", offer.Plan, ct))!.Value;
            var minimum = await tx.Command("SELECT coalesce(minimum_charge, 0) FROM commerce.plan_price WHERE plan_id = $1 AND currency = 'SAR'", id).ListAsync(r => r.GetDecimal(0), ct);
            var features = await tx.Command("""
                SELECT f.code, f.name::text FROM commerce.plan_feature x JOIN commerce.feature f ON f.code = x.feature_code WHERE x.plan_id = $1 AND f.metric IS NULL ORDER BY f.code
                """, id).ListAsync(r => new PublicFeature(r.GetString(0), r.Text(1)), ct);
            plans.Add(new PublicPlan(offer.Plan, offer.Name, offer.Quote.Net, minimum.Single(), features));
        }

        return Results.Ok(plans);
    }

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
