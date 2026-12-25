using EduErp.Platform.Auth;
using EduErp.Platform.Data;

namespace EduErp.Core.Commerce;

/// <summary>النواة تخدم كل المنتجات، وكل منتج يمر بمراحله وحده: فدعوة موظف أو تعديل دور متاح ما دام منتج واحد يعمل.</summary>
internal sealed class SubscriptionStates : ISubscriptionStates
{
    public async Task<string?> CurrentAsync(TenantTransaction tx, CancellationToken cancellationToken)
    {
        await using var cmd = tx.CreateCommand("SELECT lifecycle_state::text FROM commerce.entitlement ORDER BY lifecycle_state LIMIT 1"); // مرتبة من التجربة إلى الإنهاء
        return await cmd.ExecuteScalarAsync(cancellationToken) as string;
    }
}
