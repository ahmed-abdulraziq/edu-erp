using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Routing;
using NpgsqlTypes;

namespace EduErp.Sis.Students;

/// <summary>Enrolled على مقاعدهم اليوم، وتفصيلهم بعده. Withdrawn وTransferred: من خرج في هذا العام. Capacity مجموع سعة الشعب، وفارغ إن لم تُحدَّد.</summary>
internal sealed record HeadcountRow(
    Guid? GradeId, LocalizedText? Grade, int Sections, int? Capacity, int Enrolled, int Male, int Female, int Saudi, int Other, int Unplaced, int Withdrawn, int Transferred);

internal sealed record HeadcountReport(DateOnly AsOf, string? Year, IReadOnlyList<HeadcountRow> Rows, HeadcountRow Totals);

/// <summary>أرقام الطلاب للرئيسية. الأسبوع يبدأ الأحد.</summary>
internal sealed record StudentSummary(int Enrolled, int JoinedThisWeek, int LeftThisWeek, int Unplaced, int NoFinancialGuardian);

internal static class StudentReportEndpoints
{
    private const string Feature = "sis.students";
    private const string Permission = "sis.student.read";

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/students/summary", SummaryAsync).Returns<StudentSummary>("getStudentSummary", "Students").RequireFeature(Feature).RequirePermission(Permission);
        endpoints.MapGet("/reports/students", async ([FromQuery(Name = "year_id")] Guid? yearId, TenantDataSource db, HttpContext http, CancellationToken ct) =>
            {
                await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
                return Results.Ok(await ReadAsync(tx, yearId, ct));
            }).Returns<HeadcountReport>("getHeadcountReport", "Reports").RequireFeature(Feature).RequirePermission(Permission);
        endpoints.MapGet("/reports/students/excel", async (string? locale, [FromQuery(Name = "year_id")] Guid? yearId, TenantDataSource db, ISpreadsheets spreadsheets, HttpContext http, CancellationToken ct) =>
            {
                await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
                var report = await ReadAsync(tx, yearId, ct);
                await using var cmd = tx.CreateCommand("SELECT name::text FROM ref.organization");
                var t = ReportLanguage.Of(locale);
                return Results.File(spreadsheets.WriteReport(t, [Sheet(report, t, LocalizedText.FromJson((string)(await cmd.ExecuteScalarAsync(ct))!))]), ISpreadsheets.ContentType,
                    string.Create(System.Globalization.CultureInfo.InvariantCulture, $"{t.Pick("أعداد-الطلاب", "students")}-{report.AsOf:yyyy-MM-dd}.xlsx"));
            }).WithName("exportHeadcountReport").WithTags("Reports").Produces<IFormFile>(StatusCodes.Status200OK, ISpreadsheets.ContentType).RequireFeature(Feature).RequirePermission(Permission);
    }

    private static async Task<IResult> SummaryAsync(TenantDataSource db, HttpContext http, CancellationToken ct)
    {
        await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
        await using var cmd = tx.CreateCommand("""
            WITH d AS (SELECT (now() AT TIME ZONE coalesce((SELECT timezone FROM ref.organization), 'Asia/Riyadh'))::date AS today),
                 w AS (SELECT today, today - extract(dow FROM today)::int AS week FROM d),
                 e AS MATERIALIZED (
                     SELECT e.id, e.student_id, e.enrolled_on, e.ended_on, e.end_reason FROM student.enrollment e JOIN academic.academic_year y ON y.id = e.academic_year_id AND y.status = 'open'),
                 seated AS (SELECT DISTINCT p.enrollment_id FROM student.placement p WHERE p.valid_to IS NULL AND p.section_id IS NOT NULL),
                 payers AS (SELECT DISTINCT student_id FROM student.guardian_link WHERE is_financially_responsible AND valid_to IS NULL)
            SELECT count(*) FILTER (WHERE e.ended_on IS NULL)::int, count(*) FILTER (WHERE e.enrolled_on BETWEEN w.week AND w.today AND e.ended_on IS NULL)::int,
                   count(*) FILTER (WHERE e.ended_on BETWEEN w.week AND w.today AND e.end_reason IN ('withdrawn', 'transferred_out'))::int,
                   count(*) FILTER (WHERE e.ended_on IS NULL AND s.enrollment_id IS NULL)::int, count(*) FILTER (WHERE e.ended_on IS NULL AND g.student_id IS NULL)::int
            FROM w LEFT JOIN e ON true LEFT JOIN seated s ON s.enrollment_id = e.id LEFT JOIN payers g ON g.student_id = e.student_id
            WHERE e.id IS NOT NULL
            """);
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        await reader.ReadAsync(ct);
        return Results.Ok(new StudentSummary(reader.GetInt32(0), reader.GetInt32(1), reader.GetInt32(2), reader.GetInt32(3), reader.GetInt32(4)));
    }

    internal static async Task<HeadcountReport> ReadAsync(TenantTransaction tx, Guid? yearId, CancellationToken ct)
    {
        var year = yearId ?? await StudentEndpoints.ShownYearAsync(tx, ct);
        await using var cmd = tx.CreateCommand("""
            WITH cur AS (
                SELECT DISTINCT ON (e.student_id) e.student_id, e.ended_on, e.end_reason, p.grade_id, p.section_id
                FROM student.enrollment e JOIN student.placement p ON p.tenant_id = e.tenant_id AND p.enrollment_id = e.id
                WHERE e.academic_year_id = $1 ORDER BY e.student_id, p.valid_from DESC
            ), seats AS (
                SELECT grade_id, count(*)::int AS sections, sum(capacity)::int AS capacity FROM academic.section WHERE academic_year_id = $1 GROUP BY grade_id
            ), people AS (
                -- من أُقفل عامه بالترفيع (year_closed) كان على مقعده في ذلك العام
                SELECT c.grade_id, c.ended_on IS NULL OR c.end_reason IN ('year_closed', 'graduated') AS here, c.end_reason, c.section_id, s.gender, s.nationality = 'SA' AS saudi
                FROM cur c JOIN student.student s ON s.id = c.student_id
            ), counted AS (
                SELECT grade_id, count(*) FILTER (WHERE here)::int AS enrolled, count(*) FILTER (WHERE here AND gender = 'male')::int AS male, count(*) FILTER (WHERE here AND gender = 'female')::int AS female,
                       count(*) FILTER (WHERE here AND saudi)::int AS saudi, count(*) FILTER (WHERE here AND NOT saudi)::int AS other, count(*) FILTER (WHERE here AND section_id IS NULL)::int AS unplaced,
                       count(*) FILTER (WHERE end_reason = 'withdrawn')::int AS withdrawn, count(*) FILTER (WHERE end_reason = 'transferred_out')::int AS transferred
                FROM people GROUP BY grade_id
            )
            SELECT g.id, g.name::text, coalesce(s.sections, 0), s.capacity, coalesce(c.enrolled, 0), coalesce(c.male, 0), coalesce(c.female, 0), coalesce(c.saudi, 0), coalesce(c.other, 0),
                   coalesce(c.unplaced, 0), coalesce(c.withdrawn, 0), coalesce(c.transferred, 0),
                   (SELECT code FROM academic.academic_year WHERE id = $1), (now() AT TIME ZONE coalesce((SELECT timezone FROM ref.organization), 'Asia/Riyadh'))::date
            FROM (SELECT 1) one LEFT JOIN (academic.grade g LEFT JOIN seats s ON s.grade_id = g.id LEFT JOIN counted c ON c.grade_id = g.id) ON s.grade_id IS NOT NULL OR c.grade_id IS NOT NULL
            ORDER BY g.grade_order
            """);
        cmd.Parameters.AddWithValue(NpgsqlDbType.Uuid, (object?)year ?? DBNull.Value);
        var rows = new List<HeadcountRow>();
        string? code = null;
        DateOnly today = default;
        await using var reader = await cmd.ExecuteReaderAsync(ct);
        while (await reader.ReadAsync(ct))
        {
            (code, today) = (reader.IsDBNull(12) ? null : reader.GetString(12), reader.GetFieldValue<DateOnly>(13));
            if (!reader.IsDBNull(0))
            {
                rows.Add(new HeadcountRow(reader.GetGuid(0), LocalizedText.FromJson(reader.GetString(1)), reader.GetInt32(2), reader.IsDBNull(3) ? null : reader.GetInt32(3), reader.GetInt32(4), reader.GetInt32(5),
                    reader.GetInt32(6), reader.GetInt32(7), reader.GetInt32(8), reader.GetInt32(9), reader.GetInt32(10), reader.GetInt32(11)));
            }
        }

        return new HeadcountReport(today, code, rows, new HeadcountRow(null, null, rows.Sum(r => r.Sections), rows.Any(r => r.Capacity is not null) ? rows.Sum(r => r.Capacity ?? 0) : null, rows.Sum(r => r.Enrolled),
            rows.Sum(r => r.Male), rows.Sum(r => r.Female), rows.Sum(r => r.Saudi), rows.Sum(r => r.Other), rows.Sum(r => r.Unplaced), rows.Sum(r => r.Withdrawn), rows.Sum(r => r.Transferred)));
    }

    private static ReportSheet Sheet(HeadcountReport r, ReportLanguage t, LocalizedText school)
    {
        IReadOnlyList<object?> Line(HeadcountRow x, string name) => [name, x.Sections, x.Capacity, x.Enrolled, x.Male, x.Female, x.Saudi, x.Other, x.Unplaced, x.Withdrawn, x.Transferred];
        ReportColumn Count(string ar, string en) => new(t.Pick(ar, en), ReportFormat.Number, 12);
        return new ReportSheet(t.Pick("أعداد الطلاب", "Students"), t.Pick("أعداد الطلاب حسب الصف", "Students by grade"), [$"{t.Pick(school)} · {r.Year}", t.Day(r.AsOf)],
            [
                new(t.Pick("الصف", "Grade"), Width: 24), Count("الشعب", "Sections"), Count("السعة", "Capacity"), Count("المسجلون", "Enrolled"), Count("بنين", "Boys"), Count("بنات", "Girls"), Count("سعوديون", "Saudi"),
                Count("غير سعوديين", "Non-Saudi"), Count("بلا شعبة", "No section"), Count("انسحبوا", "Withdrawn"), Count("نُقلوا", "Transferred"),
            ],
            [.. r.Rows.Select(x => Line(x, t.Pick(x.Grade)))], Line(r.Totals, t.Pick("الإجمالي", "Total")));
    }
}
