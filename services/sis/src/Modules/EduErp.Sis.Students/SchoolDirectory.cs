using EduErp.Platform.Data;
using EduErp.Platform.Security;
using EduErp.Sis.Contracts;

namespace EduErp.Sis.Students;

internal sealed class SchoolDirectory(CoreProfiles core, FieldCipher cipher) : ISchoolDirectory
{
    public Task<IReadOnlyList<SchoolPerson>> PeopleAsync(Guid tenant, Guid? after, CancellationToken cancellationToken) => core.PeopleAsync(tenant, after, cancellationToken);

    public async Task<IReadOnlyList<HealthRow>> HealthAsync(TenantTransaction tx, Guid? student, CancellationToken cancellationToken)
    {
        var rows = new List<HealthRow>();
        foreach (var id in await tx.Command("SELECT student_id FROM student.health_record WHERE $1::uuid IS NULL OR student_id = $1 ORDER BY student_id", Sql.Null(student)).ListAsync(r => r.GetGuid(0), cancellationToken))
        {
            if (await HealthEndpoints.ReadAsync(tx, cipher, tx.Tenant.Value, id, forUpdate: false, cancellationToken) is { } h)
            {
                rows.Add(new HealthRow(id, h.Allergies, h.Conditions, h.Medications, h.TransportSafetyNotes, h.UpdatedAt));
            }
        }

        return rows;
    }
}
