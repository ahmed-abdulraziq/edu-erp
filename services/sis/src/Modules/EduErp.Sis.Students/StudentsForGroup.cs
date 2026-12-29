using EduErp.Platform.Data;
using EduErp.Sis.Contracts;

namespace EduErp.Sis.Students;

/// <summary>أعداد المدرسة لمجموعتها: تقرير أعداد الطلاب نفسه، مجموعًا بالمراحل.</summary>
internal sealed class StudentsForGroup : IStudentNumbers
{
    public async Task<StudentNumbers> ReadAsync(TenantTransaction tx, CancellationToken cancellationToken)
    {
        var report = await StudentReportEndpoints.ReadAsync(tx, null, cancellationToken);
        var stages = await tx.Command("SELECT g.id, t.code, t.name::text, g.grade_order FROM academic.grade g JOIN academic.stage t ON t.tenant_id = g.tenant_id AND t.id = g.stage_id")
            .ListAsync(r => (Grade: r.GetGuid(0), Code: r.GetString(1), Name: r.Text(2), Order: r.GetInt16(3)), cancellationToken);
        var left = (await tx.Command("""
            SELECT count(*)::int FROM student.enrollment e JOIN academic.academic_year y ON y.id = e.academic_year_id AND y.status = 'open'
            WHERE e.end_reason IN ('withdrawn', 'transferred_out') AND e.ended_on BETWEEN date_trunc('month', $1::date)::date AND $1
            """, report.AsOf).ListAsync(r => r.GetInt32(0), cancellationToken))[0];
        var t = report.Totals;
        return new StudentNumbers(report.AsOf, report.Year, t.Sections, t.Capacity, t.Enrolled, t.Male, t.Female, t.Saudi, t.Other, t.Unplaced, t.Withdrawn, t.Transferred, left,
            [.. report.Rows.Join(stages, r => r.GradeId, s => s.Grade, (Row, Stage) => (Row, Stage)).GroupBy(x => x.Stage.Code).Select(g => new StageNumbers(
                g.Key, g.First().Stage.Name, g.Min(x => x.Stage.Order), g.Any(x => x.Row.Capacity is not null) ? g.Sum(x => x.Row.Capacity ?? 0) : null, g.Sum(x => x.Row.Enrolled),
                g.Sum(x => x.Row.Male), g.Sum(x => x.Row.Female), g.Sum(x => x.Row.Saudi), g.Sum(x => x.Row.Other))).OrderBy(s => s.Order)]);
    }
}
