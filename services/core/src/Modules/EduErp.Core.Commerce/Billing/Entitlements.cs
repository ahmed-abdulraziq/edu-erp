using EduErp.Platform.Data;

namespace EduErp.Core.Commerce.Billing;

/// <summary>صلاحيات المدرسة من اشتراكها: ميزات خطتها، وحدودها من عددها الملتزم، ومرحلته. وقبل العقد الأول: حد التجربة الذي لا يُتجاوز. تُعاد كلها، ولا تُنشر لقطة إن لم يتغير شيء.</summary>
internal static class Entitlements
{
    public static async Task ApplyAsync(TenantTransaction tx, Guid subscription, CancellationToken ct)
    {
        await using var cmd = tx.Command("""
            WITH source AS (
                SELECT s.id, s.product, s.plan_id, s.state, COALESCE(c.committed_quantity, s.committed_quantity, 0) AS quantity,
                       CASE WHEN s.live_since IS NULL THEN jsonb_build_object('sis.enrolled_students', s.lifecycle_policy->'trial_students', 'sis.sms_messages', s.lifecycle_policy->'trial_sms_parts') ELSE '{}' END AS trial
                FROM commerce.subscription_coverage c JOIN commerce.subscription s ON s.id = c.subscription_id
                WHERE c.tenant_id = $1 AND s.product = (SELECT product FROM commerce.subscription WHERE id = $2)
                ORDER BY c.source, c.valid_from DESC LIMIT 1 -- اشتراك المدرسة يتقدم على اشتراك المجموعة
            ), wanted AS (
                SELECT pf.feature_code, s.product, s.id AS subscription_id, s.state,
                       CASE WHEN s.trial ? pf.feature_code THEN (s.trial->>pf.feature_code)::numeric
                            WHEN pf.limit_value IS NULL AND pf.limit_per_unit IS NULL THEN NULL
                            ELSE COALESCE(pf.limit_value, 0) + COALESCE(pf.limit_per_unit, 0) * s.quantity END AS limit_value,
                       CASE WHEN s.trial ? pf.feature_code THEN 'block' ELSE pf.overage END AS overage
                FROM source s JOIN commerce.plan_feature pf ON pf.plan_id = s.plan_id
            ), dropped AS (
                DELETE FROM commerce.entitlement e USING source s
                WHERE e.product = s.product AND NOT EXISTS (SELECT 1 FROM wanted w WHERE w.feature_code = e.feature_code) RETURNING 1
            ), changed AS (
                INSERT INTO commerce.entitlement AS e (tenant_id, feature_code, product, subscription_id, lifecycle_state, enabled, limit_value, overage)
                SELECT $1, feature_code, product, subscription_id, state, true, limit_value, overage FROM wanted
                ON CONFLICT (tenant_id, feature_code) DO UPDATE SET subscription_id = EXCLUDED.subscription_id, lifecycle_state = EXCLUDED.lifecycle_state, enabled = true,
                    limit_value = EXCLUDED.limit_value, overage = EXCLUDED.overage, computed_at = now(), version = e.version + 1
                WHERE (e.subscription_id, e.lifecycle_state, e.enabled, e.limit_value, e.overage)
                      IS DISTINCT FROM (EXCLUDED.subscription_id, EXCLUDED.lifecycle_state, true, EXCLUDED.limit_value, EXCLUDED.overage)
                RETURNING 1
            )
            SELECT (SELECT count(*) FROM dropped) + (SELECT count(*) FROM changed), (SELECT product::text FROM source)
            """, tx.Tenant.Value, subscription);
        string? product = null;
        await using (var reader = await cmd.ExecuteReaderAsync(ct))
        {
            if (await reader.ReadAsync(ct) && reader.GetInt64(0) > 0)
            {
                product = reader.GetString(1);
            }
        }

        if (product is not null)
        {
            await EntitlementEvents.PublishSnapshotAsync(tx, product, ct);
        }
    }
}
