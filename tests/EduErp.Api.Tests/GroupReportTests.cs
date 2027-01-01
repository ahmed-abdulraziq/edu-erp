using System.Globalization;
using System.Net;
using System.Text.Json;
using System.Text.Json.Nodes;
using ClosedXML.Excel;
using EduErp.Sis.Groups;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Api.Tests;

/// <summary>أرقام المجموعة: كل رقم يُقارن بمجموع ما تعرضه تقارير المدارس نفسها عند مديريها.</summary>
public sealed class GroupReportTests(ApiHost host) : FeeTestBase(host)
{
    private static string Day(DateOnly d) => d.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);

    private Task<int> FeedAsync(Guid group) => Host.Sis.Services.GetRequiredService<SchoolFeed>().RunAsync(group, TimeSpan.Zero, TestContext.Current.CancellationToken);

    private Task<long> LinkedAsync(Guid group, int schools) => RegistrationTests.EventuallyAsync(
        () => Host.SisDb.ScalarAsync($"SELECT count(*) FROM ref.group_link WHERE group_tenant_id = '{group}' AND valid_to IS NULL"), n => n == schools);

    /// <summary>مدرسة بعام حول اليوم: طلاب ورسوم ومدفوعات، وحضور يومين، وباب قبول مفتوح.</summary>
    private async Task<(Setup School, Guid Section, Guid[] Girls)> WorkingAsync(int girls, int absentToday)
    {
        var start = RiyadhToday.AddDays(-100);
        var s = await SetupAsync(startsOn: Day(start), endsOn: Day(RiyadhToday.AddDays(200)));
        await BusySchoolAsync(s);
        var section = (await Academy.SectionAsync(Api, s.Admin, s.Grades["G5"], "5C", 30, "girls")).GetProperty("id").GetGuid();
        var ids = new List<Guid>();
        for (var i = 0; i < girls; i++)
        {
            ids.Add((await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, "/students", new
            {
                legal_name = new { ar = $"طالبة {i}" },
                birth_date = "2016-03-14",
                gender = "female",
                nationality = "SA",
                id_type = "national_id",
                id_number = RegistrationTests.ValidId(),
                grade_id = s.Grades["G5"],
                section_id = section,
                enrolled_on = Day(RiyadhToday.AddDays(-60)),
                guardians = new[] { Father(Flows.UniquePhone()) },
            }, s.Admin), HttpStatusCode.Created)).GetProperty("id").GetGuid());
        }

        await MarkAsync(s, section, ids, 0, RiyadhToday.AddDays(-7 * (1 + (RiyadhToday.DayNumber % 2))));
        await MarkAsync(s, section, ids, absentToday, SchoolDay);
        var setup = JsonNode.Parse((await GetAsync($"/admission-setup?academicYearId={s.Year}", s.Admin)).GetRawText())!.AsObject();
        (setup["slug"], setup["opens_on"], setup["closes_on"]) = ("s" + Guid.NewGuid().ToString("N")[..12], Day(RiyadhToday.AddDays(-1)), Day(RiyadhToday.AddDays(30)));
        setup["grades"]!.AsArray().Single(g => (string)g!["grade_id"]! == s.Grades["G5"].ToString())!["girls"] = 10 + girls;
        await Flows.ReadAsync(await Flows.PutAsync(Api.Sis, "/admission-setup", setup, s.Admin), HttpStatusCode.OK);
        return (s, section, [.. ids]);
    }

    /// <summary>اليوم إن كان يوم دراسة، وإلا آخر يوم قبله: الحضور لا يُسجَّل في عطلة الأسبوع.</summary>
    private static DateOnly SchoolDay => RiyadhToday.DayOfWeek switch { DayOfWeek.Friday => RiyadhToday.AddDays(-1), DayOfWeek.Saturday => RiyadhToday.AddDays(-2), _ => RiyadhToday };

    private async Task MarkAsync(Setup s, Guid section, List<Guid> students, int absent, DateOnly date)
    {
        date = date.DayOfWeek switch { DayOfWeek.Friday => date.AddDays(-1), DayOfWeek.Saturday => date.AddDays(-2), _ => date };
        var version = (await GetAsync($"/attendance/sections/{section}/days/{Day(date)}", s.Admin)).GetProperty("version");
        await Flows.ReadAsync(await Flows.PutAsync(Api.Sis, $"/attendance/sections/{section}/days/{Day(date)}", new
        {
            version = version.ValueKind == JsonValueKind.Null ? (int?)null : version.GetInt32(),
            marks = students.Select((id, i) => new { student_id = id, status = i < absent ? "absent" : i == absent ? "late" : "present", minutes_late = i == absent ? 9 : (int?)null }).ToArray(),
        }, s.Admin), HttpStatusCode.OK);
    }

    private static decimal Of(JsonElement e, params string[] path)
    {
        foreach (var name in path)
        {
            e = e.GetProperty(name);
        }

        return e.ValueKind == JsonValueKind.Null ? 0 : e.GetDecimal();
    }

    /// <summary>كل أرقام المدرسة كما تعرضها تقاريرها، بأسمائها في لوحة المجموعة.</summary>
    private async Task<Dictionary<string, decimal>> FromReportsAsync(Setup s)
    {
        var (students, money, arrears) = (await GetAsync("/reports/students", s.Admin), await GetAsync("/reports/collection?installment=all", s.Admin), await GetAsync("/reports/arrears", s.Admin));
        var (today, admission) = ((await GetAsync("/attendance/sections", s.Admin)).GetProperty("totals"), await GetAsync("/admissions", s.Admin));
        var period = (await GetAsync($"/reports/attendance?from={Day(RiyadhToday.AddDays(-100))}&to={Day(RiyadhToday)}", s.Admin)).GetProperty("totals");
        var totals = students.GetProperty("totals");
        var all = new Dictionary<string, decimal>();
        foreach (var name in new[] { "sections", "capacity", "enrolled", "male", "female", "saudi", "other", "unplaced", "withdrawn", "transferred" })
        {
            all[$"students.{name}"] = Of(totals, name);
        }

        foreach (var (name, source) in new[] { ("sections", "sections"), ("recorded_sections", "recorded_sections"), ("students", "students"), ("attended", "attended"), ("absent", "absent"), ("late", "late"), ("excused", "excused") })
        {
            all[$"attendance.{name}"] = Of(today, source);
        }

        foreach (var name in new[] { "billed", "collected", "not_due" })
        {
            all[$"fees.{name}"] = Of(money, "totals", name);
        }

        (all["fees.overdue"], all["fees.overdue_guardians"]) = (Of(arrears, "overdue"), Of(arrears, "guardians"));
        all["admission.seats_left"] = admission.GetProperty("seats").EnumerateArray().Sum(p => Of(p, "free"));
        foreach (var name in new[] { "sheets", "entries", "present", "absent", "late", "excused" })
        {
            all[$"period.{name}"] = Of(period, name);
        }

        return all;
    }

    private async Task<(JsonElement Dashboard, JsonElement Period)> GroupAsync(Session viewer) => (
        await GetAsync("/group/dashboard", viewer), await GetAsync($"/group/reports/attendance?from={Day(RiyadhToday.AddDays(-100))}&to={Day(RiyadhToday)}", viewer));

    private async Task EqualAsync(Session viewer, params Setup[] schools)
    {
        var (dashboard, period) = await GroupAsync(viewer);
        var reports = new List<Dictionary<string, decimal>>();
        foreach (var s in schools)
        {
            reports.Add(await FromReportsAsync(s));
        }

        foreach (var name in reports[0].Keys)
        {
            var parts = name.Split('.');
            decimal Shown(JsonElement figures, JsonElement row) => parts[0] == "period" ? Of(row, parts[1]) : Of(figures, parts);
            Assert.True(Shown(dashboard.GetProperty("totals"), period.GetProperty("totals")) == reports.Sum(r => r[name]), $"{name}: {Shown(dashboard.GetProperty("totals"), period.GetProperty("totals"))} is not {reports.Sum(r => r[name])}");
            foreach (var (s, own) in schools.Zip(reports))
            {
                var figures = dashboard.GetProperty("schools").EnumerateArray().Single(x => x.GetProperty("school_id").GetGuid() == s.School.TenantId).GetProperty("figures");
                var row = period.GetProperty("rows").EnumerateArray().Single(x => x.GetProperty("school_id").GetGuid() == s.School.TenantId);
                Assert.True(Shown(figures, row) == own[name], $"{name} of one school: {Shown(figures, row)} is not {own[name]}");
            }
        }

        Assert.True(Of(dashboard, "totals", "fees", "collected") > 0 && Of(dashboard, "totals", "fees", "overdue") > 0 && Of(period, "totals", "absent") > 0);
        Assert.Equal(Of(dashboard, "totals", "students", "enrolled"), dashboard.GetProperty("stages").EnumerateArray().Sum(s => Of(s, "enrolled")));
        Assert.Equal(Of(dashboard, "totals", "fees", "billed"), dashboard.GetProperty("installments").EnumerateArray().Sum(i => Of(i, "billed")));
        Assert.Equal(Of(dashboard, "totals", "fees", "collected"), dashboard.GetProperty("installments").EnumerateArray().Sum(i => Of(i, "collected")));
        Assert.Equal(Of(period, "totals", "entries"), period.GetProperty("days").EnumerateArray().Sum(d => Of(d, "entries")));
    }

    [Fact]
    public async Task The_numbers_of_a_group_are_the_sum_of_the_reports_of_its_schools()
    {
        var (a, section, girls) = await WorkingAsync(girls: 5, absentToday: 2);
        var (b, _, _) = await WorkingAsync(girls: 3, absentToday: 1);
        var (trial, outsider) = (await SetupAsync(live: false), await SetupAsync());
        await StudentAsync(trial, "طالبة في التجربة", "G5", Father(Flows.UniquePhone()));
        var group = await Api.CreateGroupAsync();
        var (_, manager) = await Api.GroupAdminAsync(group);
        var viewer = await Api.StaffAsync(manager, "group_viewer", kind: "group_staff");
        foreach (var s in new[] { a, b, trial })
        {
            await Api.LinkAsync(group, s.School);
        }

        await LinkedAsync(group, 3);
        // قبل أول إرسال: المدارس بأسمائها بلا أرقام
        var empty = await GetAsync("/group/dashboard", viewer);
        Assert.Equal((3, 0m, JsonValueKind.Null), (empty.GetProperty("schools").GetArrayLength(), Of(empty, "totals", "students", "enrolled"), empty.GetProperty("as_of").ValueKind));

        // مدرسة في التجربة لا ترسل، وتظهر بحالتها
        Assert.Equal(2, await FeedAsync(group));
        await EqualAsync(viewer, a, b);
        var shown = (await GroupAsync(viewer)).Dashboard.GetProperty("schools").EnumerateArray().ToDictionary(x => x.GetProperty("school_id").GetGuid());
        Assert.Equal(("sending", "trial"), (shown[a.School.TenantId].GetProperty("state").GetString(), shown[trial.School.TenantId].GetProperty("state").GetString()));
        Assert.Equal(JsonValueKind.Null, shown[trial.School.TenantId].GetProperty("figures").ValueKind);

        // وما تغيّر يصل في الدور التالي: تصحيح يوم سابق، ودفعة، وانسحاب
        await MarkAsync(a, section, [.. girls], 3, RiyadhToday.AddDays(-14));
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/students/{girls[4]}/withdrawal", new { effective_date = Day(RiyadhToday), reason_code = "relocation", fee_policy = "cancel_unissued" }, a.Admin), HttpStatusCode.OK);
        Assert.Equal(2, await FeedAsync(group));
        await EqualAsync(viewer, a, b);
        Assert.Equal(1, Of((await GroupAsync(viewer)).Dashboard, "totals", "students", "left_this_month"));

        // الملف بالأرقام نفسها
        var file = await Flows.GetAsync(Api.Sis, "/group/reports/excel?locale=ar", viewer);
        Assert.Equal(HttpStatusCode.OK, file.StatusCode);
        using (var workbook = new XLWorkbook(new MemoryStream(await file.Content.ReadAsByteArrayAsync(TestContext.Current.CancellationToken))))
        {
            var totals = (await GroupAsync(viewer)).Dashboard.GetProperty("totals");
            Assert.Equal(["المدارس", "الطلاب", "التحصيل", "الحضور"], workbook.Worksheets.Select(w => w.Name));
            var last = workbook.Worksheet("المدارس").LastRowUsed()!;
            Assert.Equal(("المجموعة", Of(totals, "students", "enrolled"), Of(totals, "fees", "billed"), Of(totals, "fees", "overdue")),
                (last.Cell(1).GetString(), (decimal)last.Cell(2).GetDouble(), last.Cell(9).GetValue<decimal>(), last.Cell(13).GetValue<decimal>()));
        }

        // لا اسم طالب ولا ولي أمر ولا معرّف في شيء مما أُرسل
        foreach (var table in new[] { "school_day", "school_day_stage", "school_day_installment", "attendance_day", "feed" })
        {
            var rows = string.Join('\n', await Host.SisDb.QueryAsync($"SELECT to_jsonb(x)::text FROM groups.{table} x WHERE tenant_id = '{group}'", r => r.GetString(0)));
            Assert.NotEmpty(rows);
            Assert.DoesNotContain(girls[0].ToString(), rows, StringComparison.Ordinal);
            Assert.DoesNotContain("القحطاني", rows, StringComparison.Ordinal);
        }

        // لموظفي المجموعة وحدهم: لا مدير مدرسة منها ولا من خارجها
        await Flows.ReadAsync(await Flows.GetAsync(Api.Sis, "/group/dashboard", a.Admin), HttpStatusCode.Forbidden);
        var (_, stranger) = await Api.GroupAdminAsync(await Api.CreateGroupAsync());
        Assert.Equal(0, (await GetAsync("/group/dashboard", stranger)).GetProperty("schools").GetArrayLength());
        Assert.Equal(0, Of(await GetAsync($"/group/dashboard?day={Day(RiyadhToday)}", stranger), "totals", "students", "enrolled"));
        Assert.Equal(0, await Host.SisDb.ScalarAsync($"SELECT count(*) FROM groups.feed WHERE school_tenant_id = '{outsider.School.TenantId}'"));
        await Flows.ReadAsync(await Flows.GetAsync(Api.Sis, "/group/reports/attendance?from=2024-01-01&to=2026-12-01", viewer), HttpStatusCode.BadRequest);

        // مدرسة غادرت: لا يصل منها شيء ولا تُحسب الآن، ويبقى ما كان يومها
        await Api.UnlinkAsync(group, b.School);
        await LinkedAsync(group, 2);
        Assert.Equal(1, await FeedAsync(group));
        await EqualNowAsync(viewer, a);
        var past = await GetAsync($"/group/dashboard?day={Day(RiyadhToday)}", viewer);
        Assert.Equal("left", past.GetProperty("schools").EnumerateArray().Single(x => x.GetProperty("school_id").GetGuid() == b.School.TenantId).GetProperty("state").GetString());
    }

    private async Task EqualNowAsync(Session viewer, Setup only)
    {
        var dashboard = await GetAsync("/group/dashboard", viewer);
        var own = await FromReportsAsync(only);
        Assert.Equal((own["students.enrolled"], own["fees.billed"], own["fees.overdue"]), (Of(dashboard, "totals", "students", "enrolled"), Of(dashboard, "totals", "fees", "billed"), Of(dashboard, "totals", "fees", "overdue")));
    }

    [Fact]
    public async Task Two_copies_of_the_service_never_send_the_same_school_together_and_one_failure_stops_nobody()
    {
        var (a, b) = (await SetupAsync(), await SetupAsync());
        var group = await Api.CreateGroupAsync();
        await Api.LinkAsync(group, a.School);
        await Api.LinkAsync(group, b.School);
        await LinkedAsync(group, 2);
        async Task<List<Guid>> TakeAsync() => await Host.SisDb.QueryAsync($"SELECT school_tenant_id FROM groups.take_due(now() - interval '10 minutes', '5 minutes', '{group}')", r => r.GetGuid(0));
        var taken = (await TakeAsync()).Concat(await TakeAsync()).ToList();
        Assert.Equal(new[] { a.School.TenantId, b.School.TenantId }.Order(), taken.Order());
        Assert.Empty(await TakeAsync()); // في المهلة
        await Host.SisDb.ExecuteAsync($"UPDATE groups.feed SET leased_until = now() - interval '1 second' WHERE tenant_id = '{group}' AND school_tenant_id = '{a.School.TenantId}'");
        Assert.Equal(1, await FeedAsync(group));
        Assert.Empty(await TakeAsync()); // أُرسلت، ولم يحن دورها التالي
        Assert.Equal(1, await Host.SisDb.ScalarAsync($"SELECT count(*) FROM groups.school_day WHERE tenant_id = '{group}'"));
    }
}
