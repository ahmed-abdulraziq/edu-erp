using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Data;

namespace EduErp.Core.Identity.Admin;

/// <summary>وجهات الرسائل لملفات المدرسة: الموثّق أولًا، ثم الأساسي، ثم الأحدث.</summary>
internal sealed class RecipientDirectory(TenantDataSource db) : IRecipientDirectory
{
    public async Task<IReadOnlyList<MessageRecipient>> FindAsync(TenantId tenant, IReadOnlyCollection<Guid> profileIds, CancellationToken cancellationToken = default)
    {
        await using var tx = await db.BeginAsync(tenant, cancellationToken);
        await using var cmd = tx.CreateCommand("""
            SELECT p.id, p.person_id, pe.preferred_locale, max(c.value) FILTER (WHERE c.kind = 'phone'), max(c.value) FILTER (WHERE c.kind = 'email'), p.status = 'active'
            FROM identity.profile p JOIN identity.person pe ON pe.id = p.person_id
            LEFT JOIN LATERAL (
                SELECT DISTINCT ON (i.kind) i.kind::text AS kind, i.value_normalized::text AS value
                FROM identity.person_identifier i WHERE i.person_id = p.person_id AND i.kind IN ('phone', 'email')
                ORDER BY i.kind, i.verified_at IS NULL, NOT i.is_primary, i.created_at DESC
            ) c ON true
            WHERE p.id = ANY($1) AND p.status IN ('invited', 'active')
            GROUP BY p.id, p.person_id, pe.preferred_locale
            """);
        cmd.Parameters.AddWithValue(profileIds.ToArray());
        await using var reader = await cmd.ExecuteReaderAsync(cancellationToken);
        var recipients = new List<MessageRecipient>();
        while (await reader.ReadAsync(cancellationToken))
        {
            recipients.Add(new MessageRecipient(reader.GetGuid(0), reader.GetGuid(1), reader.GetString(2),
                await reader.IsDBNullAsync(3, cancellationToken) ? null : reader.GetString(3), await reader.IsDBNullAsync(4, cancellationToken) ? null : reader.GetString(4), reader.GetBoolean(5)));
        }

        return recipients;
    }
}
