using EduErp.Platform.Data;
using EduErp.Platform.Messaging;

namespace EduErp.Core.Commerce;

/// <summary>
/// <c>EntitlementChanged</c>: لقطة كاملة لصلاحيات المستأجر في منتج، بإصدار يزيد مع كل لقطة.
/// المستهلك يستبدل نسخته كلها، ويتجاهل لقطة أقدم مما طبّقه (كتالوج الأحداث 1.2 و1.3).
/// </summary>
internal static class EntitlementEvents
{
    public static async Task PublishSnapshotAsync(TenantTransaction tx, string product, CancellationToken ct)
    {
        int version;
        await using (var cmd = tx.CreateCommand("""
            INSERT INTO commerce.entitlement_set (tenant_id, product, version) VALUES ($1, $2::identity.product_code, 1)
            ON CONFLICT (tenant_id, product) DO UPDATE SET version = commerce.entitlement_set.version + 1
            RETURNING version
            """))
        {
            cmd.Parameters.AddWithValue(tx.Tenant.Value);
            cmd.Parameters.AddWithValue(product);
            version = (int)(await cmd.ExecuteScalarAsync(ct))!;
        }

        var features = new List<object>();
        string? state = null;
        Guid? subscription = null;
        await using (var cmd = tx.CreateCommand("""
            SELECT feature_code, enabled, trim_scale(limit_value)::text, overage::text, lifecycle_state::text, subscription_id
            FROM commerce.entitlement WHERE product = $1::identity.product_code ORDER BY feature_code
            """))
        {
            cmd.Parameters.AddWithValue(product);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                features.Add(new
                {
                    feature_code = reader.GetString(0),
                    enabled = reader.GetBoolean(1),
                    limit_value = reader.IsDBNull(2) ? null : reader.GetString(2),
                    overage = reader.IsDBNull(3) ? null : reader.GetString(3),
                });
                state = reader.GetString(4);
                subscription = reader.GetGuid(5);
            }
        }

        if (state is null)
        {
            return; // لا صلاحيات لهذا المنتج؛ لقطة فارغة بلا اشتراك لا يصفها العقد
        }

        await Outbox.AddAsync(tx, new OutboxEvent("entitlement", "EntitlementChanged", 1, "EntitlementSet", $"{tx.Tenant}:{product}", version, new
        {
            product,
            lifecycle_state = state,
            source_subscription_id = subscription,
            features,
        }), ct);
    }
}
