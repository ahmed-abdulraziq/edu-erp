using EduErp.Platform;

namespace EduErp.Core.Contracts;

/// <summary>سطر تدقيق. لا بيانات شخصية في التفاصيل: معرّفات فقط.</summary>
public sealed record AuditEntry(
    string Category,
    string Action,
    string Outcome,
    Guid? ActorPersonId = null,
    Guid? ActorProfileId = null,
    TenantId? Tenant = null,
    string? ResourceType = null,
    string? ResourceId = null,
    string? IpAddress = null,
    IReadOnlyDictionary<string, string>? Details = null);

/// <summary>تقدمه وحدة التدقيق. الكتابة إلحاق فقط.</summary>
public interface IAuditLog
{
    Task WriteAsync(AuditEntry entry, CancellationToken cancellationToken = default);
}
