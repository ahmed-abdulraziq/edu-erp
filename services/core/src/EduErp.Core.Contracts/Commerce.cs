using EduErp.Platform;

namespace EduErp.Core.Contracts;

/// <summary>تقدمه وحدة الاشتراكات: الميزات المفعّلة الآن لمستأجر.</summary>
public interface IEntitlementReader
{
    Task<IReadOnlyList<string>> EnabledFeaturesAsync(TenantId tenant, CancellationToken cancellationToken = default);
}
