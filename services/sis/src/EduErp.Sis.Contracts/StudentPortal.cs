using EduErp.Platform;
using EduErp.Platform.Data;

namespace EduErp.Sis.Contracts;

/// <summary>الطالب الداخل إلى بوابته، وتسكينه في العام المفتوح.</summary>
public sealed record PortalStudent(
    Guid Id, string StudentNumber, LocalizedText Name, string Gender, Guid? GradeId, LocalizedText? Grade, Guid? SectionId, string? SectionCode, Guid? CampusUnitId);

/// <summary>
/// باب بوابة الطالب، تقدمه وحدة الطلاب. كل وحدة تعرض للطالب شيئًا تسأله أولًا، ولا تأخذ من الطلب معرّف طالب.
/// </summary>
public interface IStudentPortal
{
    /// <summary>فارغ: ليس لصاحب هذا الملف دخول الآن (لا موافقة، أو أُوقف، أو غادر المدرسة، أو صفه قبل صف البداية).</summary>
    Task<PortalStudent?> FindAsync(TenantTransaction tx, Guid profileId, CancellationToken cancellationToken);
}
