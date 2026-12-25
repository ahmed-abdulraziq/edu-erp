using EduErp.Platform.Data;
using Microsoft.AspNetCore.Http;

namespace EduErp.Sis.Students;

/// <summary>
/// حد الطلاب في التجربة. القاعدة آخر من يمنع (student.check_limit)، وهذا يسأل قبلها: قبل أن تُنشأ ملفات في النواة، وبالأعداد التي يحتاجها من يقرأ الرفض.
/// </summary>
internal static class StudentLimit
{
    public const string Constraint = "student_limit";
    public const string Code = "trial_student_limit";

    public static async Task<IResult?> RefusalAsync(TenantTransaction tx, int adding, CancellationToken ct)
    {
        var limits = await tx.Command("""
            SELECT e.limit_value::int, (SELECT count(DISTINCT n.student_id)::int FROM student.enrollment n JOIN student.student s ON s.tenant_id = n.tenant_id AND s.id = n.student_id
                                        WHERE n.tenant_id = e.tenant_id AND n.ended_on IS NULL AND s.status = 'enrolled')
            FROM ref.entitlement e WHERE e.feature_code = 'sis.enrolled_students' AND e.overage = 'block' AND e.limit_value IS NOT NULL
            """).ListAsync(r => (Limit: r.GetInt32(0), Enrolled: r.GetInt32(1)), ct);
        return limits is [var l] && l.Enrolled + adding > l.Limit
            ? Results.Problem(statusCode: StatusCodes.Status409Conflict, title: $"The trial takes up to {l.Limit} students; {l.Enrolled} are enrolled and {adding} would be added.",
                extensions: new Dictionary<string, object?> { ["code"] = Code, ["limit"] = l.Limit, ["enrolled"] = l.Enrolled, ["adding"] = adding })
            : null;
    }
}
