using EduErp.Platform.Auth;
using EduErp.Platform.Data;

namespace EduErp.Sis.Reference;

/// <summary>مرحلة الاشتراك من آخر لقطة صلاحيات وصلت من النواة.</summary>
internal sealed class SubscriptionStates : ISubscriptionStates
{
    public async Task<string?> CurrentAsync(TenantTransaction tx, CancellationToken cancellationToken)
    {
        await using var cmd = tx.CreateCommand("SELECT lifecycle_state FROM ref.entitlement LIMIT 1");
        return await cmd.ExecuteScalarAsync(cancellationToken) as string;
    }
}
