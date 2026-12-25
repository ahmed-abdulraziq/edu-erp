using EduErp.Platform;
using System.Globalization;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Attendance;

/// <summary>
/// غياب شعبة وتأخرها في فصل بترتيب يناسب الإدخال في نور: يومًا يومًا، ثم إجمالي كل طالب. باقة المتكاملة، كتصدير الدرجات.
/// </summary>
internal static class NoorExport
{
    public static void Map(IEndpointRouteBuilder endpoints) =>
        endpoints.MapGet("/attendance/sections/{sectionId:guid}/terms/{termId:guid}/noor", ExportAsync)
            .WithName("exportNoorAttendance").WithTags("Attendance").Produces<IFormFile>(StatusCodes.Status200OK, ISpreadsheets.ContentType).ProducesProblem(StatusCodes.Status404NotFound)
            .RequireFeature(AttendanceModule.Feature).RequireFeature("sis.results").RequirePermission(AttendanceModule.ReadAll);

    private static async Task<IResult> ExportAsync(Guid sectionId, Guid termId, string? locale, TenantDataSource db, ISpreadsheets spreadsheets, HttpContext http, CancellationToken ct)
    {
        var user = CurrentUser.From(http.User);
        await using var tx = await db.BeginAsync(user.RequireTenant(), ct);
        var found = await tx.Command("""
            SELECT s.code, g.name::text, t.code, t.starts_on, t.ends_on FROM academic.section s JOIN academic.grade g ON g.tenant_id = s.tenant_id AND g.id = s.grade_id
            JOIN academic.term t ON t.tenant_id = s.tenant_id AND t.academic_year_id = s.academic_year_id
            WHERE s.id = $1 AND t.id = $2 AND ($3::uuid[] IS NULL OR s.campus_unit_id = ANY($3))
            """, sectionId, termId, Sql.Null(Reach.Of(user).Campuses))
            .ListAsync(r => (Code: r.GetString(0), Grade: r.Text(1), Term: r.GetString(2), From: r.GetFieldValue<DateOnly>(3), To: r.GetFieldValue<DateOnly>(4)), ct);
        if (found.Count == 0)
        {
            return ApiProblems.NotFound();
        }

        var section = found[0];
        var entries = await tx.Command("""
            SELECT s.id, coalesce(s.legal_name->>'ar', s.legal_name->>'en', ''), s.id_number, x.session_date, n.status, n.minutes_late
            FROM attendance.session x JOIN attendance.entry n ON n.tenant_id = x.tenant_id AND n.session_id = x.id JOIN student.student s ON s.tenant_id = n.tenant_id AND s.id = n.student_id
            WHERE x.section_id = $1 AND x.period IS NULL AND x.session_date BETWEEN $2 AND $3
              AND NOT EXISTS (SELECT 1 FROM academic.holiday h WHERE h.tenant_id = x.tenant_id AND x.session_date BETWEEN h.starts_on AND h.ends_on)
            """, sectionId, section.From, section.To)
            .ListAsync(r => (Id: r.GetGuid(0), Name: r.GetString(1), IdNumber: r.GetString(2), Day: r.GetFieldValue<DateOnly>(3), Status: r.GetString(4), Late: r.Value<short>(5)), ct);
        var t = ReportLanguage.Of(locale);
        var byName = StringComparer.Create(CultureInfo.GetCultureInfo("ar"), false);
        string Status(string s) => s switch { "absent" => t.Pick("غائب بلا عذر", "Absent, no excuse"), "excused" => t.Pick("غائب بعذر", "Excused absence"), _ => t.Pick("متأخر", "Late") };
        var title = $"{t.Pick(section.Grade)} / {section.Code} · {section.Term}";
        var days = entries.Select(e => e.Day).Distinct().Count();
        ReportColumn[] who = [new(t.Pick("رقم الهوية", "ID number"), Width: 16), new(t.Pick("اسم الطالب", "Student name"), Width: 34)];
        var daily = new ReportSheet(t.Pick("الغياب اليومي", "Daily absence"), $"{t.Pick("الغياب والتأخر", "Absence and lateness")} · {title}", [],
            [new(t.Pick("التاريخ", "Date"), ReportFormat.Date), new(t.Pick("الهجري", "Hijri"), Width: 22), .. who, new(t.Pick("الحالة", "Status"), Width: 20), new(t.Pick("دقائق التأخر", "Minutes late"), ReportFormat.Number)],
            [.. entries.Where(e => e.Status != "present").OrderBy(e => e.Day).ThenBy(e => e.Name, byName)
                .Select(e => (IReadOnlyList<object?>)[e.Day, t.Pick(DualDate.HijriLocalized(e.Day)), e.IdNumber, e.Name, Status(e.Status), e.Late])]);
        var totals = new ReportSheet(t.Pick("الإجمالي", "Totals"), $"{t.Pick("إجمالي الفصل", "Term totals")} · {title}", [t.Pick($"أيام التسجيل: {days}", $"Recorded days: {days}")],
            [new(t.Pick("م", "#"), ReportFormat.Number, 6), .. who, new(t.Pick("غائب بلا عذر", "Absent, no excuse"), ReportFormat.Number), new(t.Pick("غائب بعذر", "Excused"), ReportFormat.Number), new(t.Pick("متأخر", "Late"), ReportFormat.Number)],
            [.. entries.GroupBy(e => (e.Id, e.Name, e.IdNumber)).OrderBy(g => g.Key.Name, byName).Select((g, i) => (IReadOnlyList<object?>)
                [i + 1, g.Key.IdNumber, g.Key.Name, g.Count(e => e.Status == "absent"), g.Count(e => e.Status == "excused"), g.Count(e => e.Status == "late")])]);
        return Results.File(spreadsheets.WriteReport(t, [daily, totals]), ISpreadsheets.ContentType, $"{t.Pick("نور-غياب", "noor-absence")}-{section.Code}-{section.Term}.xlsx");
    }
}
