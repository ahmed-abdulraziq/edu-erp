using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Audit;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Routing;
using NpgsqlTypes;

namespace EduErp.Sis.Attendance;

/// <summary>Entries أيام الطلاب المسجلة (طالب في يوم)، وما بعدها تفصيلها. Sheets كشوف الشعب المسجلة في المدة.</summary>
internal sealed record AttendanceReportRow(Guid? GradeId, LocalizedText? Grade, int Students, int Sheets, int Entries, int Present, int Absent, int Late, int Excused);

internal sealed record AbsentStudent(Guid StudentId, LocalizedText Name, string StudentNumber, LocalizedText Grade, string Section, int Recorded, int Absent, int Late, int Excused);

/// <summary>MostAbsent: من غاب بلا عذر ثلاثة أيام فأكثر، الأكثر أولًا.</summary>
internal sealed record AttendanceReport(
    DateOnly From, DateOnly To, string? Term, IReadOnlyList<AttendanceReportRow> Rows, AttendanceReportRow Totals, int AbsentStudents, IReadOnlyList<AbsentStudent> MostAbsent);

/// <summary>تقرير الحضور بنسب الغياب والتأخر، للمدرسة أو للفروع الممنوحة. المدة بلا تحديد: الفصل الجاري حتى اليوم.</summary>
internal static class AttendanceReports
{
    private const int MaxDays = 400;
    private const int Shown = 50;
    private const int Notable = 3;

    // من انتقل بين شعبتين فسُجّل فيهما في اليوم نفسه يُحسب مرة: الأحدث تسجيلًا، كما في ملفه.
    // وموظف الفرع لا يرى شعبة الفرع الآخر، ويرى أيام من انتقل منها إليه: تُحسب أيامه ولا يُحسب كشفها.
    internal const string Marks = """
        WITH sheets AS MATERIALIZED (
            SELECT x.id, x.session_date, x.recorded_at, coalesce(s.grade_id, academic.grade_of_section(x.section_id)) AS grade_id, s.id IS NOT NULL AS own
            FROM attendance.session x LEFT JOIN academic.section s ON s.id = x.section_id
            WHERE x.period IS NULL AND x.session_date BETWEEN $1 AND $2 AND ($3::uuid IS NULL OR coalesce(s.grade_id, academic.grade_of_section(x.section_id)) = $3) AND ($4::uuid[] IS NULL OR s.id IS NULL OR s.campus_unit_id = ANY($4))
              AND NOT EXISTS (SELECT 1 FROM academic.holiday h WHERE h.tenant_id = x.tenant_id AND x.session_date BETWEEN h.starts_on AND h.ends_on)
        ), movers AS MATERIALIZED (
            SELECT e.student_id FROM student.placement p JOIN student.enrollment e ON e.id = p.enrollment_id WHERE p.section_id IS NOT NULL GROUP BY e.student_id HAVING count(*) > 1
        ), marks AS (
            SELECT n.student_id, n.status, x.id AS sheet_id, x.session_date, x.grade_id FROM sheets x JOIN attendance.entry n ON n.session_id = x.id LEFT JOIN movers m ON m.student_id = n.student_id
            WHERE m.student_id IS NULL OR NOT EXISTS (
                SELECT 1 FROM attendance.entry o JOIN attendance.session y ON y.id = o.session_id
                WHERE o.student_id = n.student_id AND y.session_date = x.session_date AND y.period IS NULL AND (y.recorded_at, y.id) > (x.recorded_at, x.id))
        )
        """;

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/reports/attendance", async (DateOnly? from, DateOnly? to, [FromQuery(Name = "grade_id")] Guid? gradeId, TenantDataSource db, HttpContext http, CancellationToken ct) =>
            {
                var user = CurrentUser.From(http.User);
                await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
                return await ReadAsync(tx, user, from, to, gradeId, Shown, ct) is { } report ? Results.Ok(report) : BadPeriod();
            }).Returns<AttendanceReport>("getAttendanceReport", "Reports").RequireFeature(AttendanceModule.Feature).RequirePermission(AttendanceModule.ReadAll);
        endpoints.MapGet("/reports/attendance/excel", async (
                string? locale, DateOnly? from, DateOnly? to, [FromQuery(Name = "grade_id")] Guid? gradeId, TenantDataSource db, ISpreadsheets spreadsheets, HttpContext http, CancellationToken ct) =>
            {
                var user = CurrentUser.From(http.User);
                await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
                if (await ReadAsync(tx, user, from, to, gradeId, null, ct) is not { } report)
                {
                    return BadPeriod();
                }

                await using var cmd = tx.CreateCommand("SELECT name::text FROM ref.organization");
                var school = LocalizedText.FromJson((string)(await cmd.ExecuteScalarAsync(ct))!);
                await AuditTrail.RecordAsync(tx, user, "data_access", "reports.exported", "attendance", "report", cancellationToken: ct);
                await tx.CommitAsync(ct);
                var t = ReportLanguage.Of(locale);
                return Results.File(spreadsheets.WriteReport(t, Sheets(report, t, school)), ISpreadsheets.ContentType,
                    string.Create(System.Globalization.CultureInfo.InvariantCulture, $"{t.Pick("الحضور", "attendance")}-{report.From:yyyy-MM-dd}-{report.To:yyyy-MM-dd}.xlsx"));
            }).WithName("exportAttendanceReport").WithTags("Reports").Produces<IFormFile>(StatusCodes.Status200OK, ISpreadsheets.ContentType)
            .RequireFeature(AttendanceModule.Feature).RequirePermission(AttendanceModule.ReadAll);
    }

    private static IResult BadPeriod() => ApiProblems.Invalid(new() { ["from"] = [$"A period of up to {MaxDays} days."] });

    private static async Task<AttendanceReport?> ReadAsync(TenantTransaction tx, CurrentUser user, DateOnly? from, DateOnly? to, Guid? gradeId, int? limit, CancellationToken ct)
    {
        var day = await SchoolDay.ReadAsync(tx, null, ct);
        var term = from is null && to is null && day.TermStart is not null;
        var (start, end) = (from ?? (term ? day.TermStart!.Value : (to ?? day.Today).AddDays(-90)), to ?? day.Today);
        if (end < start || end.DayNumber - start.DayNumber > MaxDays)
        {
            return null;
        }

        void Parameters(Npgsql.NpgsqlCommand cmd)
        {
            cmd.Parameters.AddWithValue(start);
            cmd.Parameters.AddWithValue(end);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)gradeId ?? DBNull.Value);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Array | NpgsqlDbType.Uuid, (object?)Reach.Of(user).Campuses ?? DBNull.Value);
        }

        var rows = new List<AttendanceReportRow>();
        var totals = new AttendanceReportRow(null, null, 0, 0, 0, 0, 0, 0, 0);
        // عدّ لكل طالب أولًا، ثم جمع: العد المتمايز على مئات الألوف من الأسطر أبطأ بكثير
        await using (var cmd = tx.CreateCommand($"""
            {Marks}, each AS MATERIALIZED (
                SELECT grade_id, student_id, count(*) AS entries, count(*) FILTER (WHERE status = 'present') AS present, count(*) FILTER (WHERE status = 'absent') AS absent,
                       count(*) FILTER (WHERE status = 'late') AS late, count(*) FILTER (WHERE status = 'excused') AS excused FROM marks GROUP BY grade_id, student_id)
            SELECT g.id, g.name::text, count(DISTINCT e.student_id)::int, (SELECT count(*) FROM sheets x WHERE x.own AND (g.id IS NULL OR x.grade_id = g.id))::int,
                   coalesce(sum(e.entries), 0)::int, coalesce(sum(e.present), 0)::int, coalesce(sum(e.absent), 0)::int, coalesce(sum(e.late), 0)::int, coalesce(sum(e.excused), 0)::int
            FROM each e JOIN academic.grade g ON g.id = e.grade_id GROUP BY GROUPING SETS ((g.id, g.name, g.grade_order), ()) ORDER BY g.grade_order NULLS LAST
            """))
        {
            Parameters(cmd);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                var row = new AttendanceReportRow(reader.IsDBNull(0) ? null : reader.GetGuid(0), reader.IsDBNull(1) ? null : LocalizedText.FromJson(reader.GetString(1)),
                    reader.GetInt32(2), reader.GetInt32(3), reader.GetInt32(4), reader.GetInt32(5), reader.GetInt32(6), reader.GetInt32(7), reader.GetInt32(8));
                if (row.GradeId is null)
                {
                    totals = row;
                }
                else
                {
                    rows.Add(row);
                }
            }
        }

        var absent = new List<AbsentStudent>();
        var notable = 0;
        await using (var cmd = tx.CreateCommand($"""
            {Marks}, each AS (
                SELECT student_id, count(*)::int AS recorded, count(*) FILTER (WHERE status = 'absent')::int AS absent, count(*) FILTER (WHERE status = 'late')::int AS late,
                       count(*) FILTER (WHERE status = 'excused')::int AS excused FROM marks GROUP BY student_id HAVING count(*) FILTER (WHERE status = 'absent') >= $5
            ), top AS MATERIALIZED (SELECT *, count(*) OVER ()::int AS notable FROM each ORDER BY absent DESC, late DESC, student_id LIMIT $6)
            SELECT t.student_id, s.legal_name::text, s.student_number, g.name::text, coalesce(c.code, ''), t.recorded, t.absent, t.late, t.excused, t.notable
            FROM top t JOIN student.student s ON s.id = t.student_id
            JOIN LATERAL (SELECT p.grade_id, p.section_id FROM student.enrollment e JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id
                          WHERE e.tenant_id = s.tenant_id AND e.student_id = s.id ORDER BY e.enrolled_on DESC, p.valid_from DESC LIMIT 1) l ON true
            JOIN academic.grade g ON g.id = l.grade_id LEFT JOIN academic.section c ON c.id = l.section_id
            ORDER BY t.absent DESC, t.late DESC, s.student_number
            """))
        {
            Parameters(cmd);
            cmd.Parameters.AddWithValue(Notable);
            cmd.Parameters.AddWithValue(NpgsqlDbType.Integer, (object?)limit ?? DBNull.Value);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                notable = reader.GetInt32(9);
                absent.Add(new AbsentStudent(reader.GetGuid(0), LocalizedText.FromJson(reader.GetString(1)), reader.GetString(2), LocalizedText.FromJson(reader.GetString(3)), reader.GetString(4),
                    reader.GetInt32(5), reader.GetInt32(6), reader.GetInt32(7), reader.GetInt32(8)));
            }
        }

        return new AttendanceReport(start, end, term ? day.TermCode : null, rows, totals, notable, absent);
    }

    private static IReadOnlyList<ReportSheet> Sheets(AttendanceReport r, ReportLanguage t, LocalizedText school)
    {
        static decimal? Rate(int count, int of) => of == 0 ? null : (decimal)count / of;
        string[] notes = [t.Pick(school), t.Pick($"من {t.Day(r.From)} إلى {t.Day(r.To)}. النسب من أيام الطلاب المسجلة.", $"From {t.Day(r.From)} to {t.Day(r.To)}. Rates are of the recorded student days.")];
        ReportColumn Count(string ar, string en) => new(t.Pick(ar, en), ReportFormat.Number, 12);
        ReportColumn Share(string ar, string en) => new(t.Pick(ar, en), ReportFormat.Percent, 12);
        IReadOnlyList<object?> Line(AttendanceReportRow x, string name) =>
            [name, x.Students, x.Sheets, x.Entries, x.Present, x.Absent, x.Late, x.Excused, Rate(x.Present + x.Late, x.Entries), Rate(x.Absent, x.Entries), Rate(x.Late, x.Entries)];
        return
        [
            new(t.Pick("حسب الصف", "By grade"), t.Pick("الحضور حسب الصف", "Attendance by grade"), notes,
                [
                    new(t.Pick("الصف", "Grade"), Width: 24), Count("الطلاب", "Students"), Count("كشوف مسجلة", "Sheets recorded"), Count("أيام الطلاب", "Student days"), Count("حضور", "Present"), Count("غياب", "Absent"),
                    Count("تأخر", "Late"), Count("استئذان", "Excused"), Share("نسبة الحضور", "Attendance rate"), Share("نسبة الغياب", "Absence rate"), Share("نسبة التأخر", "Lateness rate"),
                ],
                [.. r.Rows.Select(x => Line(x, t.Pick(x.Grade)))], Line(r.Totals, t.Pick("الإجمالي", "Total"))),
            new(t.Pick("الأكثر غيابًا", "Most absent"), t.Pick($"من غاب {Notable} أيام فأكثر", $"Students absent {Notable} days or more"), notes,
                [
                    new(t.Pick("الطالب", "Student"), Width: 34), new(t.Pick("الرقم", "Number"), Width: 16), new(t.Pick("الصف", "Grade"), Width: 24), new(t.Pick("الشعبة", "Section"), Width: 10),
                    Count("أيام مسجلة", "Days recorded"), Count("غياب", "Absent"), Count("تأخر", "Late"), Count("استئذان", "Excused"), Share("نسبة الغياب", "Absence rate"),
                ],
                [.. r.MostAbsent.Select(x => (IReadOnlyList<object?>)[t.Pick(x.Name), x.StudentNumber, t.Pick(x.Grade), x.Section, x.Recorded, x.Absent, x.Late, x.Excused, Rate(x.Absent, x.Recorded)])]),
        ];
    }
}
