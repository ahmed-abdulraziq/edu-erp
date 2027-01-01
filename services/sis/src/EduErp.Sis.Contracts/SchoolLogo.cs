using EduErp.Platform.Data;

namespace EduErp.Sis.Contracts;

/// <summary>شعار المدرسة كما في وثائقها، تقدمه وحدة الوثائق.</summary>
public interface ISchoolLogo
{
    Task<FileLink?> LinkAsync(TenantTransaction tx, CancellationToken cancellationToken);
}
