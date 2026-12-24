using EduErp.Platform.Auth;
using EduErp.Platform.Data;

namespace EduErp.Sis.Documents;

/// <summary>من يصل إلى وثائق طالب: موظف في نطاق فروعه، أو ولي أمره اليوم.</summary>
internal static class Reach
{
    /// <summary>فارغ: المدرسة كلها.</summary>
    public static Guid[]? Campuses(CurrentUser user, string permission) => user.ScopeOf(permission) is { WholeTenant: false } scope ? [.. scope.Units] : null;

    public static async Task<bool> StudentAsync(TenantTransaction tx, CurrentUser user, string permission, Guid student, CancellationToken ct) => (await tx.Command("""
        SELECT 1 FROM student.student s WHERE s.id = $1 AND ($2::uuid[] IS NULL OR EXISTS (
            SELECT 1 FROM student.enrollment e JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id WHERE e.tenant_id = s.tenant_id AND e.student_id = s.id AND p.campus_unit_id = ANY($2)))
        """, student, Sql.Null(Campuses(user, permission))).ListAsync(r => r.GetInt32(0), ct)).Count == 1;

    public static async Task<bool> ChildAsync(TenantTransaction tx, CurrentUser user, Guid student, CancellationToken ct) => (await tx.Command("""
        SELECT 1 FROM student.guardian_link g WHERE g.student_id = $1 AND g.guardian_profile_id = $2
          AND g.valid_from <= (now() AT TIME ZONE 'Asia/Riyadh')::date AND (g.valid_to IS NULL OR g.valid_to > (now() AT TIME ZONE 'Asia/Riyadh')::date) LIMIT 1
        """, student, user.ProfileId!.Value).ListAsync(r => r.GetInt32(0), ct)).Count == 1;
}
