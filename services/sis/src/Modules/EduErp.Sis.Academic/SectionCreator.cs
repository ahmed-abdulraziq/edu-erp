using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using NpgsqlTypes;

namespace EduErp.Sis.Academic;

internal sealed class SectionCreator : ISectionCreator
{
    public async Task CreateAsync(TenantTransaction tx, Guid academicYearId, IReadOnlyCollection<NewSection> sections, CancellationToken cancellationToken)
    {
        await using var cmd = tx.CreateCommand("""
            INSERT INTO academic.section (id, tenant_id, academic_year_id, grade_id, code, capacity, gender)
            SELECT s.id, $1, $2, s.grade_id, s.code, s.capacity, s.gender
            FROM unnest($3::uuid[], $4::uuid[], $5::text[], $6::smallint[], $7::text[]) AS s (id, grade_id, code, capacity, gender)
            """);
        cmd.Parameters.AddWithValue(tx.Tenant.Value);
        cmd.Parameters.AddWithValue(academicYearId);
        cmd.Parameters.AddWithValue(sections.Select(_ => Guid.CreateVersion7()).ToArray());
        cmd.Parameters.AddWithValue(sections.Select(s => s.GradeId).ToArray());
        cmd.Parameters.AddWithValue(sections.Select(s => s.Code).ToArray());
        cmd.Parameters.Add(new() { Value = sections.Select(s => (short?)s.Capacity).ToArray(), NpgsqlDbType = NpgsqlDbType.Array | NpgsqlDbType.Smallint });
        cmd.Parameters.Add(new() { Value = sections.Select(s => s.Gender).ToArray(), NpgsqlDbType = NpgsqlDbType.Array | NpgsqlDbType.Text });
        await cmd.ExecuteNonQueryAsync(cancellationToken);
    }
}
