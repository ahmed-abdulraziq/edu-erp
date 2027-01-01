using EduErp.Platform.Data;

namespace EduErp.Sis.Contracts;

public sealed record NewSection(Guid GradeId, string Code, int? Capacity, string? Gender);

/// <summary>شعب ينشئها الاستيراد من ملف الطلاب، والشعبة ملك وحدة الهيكل الأكاديمي.</summary>
public interface ISectionCreator
{
    Task CreateAsync(TenantTransaction tx, Guid academicYearId, IReadOnlyCollection<NewSection> sections, CancellationToken cancellationToken);
}
