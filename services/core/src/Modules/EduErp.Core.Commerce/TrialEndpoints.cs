using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using NpgsqlTypes;

namespace EduErp.Core.Commerce;

internal sealed record StartTrialRequest(string Plan, decimal CommittedQuantity);

internal sealed record TrialStarted(Guid SubscriptionId, string Plan, DateOnly PeriodEnd, IReadOnlyList<string> Features);

/// <summary>
/// اللوحة الداخلية: اشتراك تجريبي يدوي لإدارة الطلاب، وحساب الصلاحيات منه.
/// فوترة المنصة وتجديدها في 1ب؛ هنا الاشتراك والتغطية والصلاحيات فقط.
/// </summary>
internal static class TrialEndpoints
{
    public static void Map(IEndpointRouteBuilder endpoints) =>
        endpoints.MapPost("/ops/schools/{tenantId:guid}/trial", StartAsync)
            .Returns<TrialStarted>("startTrial", "Ops", StatusCodes.Status201Created).RequireOperator();

    private static async Task<IResult> StartAsync(
        Guid tenantId, StartTrialRequest request, OpsDataSource db, IAuditLog audit, HttpContext http, CancellationToken ct)
    {
        if (request.CommittedQuantity <= 0)
        {
            return Results.ValidationProblem(new Dictionary<string, string[]> { ["committedQuantity"] = ["Must be positive."] });
        }

        var tenant = new TenantId(tenantId);
        await using var tx = await db.BeginAsync(tenant, ct);

        Guid organizationId;
        string billingName;
        await using (var cmd = tx.CreateCommand("""
            SELECT o.id, COALESCE(o.name->>'ar', o.name->>'en') FROM org.tenant t
            JOIN org.organization o ON o.id = t.organization_id WHERE t.id = $1 AND o.kind = 'school'
            """))
        {
            cmd.Parameters.AddWithValue(tenantId);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            if (!await reader.ReadAsync(ct))
            {
                return Results.NotFound();
            }

            organizationId = reader.GetGuid(0);
            billingName = reader.GetString(1);
        }

        await using (var cmd = tx.CreateCommand("""
            SELECT 1 FROM commerce.subscription_coverage
            WHERE tenant_id = $1 AND product = 'sis' AND (valid_to IS NULL OR valid_to > current_date)
            """))
        {
            cmd.Parameters.AddWithValue(tenantId);
            if (await cmd.ExecuteScalarAsync(ct) is not null)
            {
                return Results.Problem(statusCode: StatusCodes.Status409Conflict, title: "School already has a SIS subscription",
                    extensions: new Dictionary<string, object?> { ["code"] = "already_subscribed" });
            }
        }

        // أحدث إصدار منشور من الخطة، ومدة التجربة من سياستها
        await using var create = tx.CreateCommand("""
            WITH plan AS (
                SELECT id, lifecycle_policy, (lifecycle_policy->>'trial_days')::int AS trial_days
                FROM commerce.plan WHERE product = 'sis' AND code = $1 AND status = 'published'
                ORDER BY plan_version DESC LIMIT 1
            ), account AS (
                INSERT INTO commerce.customer_account (organization_id, billing_name, billing_address, currency)
                VALUES ($2, $3, '{}', 'SAR') RETURNING id
            ), sub AS (
                INSERT INTO commerce.subscription (customer_account_id, product, plan_id, state, lifecycle_policy,
                                                   current_period_start, current_period_end, committed_quantity)
                SELECT account.id, 'sis', plan.id, 'trial', plan.lifecycle_policy,
                       current_date, current_date + plan.trial_days, $4
                FROM account, plan RETURNING id, plan_id, current_period_end
            ), history AS (
                INSERT INTO commerce.subscription_state_history (subscription_id, from_state, to_state, reason, actor_person_id)
                SELECT id, NULL, 'trial', 'manual_trial', $6 FROM sub
            ), coverage AS (
                INSERT INTO commerce.subscription_coverage (subscription_id, tenant_id, product, source, valid_from)
                SELECT id, $5, 'sis', 'own', current_date FROM sub
            ), ent AS (
                INSERT INTO commerce.entitlement (tenant_id, feature_code, product, subscription_id, lifecycle_state,
                                                  enabled, limit_value, overage)
                SELECT $5, pf.feature_code, 'sis', sub.id, 'trial', true,
                       CASE WHEN pf.limit_value IS NULL AND pf.limit_per_unit IS NULL THEN NULL
                            ELSE COALESCE(pf.limit_value, 0) + COALESCE(pf.limit_per_unit, 0) * $4 END,
                       pf.overage
                FROM sub JOIN commerce.plan_feature pf ON pf.plan_id = sub.plan_id
                RETURNING feature_code
            )
            SELECT sub.id, sub.current_period_end, (SELECT array_agg(feature_code ORDER BY feature_code) FROM ent)
            FROM sub
            """);
        create.Parameters.AddWithValue(request.Plan ?? string.Empty);
        create.Parameters.AddWithValue(organizationId);
        create.Parameters.AddWithValue(billingName);
        create.Parameters.AddWithValue(request.CommittedQuantity);
        create.Parameters.AddWithValue(tenantId);
        create.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)CurrentUser.From(http.User).PersonId ?? DBNull.Value);

        TrialStarted result;
        await using (var reader = await create.ExecuteReaderAsync(ct))
        {
            if (!await reader.ReadAsync(ct))
            {
                return Results.ValidationProblem(new Dictionary<string, string[]> { ["plan"] = ["Unknown or unpublished plan."] });
            }

            result = new TrialStarted(reader.GetGuid(0), request.Plan!, reader.GetFieldValue<DateOnly>(1),
                reader.IsDBNull(2) ? [] : reader.GetFieldValue<string[]>(2));
        }

        await EntitlementEvents.PublishSnapshotAsync(tx, "sis", ct);
        await tx.CommitAsync(ct);
        await audit.WriteAsync(new AuditEntry("billing", "subscription.trial_started", "success",
            CurrentUser.From(http.User).PersonId, Tenant: tenant, ResourceType: "subscription",
            ResourceId: result.SubscriptionId.ToString(), IpAddress: http.Connection.RemoteIpAddress?.ToString()), ct);
        return Results.Created($"/ops/schools/{tenantId}/trial", result);
    }
}
