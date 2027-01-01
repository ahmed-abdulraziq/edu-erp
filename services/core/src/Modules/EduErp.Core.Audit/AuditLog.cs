using System.Diagnostics;
using System.Net;
using System.Text.Json;
using EduErp.Core.Contracts;
using EduErp.Platform.Data;
using NpgsqlTypes;

namespace EduErp.Core.Audit;

internal sealed class AuditLog(TenantDataSource db) : IAuditLog
{
    public async Task WriteAsync(AuditEntry entry, CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(entry);
        await using var tx = await db.BeginWithoutTenantAsync(cancellationToken);
        await using var cmd = tx.CreateCommand("""
            INSERT INTO audit.event (product, category, action, outcome, actor_person_id, actor_profile_id,
                                     acting_tenant_id, data_tenant_id, resource_type, resource_id, ip_address, trace_id, details)
            VALUES ('core', $1, $2, $3, $4, $5, $6, $6, $7, $8, $9, $10, $11)
            """);
        cmd.Parameters.AddWithValue(entry.Category);
        cmd.Parameters.AddWithValue(entry.Action);
        cmd.Parameters.AddWithValue(entry.Outcome);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)entry.ActorPersonId ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)entry.ActorProfileId ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)entry.Tenant?.Value ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)entry.ResourceType ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)entry.ResourceId ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Inet,
            IPAddress.TryParse(entry.IpAddress, out var ip) ? ip : DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)Activity.Current?.TraceId.ToString() ?? DBNull.Value);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, JsonSerializer.Serialize(entry.Details ?? new Dictionary<string, string>()));
        await cmd.ExecuteNonQueryAsync(cancellationToken);
        await tx.CommitAsync(cancellationToken);
    }
}
