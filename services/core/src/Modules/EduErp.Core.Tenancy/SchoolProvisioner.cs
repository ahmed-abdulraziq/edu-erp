using System.Text.Json;
using EduErp.Core.Contracts;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;
using NpgsqlTypes;

namespace EduErp.Core.Tenancy;

/// <summary>مدرسة جديدة: من لوحتنا أو من صفحة التسجيل، بالخطوات نفسها.</summary>
internal sealed class SchoolProvisioner : ISchoolProvisioner
{
    public async Task<ProvisionedSchool?> CreateAsync(TenantTransaction transaction, NewSchool school, CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(transaction);
        ArgumentNullException.ThrowIfNull(school);
        var organizationId = Guid.CreateVersion7();
        await using (var cmd = transaction.CreateCommand("""
            INSERT INTO org.organization (id, kind, name, short_code, country_code, timezone, default_locale, calendar)
            VALUES ($1, 'school', $2, $3, 'SA', $4, 'ar', 'gregorian') ON CONFLICT (short_code) DO NOTHING
            """))
        {
            cmd.Parameters.AddWithValue(organizationId);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, school.Name.ToJson());
            cmd.Parameters.AddWithValue(school.ShortCode);
            cmd.Parameters.AddWithValue(school.Timezone);
            if (await cmd.ExecuteNonQueryAsync(cancellationToken) == 0)
            {
                return null;
            }
        }

        await using (var cmd = transaction.CreateCommand("""
            WITH t AS (
                INSERT INTO org.tenant (id, organization_id, hosting_region, status) VALUES ($1, $2, 'sa', 'active') RETURNING id)
            INSERT INTO org.tenant_policy (tenant_id) SELECT id FROM t
            """))
        {
            cmd.Parameters.AddWithValue(transaction.Tenant.Value);
            cmd.Parameters.AddWithValue(organizationId);
            await cmd.ExecuteNonQueryAsync(cancellationToken);
        }

        var campuses = new List<(Guid, string)>();
        foreach (var campus in school.Campuses)
        {
            var id = Guid.CreateVersion7();
            await using var cmd = transaction.CreateCommand("INSERT INTO org.org_unit (id, tenant_id, kind, name, code) VALUES ($1, $2, 'campus', $3, $4)");
            cmd.Parameters.AddWithValue(id);
            cmd.Parameters.AddWithValue(transaction.Tenant.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, campus.Name.ToJson());
            cmd.Parameters.AddWithValue(campus.Code);
            await cmd.ExecuteNonQueryAsync(cancellationToken);
            campuses.Add((id, campus.Code));
        }

        // المنتجات تجهّز المدرسة عندها من هذين الحدثين (إدارة الطلاب: نسختها المرجعية وإعدادات الرسوم)
        await Outbox.AddAsync(transaction, new OutboxEvent("organization", "OrganizationUpdated", 1, "Organization", organizationId.ToString(), 1, new
        {
            organization_id = organizationId,
            kind = "school",
            name = JsonDocument.Parse(school.Name.ToJson()).RootElement,
            country_code = "SA",
            timezone = school.Timezone,
            default_locale = "ar",
            calendar = "gregorian",
            status = "active",
        }), cancellationToken);
        await Outbox.AddAsync(transaction, new OutboxEvent("tenant-policy", "TenantPolicyChanged", 1, "TenantPolicy", transaction.Tenant.ToString(), 1, new { student_login_min_grade = 4 }), cancellationToken);
        return new ProvisionedSchool(organizationId, campuses);
    }
}
