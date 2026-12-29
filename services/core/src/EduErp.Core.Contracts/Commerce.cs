using EduErp.Platform;
using EduErp.Platform.Data;

namespace EduErp.Core.Contracts;

/// <summary>تقدمه وحدة الاشتراكات: الميزات المفعّلة الآن لمستأجر.</summary>
public interface IEntitlementReader
{
    Task<IReadOnlyList<string>> EnabledFeaturesAsync(TenantId tenant, CancellationToken cancellationToken = default);
}

/// <summary>اشتراك مدرسة يغطيها عقد مجموعتها. تقدمه وحدة الاشتراكات، وتستدعيه وحدة المستأجرين في معاملة الفك نفسها.</summary>
public interface IGroupCoverage
{
    /// <summary>المدرسة تغادر: لها من اليوم اشتراك باسمها يعمل مدة السماح. false: لم يكن العقد يغطيها.</summary>
    Task<bool> LeaveAsync(TenantTransaction transaction, Guid? by, CancellationToken cancellationToken = default);
}
