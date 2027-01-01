using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Data;

namespace EduErp.Core.Tenancy;

internal sealed class TenantDirectory(TenantDataSource db) : ITenantDirectory
{
    public async Task<TenantSummary?> FindAsync(TenantId tenant, CancellationToken cancellationToken = default)
    {
        await using var tx = await db.BeginWithoutTenantAsync(cancellationToken);
        await using var cmd = tx.CreateCommand("""
            SELECT t.status::text, o.short_code FROM org.tenant t
            JOIN org.organization o ON o.id = t.organization_id WHERE t.id = $1
            """);
        cmd.Parameters.AddWithValue(tenant.Value);
        await using var reader = await cmd.ExecuteReaderAsync(cancellationToken);
        return await reader.ReadAsync(cancellationToken)
            ? new TenantSummary(tenant, reader.GetString(0), reader.GetString(1))
            : null;
    }
}
