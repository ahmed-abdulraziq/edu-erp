using EduErp.Platform;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Http;

namespace EduErp.Sis.Contracts;

/// <summary>ولي أمر بجواله: من له ملف في المدرسة بالجوال نفسه يُربط به، فيُعرف الإخوة.</summary>
public sealed record NewGuardian(LocalizedText Name, string Phone, string? Email, string Relationship, bool IsPayer, bool IsPrimary);

/// <summary>CampusId لمن لا شعبة له؛ ومن له شعبة ففرعه فرعها.</summary>
public sealed record NewStudent(
    LocalizedText LegalName, DateOnly? BirthDate, string? Gender, string? Nationality, string? IdType, string? IdNumber, string? Address,
    Guid GradeId, Guid? SectionId, IReadOnlyList<NewGuardian> Guardians, Guid? CampusId = null);

public sealed record RegisteredStudent(Guid Id, string Number, Guid EnrollmentId, Guid AcademicYearId);

public sealed record KnownChild(Guid StudentId, LocalizedText Name, LocalizedText? Grade);

/// <summary>ولي أمر له ملف في هذه المدرسة، وأبناؤه المسجلون فيها.</summary>
public sealed record KnownGuardian(Guid ProfileId, IReadOnlyList<KnownChild> Children);

/// <summary>تسجيل طالب في العام المفتوح، تقدمه وحدة الطلاب بقواعد شاشة «إضافة طالب» نفسها، وتستدعيه وحدة القبول لتحويل المقبول.</summary>
public interface IStudentRegistration
{
    /// <summary>أخطاء البيانات بحقولها، وأسماء الحقول كما في إضافة طالب.</summary>
    IReadOnlyDictionary<string, string[]> Validate(NewStudent student);

    /// <summary>
    /// ينشئ الطالب وأولياء أمره وتسجيله. <paramref name="within"/> يُنفَّذ في معاملة التسجيل نفسها، فإما حُفظا معًا أو لم يُحفظ شيء.
    /// والمفتاح نفسه لا ينشئ ملفين في النواة وإن أُعيد الطلب.
    /// </summary>
    Task<(RegisteredStudent? Student, IResult? Refused)> RegisterAsync(
        NewStudent student, CurrentUser user, string idempotencyKey, Func<TenantTransaction, RegisteredStudent, Task> within, CancellationToken cancellationToken);

    /// <summary>من صاحب هذا الجوال في المدرسة؟ يسأل النواة ولا ينشئ شيئًا.</summary>
    Task<KnownGuardian?> FindGuardianAsync(TenantId tenant, LocalizedText name, string phone, CancellationToken cancellationToken);
}

/// <summary>رسالة نصية لمن لا حساب له (متقدم للقبول). تقدمه وحدة الطلاب عبر النواة، وقوالبها للقبول وحده.</summary>
public interface IApplicantMessenger
{
    Task SendAsync(Guid tenant, string phone, string locale, string templateCode, IReadOnlyDictionary<string, string> variables, Uri? link, string idempotencyKey, CancellationToken cancellationToken);
}
