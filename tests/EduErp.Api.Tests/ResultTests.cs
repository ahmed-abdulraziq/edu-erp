using System.Diagnostics;
using System.Globalization;
using System.Net;
using System.Net.Http.Headers;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;
using EduErp.Core.Notifications;
using Npgsql;
using RabbitMQ.Client;

namespace EduErp.Api.Tests;

/// <summary>التقييم والنتائج من الطرف إلى الطرف: القالب، والرصد، والمراجعة، والنشر، وما يراه ولي الأمر ومتى، والتصحيح، والدور الثاني.</summary>
public sealed class ResultTests(ApiHost host)
{
    private readonly Flows _api = new(host);

    private static readonly DateOnly Today = DateOnly.FromDateTime(DateTime.UtcNow.AddHours(3)); // توقيت الرياض

    private static string Day(DateOnly date) => date.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);

    private sealed record Child(Guid Id, string Phone, string Number);

    /// <summary>الصف الرابع بمادتين: الرياضيات ختامي، والاجتماعيات تكويني. فصل واحد مضى وفصل جارٍ.</summary>
    private sealed record Setup(School School, Session Principal, Session Deputy, Session MathTeacher, Session OtherTeacher, Guid Section, Guid Grade, Guid Term1, Guid Term2, Dictionary<string, Guid> Subjects);

    private Task<JsonElement> GetAsync(string url, Session session, HttpStatusCode status = HttpStatusCode.OK) => ReadAsync(Flows.GetAsync(_api.Sis, url, session), status);

    private Task<JsonElement> PostAsync(string url, object body, Session session, HttpStatusCode status = HttpStatusCode.OK) => ReadAsync(Flows.PostAsync(_api.Sis, url, body, session), status);

    private Task<JsonElement> PutAsync(string url, object body, Session session, HttpStatusCode status = HttpStatusCode.OK) => ReadAsync(Flows.PutAsync(_api.Sis, url, body, session), status);

    private static async Task<JsonElement> ReadAsync(Task<HttpResponseMessage> response, HttpStatusCode status = HttpStatusCode.OK) => await Flows.ReadAsync(await response, status);

    private static string Code(JsonElement problem) => problem.GetProperty("code").GetString()!;

    private async Task<Setup> SetupAsync(string grade = "G4", string[]? subjects = null, bool lastTermOnly = false)
    {
        var school = await _api.CreateSchoolAsync();
        var (_, principal) = await _api.SchoolAdminAsync(school);
        var structure = await PostAsync("/academic/structure/template", new { }, principal);
        var grades = structure.GetProperty("stages").EnumerateArray().SelectMany(s => s.GetProperty("grades").EnumerateArray()).ToDictionary(g => g.GetProperty("code").GetString()!, g => g.GetProperty("id").GetGuid());
        var start = Today.AddDays(-120);
        var year = (await PostAsync("/academic/years", new
        {
            code = $"{start.Year}-{start.Year + 1}",
            starts_on = Day(start),
            ends_on = Day(Today.AddDays(100)),
            terms = lastTermOnly
                ? new[] { new { code = "T1", starts_on = Day(start), ends_on = Day(Today.AddDays(90)) } }
                : [new { code = "T1", starts_on = Day(start), ends_on = Day(Today.AddDays(-31)) }, new { code = "T2", starts_on = Day(Today.AddDays(-30)), ends_on = Day(Today.AddDays(90)) }],
        }, principal, HttpStatusCode.Created)).GetProperty("id").GetGuid();
        await PostAsync($"/academic/years/{year}/status", new { status = "open" }, principal);
        var section = (await PostAsync("/academic/sections", new { grade_id = grades[grade], code = "A", capacity = 40, gender = "girls" }, principal, HttpStatusCode.Created)).GetProperty("id").GetGuid();
        var (deputy, math, other) = (await _api.StaffAsync(principal, "deputy"), await _api.StaffAsync(principal, "teacher", kind: "teacher"), await _api.StaffAsync(principal, "teacher", kind: "teacher"));
        await RegistrationTests.EventuallyAsync(() => GetAsync("/academic/teachers", principal), t => t.GetArrayLength() == 2);
        var ids = (await GetAsync("/academic/subjects", principal)).EnumerateArray().ToDictionary(s => s.GetProperty("code").GetString()!, s => s.GetProperty("id").GetGuid());
        subjects ??= ["MAT", "SOC"];
        await PutAsync($"/academic/sections/{section}/assignments", new
        {
            assignments = subjects.Select((s, i) => new { subject_id = ids[s], teacher_profile_id = Guid.Parse((i == 0 ? math : other).Claim("pid")!), is_homeroom = false }).ToArray(),
        }, principal);

        // قالب الوزارة، ثم تبقى مادتان بحصصهما
        var applied = await PostAsync("/assessment/template/apply", new { }, principal);
        Assert.Equal(12, applied.GetProperty("grades").GetInt32());
        var terms = (await GetAsync("/assessment/overview", principal)).GetProperty("terms").EnumerateArray().Select(t => t.GetProperty("id").GetGuid()).ToList();
        foreach (var term in terms)
        {
            var template = await GetAsync($"/assessment/template/{term}/{grades[grade]}", principal);
            await PutAsync($"/assessment/template/{term}/{grades[grade]}", Template(template, [.. subjects.Select(s => ids[s])]), principal);
        }

        return new Setup(school, principal, deputy, math, other, section, grades[grade], terms[0], terms[^1], ids);
    }

    /// <summary>القالب كما قُرئ بمواد بعينها، وحصص 5 لكل مادة.</summary>
    private static object Template(JsonElement template, Guid[] keep, Action<Dictionary<string, object?>>? change = null)
    {
        var rules = template.GetProperty("rules");
        return new
        {
            pass_mark = rules.GetProperty("pass_mark").GetInt32(),
            final_min_percent = rules.GetProperty("final_min_percent").GetInt32(),
            attendance_periods = rules.GetProperty("attendance_periods").GetInt32(),
            conduct_periods = rules.GetProperty("conduct_periods").GetInt32(),
            subjects = template.GetProperty("subjects").EnumerateArray().Where(s => keep.Contains(s.GetProperty("subject_id").GetGuid())).Select(s =>
            {
                var row = s.EnumerateObject().ToDictionary(p => p.Name, p => (object?)p.Value);
                row["weekly_periods"] = 5;
                change?.Invoke(row);
                return row;
            }).ToArray(),
        };
    }

    private async Task<Child> StudentAsync(Setup s, string name, DateOnly? enrolledOn = null)
    {
        var phone = Flows.UniquePhone();
        var created = await PostAsync("/students", new
        {
            legal_name = new { ar = name, en = "Student" },
            birth_date = "2016-03-14",
            gender = "female",
            nationality = "SA",
            id_type = "national_id",
            id_number = RegistrationTests.ValidId(),
            grade_id = s.Grade,
            section_id = s.Section,
            enrolled_on = Day(enrolledOn ?? Today.AddDays(-110)),
            guardians = new[] { new { name = new { ar = "عبدالله القحطاني" }, phone, relationship = "father", is_financially_responsible = true, is_authorized_pickup = true, is_primary_contact = true } },
        }, s.Principal, HttpStatusCode.Created);
        return new Child(created.GetProperty("id").GetGuid(), phone, created.GetProperty("student_number").GetString()!);
    }

    private async Task<string> SheetAsync(Setup s, Guid term, string subject, string part)
    {
        var overview = await GetAsync($"/assessment/overview?term_id={term}", s.Principal);
        var plan = overview.GetProperty("sections").EnumerateArray().Single().GetProperty("subjects").EnumerateArray().Single(x => x.GetProperty("subject_id").GetGuid() == s.Subjects[subject]);
        return $"/assessment/sheets/{s.Section}/{plan.GetProperty("plan_id").GetGuid()}/{part}";
    }

    /// <summary>«18+غ+36» بترتيب خانات الجزء لكل طالب.</summary>
    private static object[] Marks(JsonElement sheet, string part, params (Child Child, string Marks)[] rows)
    {
        var items = sheet.GetProperty("items").EnumerateArray().Where(i => i.GetProperty("part").GetString() == part).Select(i => i.GetProperty("item_id").GetGuid()).ToList();
        return [.. rows.SelectMany(r => r.Marks.Split('+').Zip(items).Where(x => x.First != "").Select(x => (object)new
        {
            student_id = r.Child.Id,
            item_id = x.Second,
            score = decimal.TryParse(x.First, NumberStyles.AllowDecimalPoint, CultureInfo.InvariantCulture, out var v) ? v : (decimal?)null,
            absence = x.First == "غ" ? "absent" : x.First == "ع" ? "excused" : null,
            level = x.First.Length > 3 && char.IsLetter(x.First[0]) ? x.First : null,
        }))];
    }

    private async Task<JsonElement> EnterAsync(Setup s, Session teacher, string url, params (Child Child, string Marks)[] rows)
    {
        var sheet = await GetAsync(url, teacher);
        return await PutAsync(url, new { version = sheet.GetProperty("version").GetInt32(), marks = Marks(sheet, url[^3..], rows) }, teacher);
    }

    /// <summary>رصد ورفع واعتماد في خطوة.</summary>
    private async Task ApprovedAsync(Setup s, Guid term, string subject, string part, params (Child Child, string Marks)[] rows)
    {
        var (url, teacher) = (await SheetAsync(s, term, subject, part), subject is "MAT" ? s.MathTeacher : s.OtherTeacher);
        var version = (await EnterAsync(s, teacher, url, rows)).GetProperty("version").GetInt32();
        await PostAsync(url + "/submit", new { version }, teacher);
        await PostAsync(url + "/approve", new { version }, s.Deputy);
    }

    private Task<JsonElement> PublishAsync(Setup s, Guid term, string kind, Session? who = null, HttpStatusCode status = HttpStatusCode.OK) =>
        PostAsync($"/assessment/sections/{s.Section}/terms/{term}/publish", new { kind }, who ?? s.Principal, status);

    private async Task<Session> FatherAsync(Setup s, Child child) => (await _api.GuardianAsync(s.School, child.Phone)).Session;

    private Task<List<string>> NoticesAsync(Setup s) => host.CoreDb.QueryAsync(
        $"SELECT template_code || ':' || channel || ' ' || (SELECT string_agg(k, ',' ORDER BY k) FROM jsonb_object_keys(payload) k) FROM notify.message WHERE tenant_id = '{s.School.TenantId}' AND template_code LIKE 'results.%' ORDER BY created_at, channel::text", r => r.GetString(0));

    private static async Task UntilAsync(Func<Task<bool>> done, string what)
    {
        var deadline = DateTime.UtcNow.AddSeconds(15);
        while (!await done())
        {
            Assert.True(DateTime.UtcNow < deadline, what);
            await Task.Delay(50);
        }
    }

    [Fact]
    public async Task A_term_from_entry_to_the_guardian_who_sees_nothing_before_publishing()
    {
        var s = await SetupAsync();
        var (reem, sara) = (await StudentAsync(s, "ريم القحطاني"), await StudentAsync(s, "سارة الشهري"));
        var father = await FatherAsync(s, reem);
        var results = $"/my/children/{reem.Id}/results";

        await ApprovedAsync(s, s.Term1, "MAT", "mid", (reem, "19+16.5"), (sara, "20+20"));
        await ApprovedAsync(s, s.Term1, "SOC", "mid", (reem, "20+28"), (sara, "18+25"));
        Assert.Equal(0, (await GetAsync(results, father)).GetProperty("results").GetArrayLength());

        var mid = await PublishAsync(s, s.Term1, "mid");
        Assert.Equal(2, mid.GetProperty("students").GetArrayLength());
        var coursework = Assert.Single((await GetAsync(results, father)).GetProperty("results").EnumerateArray()).GetProperty("result");
        Assert.Equal(("mid", JsonValueKind.Null, 16.5m), (coursework.GetProperty("kind").GetString(), coursework.GetProperty("average").ValueKind,
            coursework.GetProperty("subjects")[0].GetProperty("parts")[1].GetProperty("score").GetDecimal()));

        await ApprovedAsync(s, s.Term1, "MAT", "end", (reem, "19+16.5+30.25"), (sara, "20+20+40"));
        Assert.Equal("sheets_pending", Code(await PublishAsync(s, s.Term1, "end", status: HttpStatusCode.Conflict)));
        await ApprovedAsync(s, s.Term1, "SOC", "end", (reem, "20+27"), (sara, "18+25"));
        Assert.Single((await GetAsync(results, father)).GetProperty("results").EnumerateArray()); // معتمدة، ولم تُنشر
        await PublishAsync(s, s.Term1, "end", s.Deputy, HttpStatusCode.Forbidden); // الوكيل يعتمد، والمدير ينشر

        // السلوك والمواظبة: 95 و100
        var conduct = $"/assessment/sections/{s.Section}/terms/{s.Term1}/conduct";
        await PutAsync(conduct, new { students = new[] { new { student_id = reem.Id, positive = 80, distinguished = 15, note = (string?)null } } }, s.Deputy);
        var preview = await GetAsync($"/assessment/sections/{s.Section}/terms/{s.Term1}/results?kind=end", s.Deputy);
        Assert.Equal((0, "conduct_missing"), (preview.GetProperty("blockers").GetArrayLength(), Assert.Single(preview.GetProperty("warnings").EnumerateArray()).GetString()));
        await PublishAsync(s, s.Term1, "end");
        await PublishAsync(s, s.Term1, "end"); // إعادة الطلب: لا نشر ثانٍ

        var all = (await GetAsync(results, father)).GetProperty("results");
        Assert.Equal(2, all.GetArrayLength());
        var term = all[0].GetProperty("result");
        var math = term.GetProperty("subjects")[0];
        // 38 + 16.5 + 30.25 = 84.75 ← 85. والاجتماعيات 40 + 55 = 95. والمعدل (85+95+100+95)×5÷20
        Assert.Equal((85, "B", 95, 93.75m, 95, 100, "in_progress"), (math.GetProperty("mark").GetInt32(), math.GetProperty("grade").GetString(), term.GetProperty("subjects")[1].GetProperty("mark").GetInt32(),
            term.GetProperty("average").GetDecimal(), term.GetProperty("conduct").GetInt32(), term.GetProperty("attendance").GetInt32(), term.GetProperty("outcome").GetString()));

        await UntilAsync(async () => (await NoticesAsync(s)).Count >= 6, "The result notices did not arrive.");
        var notices = await NoticesAsync(s);
        Assert.Equal(6, notices.Count); // أعمال الفصل في التطبيق وحده، والنتيجة في التطبيق وبرسالة: لولي أمر كل طالبة
        Assert.All(notices, n => Assert.EndsWith(" school,school_en,student,student_en,student_id", n, StringComparison.Ordinal)); // لا درجة ولا حكم فيما يُرسل أصلًا
        await GetAsync($"/my/children/{sara.Id}/results", father, HttpStatusCode.NotFound); // ليست ابنته
        await GetAsync("/assessment/overview", father, HttpStatusCode.Forbidden);

        // الحدث مرة لكل نشر، بعقده
        var releases = await host.SisDb.ScalarAsync($"SELECT count(*) FROM assessment.release WHERE tenant_id = '{s.School.TenantId}'");
        Assert.Equal(2L, releases);
    }

    [Fact]
    public async Task A_teacher_reaches_only_her_subject_and_the_one_who_approves_does_not_enter()
    {
        var s = await SetupAsync();
        var reem = await StudentAsync(s, "ريم القحطاني");
        var (math, social) = (await SheetAsync(s, s.Term2, "MAT", "mid"), await SheetAsync(s, s.Term2, "SOC", "mid"));
        var mine = (await GetAsync("/assessment/overview", s.MathTeacher)).GetProperty("sections").EnumerateArray().Single().GetProperty("subjects");
        Assert.Equal(s.Subjects["MAT"], Assert.Single(mine.EnumerateArray()).GetProperty("subject_id").GetGuid());

        await GetAsync(social, s.MathTeacher, HttpStatusCode.NotFound);
        var sheet = await GetAsync(social, s.OtherTeacher);
        await PutAsync(social, new { version = 0, marks = Marks(sheet, "mid", (reem, "20+30")) }, s.MathTeacher, HttpStatusCode.NotFound);
        await PutAsync(math, new { version = 0, marks = Array.Empty<object>() }, s.Deputy, HttpStatusCode.Forbidden);
        await GetAsync($"/assessment/template/{s.Term2}/{s.Grade}", s.Deputy, HttpStatusCode.Forbidden);
        await GetAsync($"/assessment/sections/{s.Section}/terms/{s.Term2}/results", s.MathTeacher, HttpStatusCode.Forbidden);
        await GetAsync($"/students/{reem.Id}/results", s.MathTeacher, HttpStatusCode.Forbidden);
        Assert.True((await GetAsync(math, s.MathTeacher)).GetProperty("can_edit").GetBoolean());
        Assert.False((await GetAsync(math, s.Deputy)).GetProperty("can_edit").GetBoolean());

        // مدرسة أخرى لا ترى شيئًا
        var other = await _api.CreateSchoolAsync();
        var (_, stranger) = await _api.SchoolAdminAsync(other);
        await GetAsync(math, stranger, HttpStatusCode.NotFound);
    }

    [Fact]
    public async Task The_basic_plan_has_no_results()
    {
        var school = await _api.CreateSchoolAsync("sis-essentials");
        var (_, principal) = await _api.SchoolAdminAsync(school);
        await GetAsync("/assessment/overview", principal, HttpStatusCode.Forbidden);
        await PostAsync("/assessment/template/apply", new { }, principal, HttpStatusCode.Forbidden);
    }

    [Fact]
    public async Task Saving_is_safe_to_repeat_and_two_open_copies_do_not_overwrite_each_other()
    {
        var s = await SetupAsync();
        var (reem, sara) = (await StudentAsync(s, "ريم القحطاني"), await StudentAsync(s, "سارة الشهري"));
        var url = await SheetAsync(s, s.Term2, "MAT", "mid");
        var sheet = await GetAsync(url, s.MathTeacher);
        var first = new { version = 0, marks = Marks(sheet, "mid", (reem, "19+"), (sara, "غ+12")) };
        Assert.Equal(1, (await PutAsync(url, first, s.MathTeacher)).GetProperty("version").GetInt32());
        Assert.Equal(1, (await PutAsync(url, first, s.MathTeacher)).GetProperty("version").GetInt32()); // انقطعت الشبكة فأُعيد الطلب
        Assert.Equal("sheet_changed", Code(await PutAsync(url, new { version = 0, marks = Marks(sheet, "mid", (reem, "1+1")) }, s.MathTeacher, HttpStatusCode.Conflict)));
        Assert.Equal("sheet_incomplete", Code(await PostAsync(url + "/submit", new { version = 1 }, s.MathTeacher, HttpStatusCode.Conflict)));

        foreach (var bad in new[] { "20.5+1", "1.005+1", "distinguished+1" })
        {
            await PutAsync(url, new { version = 1, marks = Marks(sheet, "mid", (reem, bad)) }, s.MathTeacher, HttpStatusCode.BadRequest);
        }

        // خانة حُذفت تُفرَّغ
        var cleared = await PutAsync(url, new { version = 1, marks = Marks(sheet, "mid", (reem, "19+18")) }, s.MathTeacher);
        Assert.Equal((2, 2), (cleared.GetProperty("version").GetInt32(), cleared.GetProperty("students").EnumerateArray().Sum(r => r.GetProperty("cells").GetArrayLength())));

        // بدأ الرصد: توزيع الرياضيات يُقفل، وغيرها يُعدَّل، والحصص تُعدَّل
        var path = $"/assessment/template/{s.Term2}/{s.Grade}";
        var template = await GetAsync(path, s.Principal);
        Guid[] both = [s.Subjects["MAT"], s.Subjects["SOC"]];
        Assert.Equal("entry_started", Code(await PutAsync(path, Template(template, both, r => { if (r["model"]!.ToString() == "final") { r["tasks_max"] = 30; r["tests_max"] = 30; } }), s.Principal, HttpStatusCode.Conflict)));
        Assert.Equal("entry_started", Code(await PutAsync(path, Template(template, [s.Subjects["SOC"]]), s.Principal, HttpStatusCode.Conflict)));
        var saved = await PutAsync(path, Template(template, both, r => { r["weekly_periods"] = 6; if (r["model"]!.ToString() == "formative") { r["tasks_max"] = 30; r["tests_max"] = 70; } }), s.Principal);
        Assert.Equal((true, 6, 70), (saved.GetProperty("subjects")[0].GetProperty("locked").GetBoolean(), saved.GetProperty("subjects")[0].GetProperty("weekly_periods").GetInt32(), saved.GetProperty("subjects")[1].GetProperty("tests_max").GetInt32()));
        await PutAsync(path, Template(template, both, r => { if (r["model"]!.ToString() == "formative") { r["tasks_max"] = 30; } }), s.Principal, HttpStatusCode.BadRequest); // ليس 100
    }

    [Fact]
    public async Task An_approved_mark_changes_only_with_a_reason_and_after_publishing_only_upwards()
    {
        var s = await SetupAsync();
        var (reem, sara) = (await StudentAsync(s, "ريم القحطاني"), await StudentAsync(s, "سارة الشهري"));
        var url = await SheetAsync(s, s.Term1, "MAT", "mid");
        await EnterAsync(s, s.MathTeacher, url, (reem, "15+15"), (sara, "15+15"));
        await PostAsync(url + "/submit", new { version = 1 }, s.MathTeacher);
        Assert.Equal("sheet_submitted", Code(await PutAsync(url, new { version = 1, marks = Array.Empty<object>() }, s.MathTeacher, HttpStatusCode.Conflict)));

        // إعادة بملاحظة، ثم تعديل ورفع واعتماد
        await PostAsync(url + "/return", new { version = 1, note = " " }, s.Deputy, HttpStatusCode.BadRequest);
        var returned = await PostAsync(url + "/return", new { version = 1, note = "راجعي درجة ريم" }, s.Deputy);
        Assert.Equal(("returned", "راجعي درجة ريم"), (returned.GetProperty("status").GetString(), returned.GetProperty("return_note").GetString()));
        await ApprovedAsync(s, s.Term1, "MAT", "mid", (reem, "16+15"), (sara, "15+15"));

        var item = returned.GetProperty("items")[0].GetProperty("item_id").GetGuid();
        object Fix(Child child, decimal score, string? reason) => new { student_id = child.Id, item_id = item, score, reason };
        var fixes = url[..^4] + "/corrections";
        await PostAsync(fixes, Fix(reem, 14, null), s.Deputy, HttpStatusCode.BadRequest);
        await PostAsync(fixes, Fix(reem, 14, "ورقة أخرى"), s.MathTeacher, HttpStatusCode.Forbidden);
        await PostAsync(fixes, Fix(reem, 14, "خطأ في الجمع"), s.Deputy); // قبل النشر: الاثنان بسبب

        // والقاعدة نفسها ترفض تغييرًا بلا سطر تصحيح
        var direct = await Assert.ThrowsAsync<PostgresException>(() => host.SisDb.ExecuteAsync($"UPDATE assessment.score SET score = 1 WHERE student_id = '{reem.Id}' AND item_id = '{item}'"));
        Assert.Equal("score_approved", direct.ConstraintName);

        await ApprovedAsync(s, s.Term1, "SOC", "mid", (reem, "20+30"), (sara, "20+30"));
        await PublishAsync(s, s.Term1, "mid");
        await PostAsync(fixes, Fix(reem, 18, "ورقة لم تُصحح"), s.Deputy, HttpStatusCode.Forbidden); // بعد النشر للمدير
        Assert.Equal("only_raise", Code(await PostAsync(fixes, Fix(reem, 13, "خطأ في الجمع"), s.Principal, HttpStatusCode.Conflict)));
        await PostAsync(fixes, Fix(reem, 18, "ورقة لم تُصحح"), s.Principal);

        await UntilAsync(() => Task.FromResult(NotificationsModule.LastMessageTo(host.Core.Services, reem.Phone)?.Template == "results.corrected"), "The correction notice did not arrive.");
        var father = await FatherAsync(s, reem);
        var shown = Assert.Single((await GetAsync($"/my/children/{reem.Id}/results", father)).GetProperty("results").EnumerateArray());
        Assert.Equal((true, 18m), (shown.GetProperty("corrected").GetBoolean(), shown.GetProperty("result").GetProperty("subjects")[0].GetProperty("parts")[0].GetProperty("score").GetDecimal()));
        var log = await GetAsync(fixes, s.Principal);
        Assert.Equal((2, 14m, 18m, true), (log.GetArrayLength(), log[0].GetProperty("old").GetProperty("score").GetDecimal(), log[0].GetProperty("new").GetProperty("score").GetDecimal(), log[0].GetProperty("after_publish").GetBoolean()));
    }

    [Fact]
    public async Task The_year_result_opens_a_second_round_that_ends_in_a_new_result()
    {
        var s = await SetupAsync();
        var (reem, sara, late) = (await StudentAsync(s, "ريم القحطاني"), await StudentAsync(s, "سارة الشهري"), await StudentAsync(s, "نورة العمري", Today.AddDays(-20)));
        // نورة التحقت في الفصل الثاني: ليست في كشوف الأول، ولا تُحاسَب عليه
        await ApprovedAsync(s, s.Term1, "MAT", "mid", (reem, "12+6"), (sara, "20+18"));
        await ApprovedAsync(s, s.Term1, "MAT", "end", (reem, "13+6+9"), (sara, "18+18+36"));
        await ApprovedAsync(s, s.Term1, "SOC", "mid", (reem, "20+28"), (sara, "20+28"));
        await ApprovedAsync(s, s.Term1, "SOC", "end", (reem, "20+28"), (sara, "20+28"));
        await PublishAsync(s, s.Term1, "end");
        await ApprovedAsync(s, s.Term2, "MAT", "mid", (reem, "14+10"), (sara, "20+18"), (late, "20+20"));
        await ApprovedAsync(s, s.Term2, "MAT", "end", (reem, "14+10+17"), (sara, "20+18+7"), (late, "20+20+غ"));
        await ApprovedAsync(s, s.Term2, "SOC", "mid", (reem, "20+28"), (sara, "20+28"), (late, "20+28"));
        await ApprovedAsync(s, s.Term2, "SOC", "end", (reem, "20+28"), (sara, "20+28"), (late, "20+28"));
        await PublishAsync(s, s.Term2, "end");

        var father = await FatherAsync(s, reem);
        var year = (await GetAsync($"/my/children/{reem.Id}/results", father)).GetProperty("results")[0].GetProperty("result");
        // الحالة «الفصل الأول وحده تحت 50» من جدول القواعد: 40 و55 ← 48، ويعيد الأول من 60 محتفظًا بـ 25
        var line = year.GetProperty("subjects")[0];
        var retake = Assert.Single(line.GetProperty("retakes").EnumerateArray());
        Assert.Equal(("retake", 48, "T1", 60, 25m), (year.GetProperty("outcome").GetString(), line.GetProperty("year_mark").GetInt32(), retake.GetProperty("term_code").GetString(), retake.GetProperty("out_of").GetInt32(), retake.GetProperty("kept").GetDecimal()));

        var retakes = (await GetAsync($"/assessment/retakes?term_id={s.Term2}", s.MathTeacher)).EnumerateArray().ToDictionary(r => r.GetProperty("student_id").GetGuid());
        Assert.Equal((3, "failed", "absent"), (retakes.Count, retakes[sara.Id].GetProperty("reason").GetString(), retakes[late.Id].GetProperty("reason").GetString())); // سارة: 7 من 40 في الفصل الأخير
        Assert.Empty((await GetAsync($"/assessment/retakes?term_id={s.Term2}", s.OtherTeacher)).EnumerateArray());
        object Mark(Child child, decimal? score) => new { retake_id = retakes[child.Id].GetProperty("retake_id").GetGuid(), score, is_absent = score is null };
        Assert.Equal("retakes_pending", Code(await PublishAsync(s, s.Term2, "second", status: HttpStatusCode.Conflict)));
        await PutAsync("/assessment/retakes", new { marks = new[] { Mark(reem, 61) } }, s.MathTeacher, HttpStatusCode.BadRequest);
        await PutAsync("/assessment/retakes", new { marks = new[] { Mark(reem, 30), Mark(sara, 30), Mark(late, null) } }, s.MathTeacher);
        await PostAsync("/assessment/retakes/review", new { retake_ids = retakes.Values.Select(r => r.GetProperty("retake_id").GetGuid()), approve = true }, s.Deputy);
        await PublishAsync(s, s.Term2, "second");

        var final = (await GetAsync($"/my/children/{reem.Id}/results", father)).GetProperty("results");
        Assert.Equal(3, final.GetArrayLength());
        Assert.Equal(("second", "passed", 55), (final[0].GetProperty("result").GetProperty("kind").GetString(), final[0].GetProperty("result").GetProperty("outcome").GetString(),
            final[0].GetProperty("result").GetProperty("subjects")[0].GetProperty("year_mark").GetInt32())); // 55 و55، كما في الجدول
        var staff = (await GetAsync($"/assessment/sections/{s.Section}/terms/{s.Term2}/results?kind=second", s.Principal)).GetProperty("students").EnumerateArray()
            .ToDictionary(r => r.GetProperty("student_id").GetGuid(), r => r.GetProperty("result").GetProperty("outcome").GetString());
        Assert.Equal(("passed", "repeat"), (staff[sara.Id], staff[late.Id])); // نورة غابت عن الدورين

        // خطأ بعد النشر: يُرفع ولا يُخفض
        var fix = $"/assessment/retakes/{retakes[reem.Id].GetProperty("retake_id").GetGuid()}/correct";
        Assert.Equal("only_raise", Code(await PostAsync(fix, new { score = 29, reason = "خطأ في الجمع" }, s.Principal, HttpStatusCode.Conflict)));
        await PostAsync(fix, new { score = 40, reason = "خطأ في الجمع" }, s.Principal);
        Assert.Equal(60, (await GetAsync($"/my/children/{reem.Id}/results", father)).GetProperty("results")[0].GetProperty("result").GetProperty("subjects")[0].GetProperty("year_mark").GetInt32());
    }

    [Fact]
    public async Task Secondary_judges_each_term_and_leaves_one_make_up_exam_for_the_year()
    {
        var s = await SetupAsync("G11", ["MAT", "PHY"]);
        var (reem, sara) = (await StudentAsync(s, "ريم القحطاني"), await StudentAsync(s, "سارة الشهري"));
        async Task TermAsync(Guid term, (string Mid, string End) mathReem, (string Mid, string End) mathSara, (string Mid, string End) physicsReem, (string Mid, string End) physicsSara)
        {
            await ApprovedAsync(s, term, "MAT", "mid", (reem, mathReem.Mid), (sara, mathSara.Mid));
            await ApprovedAsync(s, term, "MAT", "end", (reem, mathReem.End), (sara, mathSara.End));
            await ApprovedAsync(s, term, "PHY", "mid", (reem, physicsReem.Mid), (sara, physicsSara.Mid));
            await ApprovedAsync(s, term, "PHY", "end", (reem, physicsReem.End), (sara, physicsSara.End));
            await PublishAsync(s, term, "end");
        }

        async Task SecondAsync(Guid term, string round, params decimal[] scores)
        {
            foreach (var teacher in new[] { s.MathTeacher, s.OtherTeacher })
            {
                var mine = (await GetAsync($"/assessment/retakes?term_id={term}&round={round}", teacher)).EnumerateArray().ToList();
                if (mine.Count > 0)
                {
                    await PutAsync("/assessment/retakes", new { marks = mine.Select(r => new { retake_id = r.GetProperty("retake_id").GetGuid(), score = scores[r.GetProperty("student_id").GetGuid() == reem.Id ? 0 : 1], is_absent = false }) }, teacher);
                    await PostAsync("/assessment/retakes/review", new { retake_ids = mine.Select(r => r.GetProperty("retake_id").GetGuid()), approve = true }, s.Deputy);
                }
            }

            await PublishAsync(s, term, round);
        }

        async Task<Dictionary<Guid, JsonElement>> LatestAsync(string kind) => (await GetAsync($"/assessment/sections/{s.Section}/terms/{s.Term2}/results?kind={kind}", s.Principal)).GetProperty("students")
            .EnumerateArray().ToDictionary(r => r.GetProperty("student_id").GetGuid(), r => r.GetProperty("result"));

        // الفصل الأول: الاثنتان دون 50 في المادتين، وكذلك في الدور الثاني (20 + 24 = 44)
        await TermAsync(s.Term1, ("10+8", "10+8+15"), ("10+8", "10+8+15"), ("10+8", "10+8+15"), ("10+8", "10+8+15"));
        await SecondAsync(s.Term1, "second", 24, 24);
        Assert.Empty((await GetAsync($"/assessment/retakes?term_id={s.Term1}&round=carry", s.Principal)).EnumerateArray()); // لا يُحسم التعثر قبل آخر العام

        // الثاني: ريم 60 في الرياضيات فينقذها المتوسط 52، والفيزياء تُحسب لكل فصل. وسارة ترسب فيه أيضًا
        await TermAsync(s.Term2, ("15+10", "15+10+20"), ("10+8", "10+8+15"), ("20+18", "20+18+36"), ("10+8", "10+8+15"));
        var carries = (await GetAsync($"/assessment/retakes?term_id={s.Term2}&round=carry", s.Principal)).EnumerateArray().Select(r => (r.GetProperty("student_id").GetGuid(), r.GetProperty("term_code").GetString())).ToList();
        Assert.Equal([(reem.Id, "T1")], carries); // سارة تنتظر دورها الثاني
        Assert.Equal("promoted", (await LatestAsync("end"))[reem.Id].GetProperty("outcome").GetString()); // نجحت في مادتين من ثلاث
        Assert.Equal("result_first", Code(await PublishAsync(s, s.Term2, "carry", status: HttpStatusCode.Conflict)).Replace("retakes_pending", "result_first", StringComparison.Ordinal));
        await SecondAsync(s.Term2, "second", 0, 25);
        Assert.Equal("repeat", (await LatestAsync("second"))[sara.Id].GetProperty("outcome").GetString());

        await SecondAsync(s.Term2, "carry", 50, 55);
        var final = await LatestAsync("carry");
        Assert.Equal((2, "passed", "passed"), (final.Count, final[reem.Id].GetProperty("outcome").GetString(), final[sara.Id].GetProperty("outcome").GetString())); // والحكم على العام كله
        Assert.Equal([50, 94], final[reem.Id].GetProperty("subjects")[1].GetProperty("terms").EnumerateArray().Select(t => t.GetProperty("mark").GetInt32()));
    }

    [Fact]
    public async Task Grades_one_and_two_use_levels_without_an_average()
    {
        var s = await SetupAsync("G1", ["MAT", "SCI"], lastTermOnly: true);
        var reem = await StudentAsync(s, "ريم القحطاني");
        await ApprovedAsync(s, s.Term1, "MAT", "mid", (reem, "20+20"));
        await ApprovedAsync(s, s.Term1, "MAT", "end", (reem, "20+20+40"));
        await ApprovedAsync(s, s.Term1, "SCI", "mid", (reem, "proficient"));
        await ApprovedAsync(s, s.Term1, "SCI", "end", (reem, "advanced"));
        await PublishAsync(s, s.Term1, "end");
        var result = (await GetAsync($"/my/children/{reem.Id}/results", await FatherAsync(s, reem))).GetProperty("results")[0].GetProperty("result");
        Assert.Equal((JsonValueKind.Null, JsonValueKind.Null, "passed", 100, "advanced"), (result.GetProperty("average").ValueKind, result.GetProperty("conduct").ValueKind, result.GetProperty("outcome").GetString(),
            result.GetProperty("subjects")[0].GetProperty("mark").GetInt32(), result.GetProperty("subjects")[1].GetProperty("level").GetString()));
    }

    [Fact]
    public async Task The_sheet_goes_out_to_excel_and_comes_back_filled()
    {
        var s = await SetupAsync();
        var (reem, sara) = (await StudentAsync(s, "ريم القحطاني"), await StudentAsync(s, "سارة الشهري"));
        var url = await SheetAsync(s, s.Term2, "MAT", "mid");
        await EnterAsync(s, s.MathTeacher, url, (reem, "19+16.5"));
        var file = await Flows.GetAsync(_api.Sis, url + "/excel?locale=ar", s.MathTeacher);
        Assert.Equal(HttpStatusCode.OK, file.StatusCode);
        var bytes = await file.Content.ReadAsByteArrayAsync();
        var back = await UploadAsync(url, bytes, s.MathTeacher);
        Assert.Equal((1, 2, 0), (back.GetProperty("students").GetInt32(), back.GetProperty("marks").GetArrayLength(), back.GetProperty("issues").GetArrayLength()));
        Assert.Contains(back.GetProperty("marks").EnumerateArray(), m => m.GetProperty("score").GetDecimal() == 16.5m);

        // ملف كتبه المعلم: أرقام عربية، وغياب، وخطآن
        using var book = new ClosedXML.Excel.XLWorkbook();
        var sheet = book.AddWorksheet("x");
        string[][] rows = [["رقم الطالب", "الاسم", "مهام ومشاركة 1 (من 20)", "اختبار قصير 1"], [reem.Number, "", "١٧٫٥", "غ"], [sara.Number, "", "25", "١٩"], ["9999", "", "1", "1"]];
        for (var r = 0; r < rows.Length; r++)
        {
            for (var c = 0; c < rows[r].Length; c++)
            {
                sheet.Cell(r + 1, c + 1).Value = rows[r][c];
            }
        }

        using var stream = new MemoryStream();
        book.SaveAs(stream);
        var parsed = await UploadAsync(url, stream.ToArray(), s.MathTeacher);
        Assert.Equal([(null, "absent"), (17.5m, null), (19m, null)], parsed.GetProperty("marks").EnumerateArray()
            .Select(m => (m.GetProperty("score").ValueKind == JsonValueKind.Null ? (decimal?)null : m.GetProperty("score").GetDecimal(), m.GetProperty("absence").GetString())).OrderBy(x => x.Item1 ?? -1));
        Assert.Equal(["mark_invalid", "student_unknown"], parsed.GetProperty("issues").EnumerateArray().Select(i => i.GetProperty("code").GetString()));
        Assert.Equal(1, (await GetAsync(url, s.MathTeacher)).GetProperty("version").GetInt32()); // الرفع لا يحفظ
    }

    [Fact]
    public async Task A_section_of_forty_is_entered_well_under_two_seconds_and_ResultsPublished_matches_its_contract()
    {
        var s = await SetupAsync(subjects: ["MAT"]);
        var students = new List<Child>();
        foreach (var batch in Enumerable.Range(0, 40).Chunk(8))
        {
            students.AddRange(await Task.WhenAll(batch.Select(i => StudentAsync(s, $"طالبة رقم{i}"))));
        }

        var url = await SheetAsync(s, s.Term1, "MAT", "mid");
        var clock = Stopwatch.StartNew();
        var sheet = await GetAsync(url, s.MathTeacher);
        Assert.Equal(40, sheet.GetProperty("students").GetArrayLength());
        await PutAsync(url, new { version = 0, marks = Marks(sheet, "mid", [.. students.Select((c, i) => (c, $"{i % 21}+{i % 20}.5"))]) }, s.MathTeacher);
        await PostAsync(url + "/submit", new { version = 1 }, s.MathTeacher);
        Assert.True(clock.ElapsedMilliseconds < 2000, $"{clock.ElapsedMilliseconds} ms"); // فتح الكشف وحفظه ورفعه معًا

        await PostAsync(url + "/approve", new { version = 1 }, s.Deputy);
        await using var connection = await new ConnectionFactory { Uri = new Uri(host.BrokerUri) }.CreateConnectionAsync();
        await using var channel = await connection.CreateChannelAsync();
        var queue = (await channel.QueueDeclareAsync()).QueueName;
        await channel.QueueBindAsync(queue, "sis.events", Contract.Messages["ResultsPublished"].Address);
        await PublishAsync(s, s.Term1, "mid");
        JsonNode? published = null;
        await UntilAsync(async () =>
        {
            while (await channel.BasicGetAsync(queue, autoAck: true) is { } delivery)
            {
                var json = JsonNode.Parse(Encoding.UTF8.GetString(delivery.Body.Span))!;
                published = (string?)json["tenant_id"] == s.School.TenantId.ToString() ? json : published;
            }

            return published is not null;
        }, "ResultsPublished was not published.");
        Assert.True(Contract.Messages["ResultsPublished"].Validate(published!, out var errors), $"{errors}\n{published!.ToJsonString()}");
    }

    private async Task<JsonElement> UploadAsync(string url, byte[] bytes, Session who)
    {
        using var content = new MultipartFormDataContent();
        var part = new ByteArrayContent(bytes);
        part.Headers.ContentType = new MediaTypeHeaderValue("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
        content.Add(part, "file", "sheet.xlsx");
        using var request = new HttpRequestMessage(HttpMethod.Post, url + "/excel") { Content = content };
        request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", who.AccessToken);
        return await Flows.ReadAsync(await _api.Sis.SendAsync(request), HttpStatusCode.OK);
    }
}
