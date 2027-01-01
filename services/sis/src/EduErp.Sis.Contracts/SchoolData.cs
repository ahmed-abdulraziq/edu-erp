using EduErp.Platform.Data;

namespace EduErp.Sis.Contracts;

/// <summary>شخص له ملف في المدرسة، بوسائل الوصول إليه كما هي عند النواة.</summary>
public sealed record SchoolPerson(
    Guid ProfileId, Guid PersonId, string Kind, string Status, string? NameAr, string? NameEn, string? Phone, string? Email, string? Username, string Roles, DateTimeOffset CreatedAt);

/// <summary>السجل الصحي مفكوك التشفير، لصاحب بياناته وحده.</summary>
public sealed record HealthRow(Guid StudentId, string? Allergies, string? Conditions, string? Medications, string? TransportSafetyNotes, DateTimeOffset? UpdatedAt);

/// <summary>ما لا يُقرأ من الجداول مباشرة عند تصدير المدرسة. تقدمه وحدة الطلاب: عندها مفتاح الصحة، وهي التي تتصل بالنواة.</summary>
public interface ISchoolDirectory
{
    /// <summary>صفحة تلي <paramref name="after"/>. فارغة: انتهوا.</summary>
    Task<IReadOnlyList<SchoolPerson>> PeopleAsync(Guid tenant, Guid? after, CancellationToken cancellationToken);

    /// <summary>كل السجلات، أو سجل طالب واحد.</summary>
    Task<IReadOnlyList<HealthRow>> HealthAsync(TenantTransaction tx, Guid? student, CancellationToken cancellationToken);
}
