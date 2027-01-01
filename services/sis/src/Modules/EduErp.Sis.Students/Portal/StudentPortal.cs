using EduErp.Platform.Data;
using EduErp.Sis.Contracts;

namespace EduErp.Sis.Students.Portal;

/// <summary>الشروط كلها في مكان واحد: حساب نشط بموافقة، وطالب مسجل، وصفه من صف البداية فما بعده.</summary>
internal sealed class StudentPortal : IStudentPortal
{
    public async Task<PortalStudent?> FindAsync(TenantTransaction tx, Guid profileId, CancellationToken cancellationToken) => (await tx.Command("""
        SELECT s.id, s.student_number, s.legal_name::text, s.gender, g.id, g.name::text, c.id, c.code, p.campus_unit_id
        FROM student.student s JOIN student.portal_account a ON a.tenant_id = s.tenant_id AND a.student_id = s.id AND a.status = 'active'
        JOIN student.portal_settings t ON t.tenant_id = s.tenant_id JOIN academic.grade f ON f.tenant_id = s.tenant_id AND f.id = t.from_grade_id
        JOIN student.enrollment e ON e.tenant_id = s.tenant_id AND e.student_id = s.id AND e.ended_on IS NULL
        JOIN academic.academic_year y ON y.tenant_id = e.tenant_id AND y.id = e.academic_year_id AND y.status = 'open'
        JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id AND p.valid_to IS NULL
        JOIN academic.grade g ON g.tenant_id = p.tenant_id AND g.id = p.grade_id AND g.grade_order >= f.grade_order
        LEFT JOIN academic.section c ON c.tenant_id = p.tenant_id AND c.id = p.section_id
        WHERE s.profile_id = $1 AND s.status = 'enrolled'
        """, profileId).ListAsync(r => new PortalStudent(r.GetGuid(0), r.GetString(1), r.Text(2), r.GetString(3), r.GetGuid(4), r.Text(5), r.Value<Guid>(6), r.Str(7), r.Value<Guid>(8)), cancellationToken)).SingleOrDefault();
}
