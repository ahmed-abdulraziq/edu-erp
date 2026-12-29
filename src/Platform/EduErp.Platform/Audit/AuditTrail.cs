using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Platform.Messaging;

namespace EduErp.Platform.Audit;

/// <summary>
/// سطر تدقيق من منتج غير النواة (الوصول لبيانات صحية أو مالية)، يُرسل إلى سجل النواة حدثًا
/// <c>audit.DataAccessed.v1</c>. يُكتب في الـ Outbox داخل معاملة القراءة نفسها: لا قراءة تُلتزم بلا سطرها،
/// ولا يضيع السطر إن كانت النواة متوقفة. يحمل معرّفات لا بيانات شخصية، ولا عنوان IP.
/// </summary>
public sealed record DataAccessed(
    string Category, string Action, string Outcome, Guid? ActorPersonId, Guid? ActorProfileId,
    string ResourceType, string ResourceId, DateTimeOffset OccurredAt, Guid? ActingTenantId = null);

public static class AuditTrail
{
    public const string RoutingGroup = "audit";
    public const string EventType = "DataAccessed";

    /// <summary>category: data_access أو security أو admin أو billing (كما في audit.event).</summary>
    public static Task RecordAsync(
        TenantTransaction tx, CurrentUser user, string category, string action, string resourceType, string resourceId,
        string outcome = "success", CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(user);
        var entry = new DataAccessed(category, action, outcome, user.PersonId, user.ProfileId, resourceType, resourceId, DateTimeOffset.UtcNow, user.ActingTenant?.Value);
        return Outbox.AddAsync(tx, new OutboxEvent(RoutingGroup, EventType, 1, "AuditEntry", Guid.CreateVersion7().ToString(), 1, entry), cancellationToken);
    }

    /// <summary>عمل قامت به الخدمة نفسها في موعده، لا مستخدم (حذف ما انتهت مدته).</summary>
    public static Task RecordSystemAsync(TenantTransaction tx, string category, string action, string resourceType, string resourceId, CancellationToken cancellationToken) =>
        Outbox.AddAsync(tx, new OutboxEvent(RoutingGroup, EventType, 1, "AuditEntry", Guid.CreateVersion7().ToString(), 1,
            new DataAccessed(category, action, "success", null, null, resourceType, resourceId, DateTimeOffset.UtcNow)), cancellationToken);
}
