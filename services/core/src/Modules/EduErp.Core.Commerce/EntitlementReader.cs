using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Data;

namespace EduErp.Core.Commerce;

internal sealed class EntitlementReader(TenantDataSource db) : IEntitlementReader
{
    /// <summary>الميزات المفعّلة ما دام الاشتراك لم يُعلَّق أو يُنهَ (القراءة فقط تبقيها للعرض).</summary>
    public async Task<IReadOnlyList<string>> EnabledFeaturesAsync(TenantId tenant, CancellationToken cancellationToken = default)
    {
        await using var tx = await db.BeginAsync(tenant, cancellationToken);
        await using var cmd = tx.CreateCommand("""
            SELECT feature_code FROM commerce.entitlement
            WHERE enabled AND lifecycle_state IN ('trial', 'active', 'grace', 'read_only')
            ORDER BY feature_code
            """);
        await using var reader = await cmd.ExecuteReaderAsync(cancellationToken);
        var features = new List<string>();
        while (await reader.ReadAsync(cancellationToken))
        {
            features.Add(reader.GetString(0));
        }

        return features;
    }
}
