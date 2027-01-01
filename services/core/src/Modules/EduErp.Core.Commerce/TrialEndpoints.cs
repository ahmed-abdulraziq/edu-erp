using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Core.Commerce;

internal sealed record StartTrialRequest(string Plan, decimal CommittedQuantity);

internal sealed record TrialStarted(Guid SubscriptionId, string Plan, DateOnly PeriodEnd, IReadOnlyList<string> Features);

/// <summary>
/// اللوحة الداخلية: تجربة لإدارة الطلاب يبدؤها فريقنا. هي تجربة المدرسة التي تسجل بنفسها، بحدودها.
/// </summary>
internal static class TrialEndpoints
{
    public static void Map(IEndpointRouteBuilder endpoints) =>
        endpoints.MapPost("/ops/schools/{tenantId:guid}/trial", StartAsync)
            .Returns<TrialStarted>("startTrial", "Ops", StatusCodes.Status201Created).RequireOperator();

    private static async Task<IResult> StartAsync(
        Guid tenantId, StartTrialRequest request, OpsDataSource db, ITrialStarter trials, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        if (request.CommittedQuantity is < 1 or > 100_000 || request.CommittedQuantity != Math.Truncate(request.CommittedQuantity))
        {
            return Results.ValidationProblem(new Dictionary<string, string[]> { ["committedQuantity"] = ["A whole number of students."] });
        }

        var tenant = new TenantId(tenantId);
        await using var tx = await db.BeginAsync(tenant, ct);
        var outcome = await trials.StartAsync(tx, new NewTrial(request.Plan ?? "", decimal.ToInt32(request.CommittedQuantity), "manual_trial", CurrentUser.From(http.User).PersonId), ct);
        switch (outcome.Refusal)
        {
            case null:
                break;
            case "not_found":
                return Results.NotFound();
            case "unknown_plan":
                return Results.ValidationProblem(new Dictionary<string, string[]> { ["plan"] = ["Unknown or unpublished plan."] });
            default:
                return ApiProblems.Conflict(outcome.Refusal, "School already has a SIS subscription");
        }

        var result = new TrialStarted(outcome.Subscription, request.Plan!, outcome.EndsOn,
            await tx.Command("SELECT feature_code FROM commerce.entitlement WHERE product = 'sis' AND enabled ORDER BY feature_code").ListAsync(r => r.GetString(0), ct));
        await tx.CommitAsync(ct);
        await audit.WriteAsync(new AuditEntry("billing", "subscription.trial_started", "success",
            CurrentUser.From(http.User).PersonId, Tenant: tenant, ResourceType: "subscription",
            ResourceId: result.SubscriptionId.ToString(), IpAddress: http.Connection.RemoteIpAddress?.ToString()), ct);
        return Results.Created($"/ops/schools/{tenantId}/trial", result);
    }
}
