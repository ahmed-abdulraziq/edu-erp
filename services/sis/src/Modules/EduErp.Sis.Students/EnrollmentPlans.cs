using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using NpgsqlTypes;

namespace EduErp.Sis.Students;

internal sealed class EnrollmentPlans : IEnrollmentPlans
{
    public async Task SetPlanAsync(TenantTransaction tx, IReadOnlyCollection<Guid> enrollmentIds, Guid? installmentPlanId, CancellationToken cancellationToken)
    {
        await using var cmd = tx.CreateCommand("""
            UPDATE student.enrollment SET installment_plan_id = $2 WHERE id = ANY($1) AND installment_plan_id IS DISTINCT FROM $2
            """);
        cmd.Parameters.AddWithValue(enrollmentIds.ToArray());
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)installmentPlanId ?? DBNull.Value);
        await cmd.ExecuteNonQueryAsync(cancellationToken);
    }
}
