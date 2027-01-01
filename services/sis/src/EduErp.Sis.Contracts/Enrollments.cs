using EduErp.Platform.Data;

namespace EduErp.Sis.Contracts;

/// <summary>خطة تقسيط الطالب محفوظة على تسجيله، والتسجيل ملك وحدة الطلاب.</summary>
public interface IEnrollmentPlans
{
    Task SetPlanAsync(TenantTransaction tx, IReadOnlyCollection<Guid> enrollmentIds, Guid? installmentPlanId, CancellationToken cancellationToken);
}
