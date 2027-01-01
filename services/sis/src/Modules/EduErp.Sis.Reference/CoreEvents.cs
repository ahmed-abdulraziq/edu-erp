using System.Globalization;
using System.Text.Json;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;
using NpgsqlTypes;

namespace EduErp.Sis.Reference;

internal sealed record CampusData(Guid Id, string Code, JsonElement Name);

internal sealed record OrganizationData(Guid OrganizationId, string Kind, JsonElement Name, string Timezone, string Calendar, string Status, IReadOnlyList<CampusData>? Campuses);

internal sealed record TenantPolicyData(int? StudentLoginMinGrade);

internal sealed record EntitlementFeature(string FeatureCode, bool Enabled, string? LimitValue, string? Overage);

internal sealed record EntitlementData(string Product, string LifecycleState, IReadOnlyList<EntitlementFeature> Features);

/// <summary>
/// النسخ المرجعية من أحداث النواة. كل نسخة تحمل إصدار مالكها، ولا يُطبَّق حدث أقدم مما طُبّق
/// (التسليم مرة على الأقل وبلا ترتيب عام: كتالوج الأحداث 1.3).
/// </summary>
internal sealed class OrganizationUpdatedSubscriber : IEventSubscriber
{
    public string Publisher => "core";

    public string RoutingKey => "organization.OrganizationUpdated.v1";

    public async Task HandleAsync(EventEnvelope envelope, TenantTransaction tx, CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(envelope);
        ArgumentNullException.ThrowIfNull(tx);
        var data = envelope.DataAs<OrganizationData>();
        if (data.OrganizationId == Guid.Empty || data.Kind is null || data.Timezone is null || data.Calendar is null || data.Name.ValueKind != JsonValueKind.Object)
        {
            throw new EventRejectedException("OrganizationUpdated: required data is missing.");
        }

        await using var cmd = tx.CreateCommand("""
            INSERT INTO ref.organization (tenant_id, organization_id, name, timezone, calendar, version, kind)
            VALUES ($1, $2, $3, $4, $5, $6, $7)
            ON CONFLICT (tenant_id) DO UPDATE
                SET organization_id = EXCLUDED.organization_id, name = EXCLUDED.name, timezone = EXCLUDED.timezone,
                    calendar = EXCLUDED.calendar, version = EXCLUDED.version, kind = EXCLUDED.kind
                WHERE ref.organization.version < EXCLUDED.version
            """);
        cmd.Parameters.AddWithValue(tx.Tenant.Value);
        cmd.Parameters.AddWithValue(data.OrganizationId);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Jsonb, data.Name.GetRawText());
        cmd.Parameters.AddWithValue(data.Timezone);
        cmd.Parameters.AddWithValue(data.Calendar);
        cmd.Parameters.AddWithValue(envelope.Aggregate.Version);
        cmd.Parameters.AddWithValue(data.Kind);
        if (await cmd.ExecuteNonQueryAsync(cancellationToken) == 0 || data.Campuses is not { } campuses)
        {
            return;
        }

        await tx.Command("DELETE FROM ref.campus WHERE id <> ALL($1)", campuses.Select(c => c.Id).ToArray()).RunAsync(cancellationToken);
        foreach (var (campus, order) in campuses.Select((c, i) => (c, (short)i)))
        {
            await tx.Command("""
                INSERT INTO ref.campus (tenant_id, id, code, name, sort_order) VALUES ($1, $2, $3, $4, $5)
                ON CONFLICT (tenant_id, id) DO UPDATE SET code = EXCLUDED.code, name = EXCLUDED.name, sort_order = EXCLUDED.sort_order
                """, tx.Tenant.Value, campus.Id, campus.Code, Sql.Json(campus.Name.GetRawText()), order).RunAsync(cancellationToken);
        }
    }
}

internal sealed class TenantPolicyChangedSubscriber : IEventSubscriber
{
    public string Publisher => "core";

    public string RoutingKey => "tenant-policy.TenantPolicyChanged.v1";

    public async Task HandleAsync(EventEnvelope envelope, TenantTransaction tx, CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(envelope);
        ArgumentNullException.ThrowIfNull(tx);
        var grade = envelope.DataAs<TenantPolicyData>().StudentLoginMinGrade
            ?? throw new EventRejectedException("TenantPolicyChanged: student_login_min_grade is missing.");

        await using var cmd = tx.CreateCommand("""
            INSERT INTO ref.tenant_policy (tenant_id, student_login_min_grade, version) VALUES ($1, $2, $3)
            ON CONFLICT (tenant_id) DO UPDATE
                SET student_login_min_grade = EXCLUDED.student_login_min_grade, version = EXCLUDED.version
                WHERE ref.tenant_policy.version < EXCLUDED.version
            """);
        cmd.Parameters.AddWithValue(tx.Tenant.Value);
        cmd.Parameters.AddWithValue((short)grade);
        cmd.Parameters.AddWithValue(envelope.Aggregate.Version);
        await cmd.ExecuteNonQueryAsync(cancellationToken);
    }
}

/// <summary>لقطة كاملة: تستبدل نسخة المستأجر كلها، إلا إن كانت أقدم مما طُبّق. ولقطة منتج آخر لا تخص إدارة الطلاب.</summary>
internal sealed class EntitlementChangedSubscriber : IEventSubscriber
{
    public string Publisher => "core";

    public string RoutingKey => "entitlement.EntitlementChanged.v1";

    public async Task HandleAsync(EventEnvelope envelope, TenantTransaction tx, CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(envelope);
        ArgumentNullException.ThrowIfNull(tx);
        var data = envelope.DataAs<EntitlementData>();
        if (data.Product is null || data.LifecycleState is null || data.Features is null)
        {
            throw new EventRejectedException("EntitlementChanged: required data is missing.");
        }

        if (data.Product != "sis")
        {
            return;
        }

        await using (var current = tx.CreateCommand("SELECT max(set_version) FROM ref.entitlement"))
        {
            if (await current.ExecuteScalarAsync(cancellationToken) is int applied && applied >= envelope.Aggregate.Version)
            {
                return;
            }
        }

        await using (var clear = tx.CreateCommand("DELETE FROM ref.entitlement"))
        {
            await clear.ExecuteNonQueryAsync(cancellationToken);
        }

        foreach (var feature in data.Features)
        {
            await using var insert = tx.CreateCommand("""
                INSERT INTO ref.entitlement (tenant_id, feature_code, lifecycle_state, enabled, limit_value, overage, set_version)
                VALUES ($1, $2, $3, $4, $5, $6, $7)
                """);
            insert.Parameters.AddWithValue(tx.Tenant.Value);
            insert.Parameters.AddWithValue(feature.FeatureCode ?? throw new EventRejectedException("EntitlementChanged: feature_code is missing."));
            insert.Parameters.AddWithValue(data.LifecycleState);
            insert.Parameters.AddWithValue(feature.Enabled);
            insert.Parameters.AddWithValue(NpgsqlDbType.Numeric, feature.LimitValue is { } l
                ? decimal.Parse(l, NumberStyles.Number, CultureInfo.InvariantCulture) : DBNull.Value);
            insert.Parameters.AddWithValue(NpgsqlDbType.Text, (object?)feature.Overage ?? DBNull.Value);
            insert.Parameters.AddWithValue(envelope.Aggregate.Version);
            await insert.ExecuteNonQueryAsync(cancellationToken);
        }

        await TrialAsync(data.LifecycleState, tx, cancellationToken);
    }

    /// <summary>
    /// أول لقطة تجربة تعلّم المدرسة، وأول لقطة نشاط بعدها تحذف مستندات التجربة في المعاملة نفسها: لا لحظة تكون فيها المدرسة مشتركة ومستند تجريبي قائم.
    /// آخر ما في المعاملة: قيم الجلسة التي يحتاجها الحذف تبقى إلى نهايتها.
    /// </summary>
    private static async Task TrialAsync(string state, TenantTransaction tx, CancellationToken ct)
    {
        if (state is not ("trial" or "active"))
        {
            return;
        }

        await using var cmd = tx.CreateCommand(state == "trial" ? "INSERT INTO lifecycle.trial (tenant_id) VALUES ($1) ON CONFLICT DO NOTHING" : "SELECT lifecycle.clear_trial($1)");
        cmd.Parameters.AddWithValue(tx.Tenant.Value);
        await cmd.ExecuteNonQueryAsync(ct);
    }
}
