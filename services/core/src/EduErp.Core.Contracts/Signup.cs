using EduErp.Platform;
using EduErp.Platform.Data;

namespace EduErp.Core.Contracts;

/// <summary>فرع في مدرسة جديدة. الرمز فريد داخلها.</summary>
public sealed record NewCampus(string Code, LocalizedText Name);

public sealed record NewSchool(LocalizedText Name, string ShortCode, string Timezone, IReadOnlyList<NewCampus> Campuses);

public sealed record ProvisionedSchool(Guid OrganizationId, IReadOnlyList<(Guid Id, string Code)> Campuses);

/// <summary>تقدمه وحدة المستأجرين: مؤسسة ومستأجر وفروع وأحداثها، في معاملة المستدعي وبمستأجرها.</summary>
public interface ISchoolProvisioner
{
    /// <returns>فارغ: الرمز المختصر محجوز.</returns>
    Task<ProvisionedSchool?> CreateAsync(TenantTransaction transaction, NewSchool school, CancellationToken cancellationToken = default);
}

/// <summary>Reason: manual_trial بدأها فريقنا، وself_trial بدأتها المدرسة. Registration السجل التجاري لمن سجّل بنفسه: تجربة واحدة لكل سجل.</summary>
public sealed record NewTrial(string Plan, int Students, string Reason, Guid? By, string? Registration = null);

/// <summary>Refusal فارغ إن بدأت. وإلا: already_subscribed، أو registration_used، أو unknown_plan، أو not_found.</summary>
public sealed record TrialOutcome(string? Refusal, Guid Subscription = default, DateOnly EndsOn = default, int StudentLimit = 0);

/// <summary>تقدمه وحدة الاشتراكات: تجربة ثلاثين يومًا للمستأجر الذي في المعاملة.</summary>
public interface ITrialStarter
{
    /// <summary>مدة تجربة هذه الخطة وحد طلابها، كما تُعرض قبل التسجيل.</summary>
    Task<(int Days, int Students)> TermsAsync(DataTransaction transaction, string plan, CancellationToken cancellationToken = default);

    Task<TrialOutcome> StartAsync(TenantTransaction transaction, NewTrial trial, CancellationToken cancellationToken = default);
}
