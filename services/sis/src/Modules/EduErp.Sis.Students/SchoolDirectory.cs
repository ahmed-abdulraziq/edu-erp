using EduErp.Platform.Data;
using EduErp.Platform.Security;
using EduErp.Sis.Contracts;

namespace EduErp.Sis.Students;

internal sealed class SchoolDirectory(CoreProfiles core, FieldCipher cipher) : ISchoolDirectory
{
    public Task<IReadOnlyList<SchoolPerson>> PeopleAsync(Guid tenant, Guid? after, CancellationToken cancellationToken) => core.PeopleAsync(tenant, after, cancellationToken);

    public async Task<IReadOnlyList<HealthRow>> HealthAsync(TenantTransaction tx, CancellationToken cancellationToken)
    {
        var rows = new List<HealthRow>();
        foreach (var student in await tx.Command("SELECT student_id FROM student.health_record ORDER BY student_id").ListAsync(r => r.GetGuid(0), cancellationToken))
        {
            if (await HealthEndpoints.ReadAsync(tx, cipher, tx.Tenant.Value, student, forUpdate: false, cancellationToken) is { } h)
            {
                rows.Add(new HealthRow(student, h.Allergies, h.Conditions, h.Medications, h.TransportSafetyNotes, h.UpdatedAt));
            }
        }

        return rows;
    }
}
