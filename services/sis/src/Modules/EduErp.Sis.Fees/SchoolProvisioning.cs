using EduErp.Platform.Data;
using EduErp.Platform.Messaging;

namespace EduErp.Sis.Fees;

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
        ArgumentNullException.ThrowIfNull(tx);
        await using var cmd = tx.CreateCommand("INSERT INTO fees.settings (tenant_id, currency) VALUES ($1, 'SAR') ON CONFLICT (tenant_id) DO NOTHING");
        cmd.Parameters.AddWithValue(tx.Tenant.Value);
        await cmd.ExecuteNonQueryAsync(cancellationToken);
    }
}
