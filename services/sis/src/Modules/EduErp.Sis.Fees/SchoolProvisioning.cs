using EduErp.Platform.Data;
using EduErp.Platform.Messaging;

namespace EduErp.Sis.Fees;

internal sealed record OrganizationKind(string? Kind);

/// <summary>
/// مدرسة جديدة في النواة: إعدادات رسوم افتراضية عندنا (الريال، وحد الخصومات 30%، والإصدار قبل الاستحقاق بـ 14 يومًا).
/// لا تُغيَّر إعدادات موجودة: تحديث بيانات المؤسسة لاحقًا لا يمس ما ضبطته المدرسة.
/// </summary>
internal sealed class SchoolProvisioning : IEventSubscriber
{
    public string Publisher => "core";

    public string RoutingKey => "organization.OrganizationUpdated.v1";

    public async Task HandleAsync(EventEnvelope envelope, TenantTransaction tx, CancellationToken cancellationToken)
    {
        ArgumentNullException.ThrowIfNull(envelope);
        ArgumentNullException.ThrowIfNull(tx);
        if (envelope.DataAs<OrganizationKind>().Kind != "school")
        {
            return; // مجموعة مدارس: لا رسوم على أحد فيها
        }

        await using var cmd = tx.CreateCommand("INSERT INTO fees.settings (tenant_id, currency) VALUES ($1, 'SAR') ON CONFLICT (tenant_id) DO NOTHING");
        cmd.Parameters.AddWithValue(tx.Tenant.Value);
        await cmd.ExecuteNonQueryAsync(cancellationToken);
    }
}
