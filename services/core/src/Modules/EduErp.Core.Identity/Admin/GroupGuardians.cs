using EduErp.Core.Contracts;
using EduErp.Platform.Data;

namespace EduErp.Core.Identity.Admin;

internal sealed class GroupGuardians : IGroupGuardians
{
    public async Task<int> JoinAsync(TenantTransaction transaction, CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(transaction);
        var people = await transaction.Command("SELECT merged, surviving FROM identity.join_group_guardians()").ListAsync(r => (r.GetGuid(0), r.GetGuid(1)), cancellationToken);
        await IdentityEvents.MergedAsync(transaction, people, cancellationToken);
        return people.Count;
    }
}
