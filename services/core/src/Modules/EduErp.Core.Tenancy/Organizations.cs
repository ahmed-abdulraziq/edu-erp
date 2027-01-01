using System.Text.Json;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;

namespace EduErp.Core.Tenancy;

/// <summary>المؤسسة كما تراها المنتجات: كل تغيير فيها أو في فروعها حدث واحد بحالتها كلها.</summary>
internal static class Organizations
{
    public static async Task PublishAsync(TenantTransaction tx, CancellationToken ct)
    {
        var (id, version, data) = (await tx.Command("""
            SELECT o.id, o.version, jsonb_build_object('organization_id', o.id, 'kind', o.kind, 'name', o.name, 'country_code', o.country_code, 'timezone', o.timezone,
                       'default_locale', o.default_locale, 'calendar', o.calendar, 'status', o.status,
                       'campuses', coalesce((SELECT jsonb_agg(jsonb_build_object('id', u.id, 'code', u.code, 'name', u.name) ORDER BY u.created_at, u.id)
                                             FROM org.org_unit u WHERE u.kind = 'campus' AND u.status = 'active'), '[]'))::text
            FROM org.tenant t JOIN org.organization o ON o.id = t.organization_id WHERE t.id = platform.current_tenant()
            """).ListAsync(r => (r.GetGuid(0), r.GetInt32(1), r.GetString(2)), ct))[0];
        using var payload = JsonDocument.Parse(data);
        await Outbox.AddAsync(tx, new OutboxEvent("organization", "OrganizationUpdated", 1, "Organization", id.ToString(), version, payload.RootElement), ct);
    }
}
