using System.Globalization;
using EduErp.Platform;
using EduErp.Platform.Api;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;

namespace EduErp.Sis.Groups;

/// <summary>لوحة المجموعة وتقاريرها: مجاميع المدارس كما أرسلتها. لا يفتح شيء منها بيانات طالب، فلا يحتاج موافقة المدرسة.</summary>
internal static class GroupReportEndpoints
{
    private const string Tag = "Groups";
    private const string Permission = "sis.group.read";
    private const int MaxDays = 400;

    public static void Map(IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/group/dashboard", async (DateOnly? day, TenantDataSource db, HttpContext http, CancellationToken ct) =>
        {
            await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
            return Results.Ok(await GroupNumbers.ReadAsync(tx, day, ct));
        }).Returns<GroupDashboard>("getGroupDashboard", Tag).RequirePermission(Permission);

        endpoints.MapGet("/group/reports/attendance", async (DateOnly? from, DateOnly? to, TenantDataSource db, HttpContext http, CancellationToken ct) =>
        {
            if (Period(from, to) is not var (start, end))
            {
                return BadPeriod();
            }

            await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
            return Results.Ok(await GroupNumbers.ReadAttendanceAsync(tx, start, end, ct));
        }).Returns<GroupAttendanceReport>("getGroupAttendanceReport", Tag).RequirePermission(Permission);

        endpoints.MapGet("/group/reports/excel", async (string? locale, DateOnly? day, DateOnly? from, DateOnly? to, TenantDataSource db, ISpreadsheets spreadsheets, HttpContext http, CancellationToken ct) =>
        {
            if (Period(from, to) is not var (start, end))
            {
                return BadPeriod();
            }

            await using var tx = await db.BeginAsync(CurrentUser.From(http.User).RequireTenant(), ct);
            var name = (await tx.Command("SELECT name::text FROM ref.organization").ListAsync(r => r.Text(0), ct)).FirstOrDefault() ?? new LocalizedText("المجموعة", "Group");
            var t = ReportLanguage.Of(locale);
            var sheets = Sheets(await GroupNumbers.ReadAsync(tx, day, ct), await GroupNumbers.ReadAttendanceAsync(tx, start, end, ct), t, name);
            return Results.File(spreadsheets.WriteReport(t, sheets), ISpreadsheets.ContentType, string.Create(CultureInfo.InvariantCulture, $"{t.Pick("تقرير-المجموعة", "group-report")}-{day ?? Today():yyyy-MM-dd}.xlsx"));
        }).WithName("exportGroupReport").WithTags(Tag).Produces<IFormFile>(StatusCodes.Status200OK, ISpreadsheets.ContentType).RequirePermission(Permission);
    }

    private static DateOnly Today() => DateOnly.FromDateTime(DateTime.UtcNow.AddHours(3)); // توقيت السعودية

    /// <summary>بلا تحديد: من أول الشهر حتى اليوم.</summary>
    private static (DateOnly, DateOnly)? Period(DateOnly? from, DateOnly? to)
    {
        var end = to ?? Today();
        var start = from ?? new DateOnly(end.Year, end.Month, 1);
        return end < start || end.DayNumber - start.DayNumber > MaxDays ? null : (start, end);
    }

    private static IResult BadPeriod() => ApiProblems.Invalid(new() { ["from"] = [$"A period of up to {MaxDays} days."] });

    private static ReportSheet[] Sheets(GroupDashboard g, GroupAttendanceReport a, ReportLanguage t, LocalizedText group)
    {
        static decimal? Rate(decimal part, decimal of) => of == 0 ? null : part / of;
        ReportColumn Count(string ar, string en) => new(t.Pick(ar, en), ReportFormat.Number, 12);
        ReportColumn Money(string ar, string en) => new(t.Pick(ar, en), ReportFormat.Money);
        ReportColumn Share(string ar, string en) => new(t.Pick(ar, en), ReportFormat.Percent, 12);
        var school = new ReportColumn(t.Pick("المدرسة", "School"), Width: 32);
        var total = t.Pick("المجموعة", "Group");
        string[] notes = [t.Pick(group), t.Pick("مجاميع أرسلتها كل مدرسة، وتساوي تقاريرها عندها. لا أسماء طلاب هنا.", "Totals sent by each school, equal to its own reports. No student names here."),
            .. g.Schools.Where(s => s.State == "trial").Select(s => t.Pick($"لا تُحسب {t.Pick(s.Name)}: ما زالت في التجربة.", $"{t.Pick(s.Name)} is not counted: it is still on trial."))];
        var names = g.Schools.ToDictionary(s => s.SchoolId, s => t.Pick(s.Name));

        IReadOnlyList<object?> School(string name, GroupFigures? f, DateTimeOffset? at) =>
        [
            name, f?.Students.Enrolled, f?.Students.Capacity, f?.Students.LeftThisMonth, f?.Attendance?.Students, f?.Attendance?.Attended, f?.Attendance?.Absent,
            f?.Attendance is { } d ? Rate(d.Attended, d.Students) : null, f?.Fees?.Billed, f?.Fees?.Collected, f?.Fees is { } m ? Rate(m.Collected, m.Billed) : null, f?.Fees?.NotDue, f?.Fees?.Overdue, f?.Fees?.OverdueGuardians,
            f?.Admission?.Applications, f?.Admission?.Accepted, f?.Admission?.Registered, f?.Admission?.SeatsLeft, at?.UtcDateTime.AddHours(3),
        ];

        return
        [
            new(t.Pick("المدارس", "Schools"), t.Pick("مدارس المجموعة", "Schools of the group"), notes,
                [
                    school, Count("الطلاب", "Students"), Count("السعة", "Capacity"), Count("خرجوا هذا الشهر", "Left this month"), Count("سُجّل حضورهم اليوم", "Recorded today"), Count("حضروا", "Attended"), Count("غابوا", "Absent"),
                    Share("نسبة الحضور", "Attendance rate"), Money("المفوتر", "Billed"), Money("المحصّل", "Collected"), Share("نسبة التحصيل", "Collection rate"), Money("لم يحن موعده", "Not due"), Money("فات موعده", "Overdue"),
                    Count("أولياء أمور متأخرون", "Overdue guardians"), Count("طلبات تنتظر", "Applications waiting"), Count("عُرض عليهم مقعد", "Offered a seat"), Count("سُجّلوا", "Registered"), Count("المقاعد المتبقية", "Seats left"),
                    new(t.Pick("آخر تحديث", "Last update"), ReportFormat.DateTime, 20),
                ],
                [.. g.Schools.Where(s => s.State != "trial").Select(s => School(t.Pick(s.Name), s.Figures, s.TakenAt))], School(total, g.Totals, null)),
            new(t.Pick("الطلاب", "Students"), t.Pick("الطلاب حسب المرحلة", "Students by stage"), notes,
                [new(t.Pick("المرحلة", "Stage"), Width: 24), school, Count("المسجلون", "Enrolled"), Count("السعة", "Capacity"), Count("بنين", "Boys"), Count("بنات", "Girls"), Count("سعوديون", "Saudi"), Count("غير سعوديين", "Non-Saudi")],
                [.. g.Stages.SelectMany(s => s.Schools.Select(x => (IReadOnlyList<object?>)[t.Pick(s.Name), names[x.SchoolId], x.Enrolled, x.Capacity, x.Male, x.Female, x.Saudi, x.Other])
                    .Append([t.Pick(s.Name), total, s.Enrolled, s.Capacity, s.Male, s.Female, s.Saudi, s.Other]))],
                [t.Pick("الإجمالي", "Total"), total, g.Totals.Students.Enrolled, g.Totals.Students.Capacity, g.Totals.Students.Male, g.Totals.Students.Female, g.Totals.Students.Saudi, g.Totals.Students.Other]),
            new(t.Pick("التحصيل", "Collection"), t.Pick("التحصيل حسب القسط", "Collection by installment"), notes,
                [Count("القسط", "Installment"), school, new(t.Pick("موعده", "Due on"), ReportFormat.Date), Money("المفوتر", "Billed"), Money("المحصّل", "Collected"), Share("نسبة التحصيل", "Collection rate"), Money("لم يحن موعده", "Not due"), Money("فات موعده", "Overdue")],
                [.. g.Installments.SelectMany(i => i.Schools.Select(x => (IReadOnlyList<object?>)[i.Seq, names[x.SchoolId], x.DueOn, x.Billed, x.Collected, Rate(x.Collected, x.Billed), x.NotDue, x.Overdue])
                    .Append([i.Seq, total, i.FirstDueOn == i.LastDueOn ? i.FirstDueOn : null, i.Billed, i.Collected, Rate(i.Collected, i.Billed), i.NotDue, i.Overdue]))]),
            new(t.Pick("الحضور", "Attendance"), t.Pick("الحضور في المدة", "Attendance in the period"), [.. notes, t.Pick($"من {t.Day(a.From)} إلى {t.Day(a.To)}. النسب من أيام الطلاب المسجلة.", $"From {t.Day(a.From)} to {t.Day(a.To)}. Rates are of the recorded student days.")],
                [school, Count("كشوف مسجلة", "Sheets recorded"), Count("أيام الطلاب", "Student days"), Count("حضور", "Present"), Count("غياب", "Absent"), Count("تأخر", "Late"), Count("استئذان", "Excused"), Share("نسبة الحضور", "Attendance rate"), Share("نسبة الغياب", "Absence rate")],
                [.. a.Rows.Select(r => Line(t.Pick(r.Name), r))], Line(total, a.Totals)),
        ];

        IReadOnlyList<object?> Line(string name, GroupAttendanceRow r) => [name, r.Sheets, r.Entries, r.Present, r.Absent, r.Late, r.Excused, Rate(r.Present + r.Late, r.Entries), Rate(r.Absent, r.Entries)];
    }
}
