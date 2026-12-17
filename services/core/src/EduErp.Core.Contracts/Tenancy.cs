using EduErp.Platform;

namespace EduErp.Core.Contracts;

/// <summary>حالة المستأجر كما تراها الهوية عند إصدار الرمز.</summary>
public sealed record TenantSummary(TenantId Id, string Status, string ShortCode);

/// <summary>تقدمه وحدة المستأجرين.</summary>
public interface ITenantDirectory
{
    Task<TenantSummary?> FindAsync(TenantId tenant, CancellationToken cancellationToken = default);
}
