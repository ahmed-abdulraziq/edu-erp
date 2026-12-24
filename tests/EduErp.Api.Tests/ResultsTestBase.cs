using System.Diagnostics;
using System.Globalization;
using System.Net;
using System.Text.Json;

namespace EduErp.Api.Tests;

/// <summary>مدرسة بصف ومادتين وفصلين، ومن يرصد ويعتمد وينشر فيها، لاختبارات النتائج وما يُبنى عليها.</summary>
public abstract class ResultsTestBase(ApiHost host)
{
    private protected Flows Api { get; } = new(host);

    protected ApiHost Host { get; } = host;

    protected static DateOnly Today { get; } = DateOnly.FromDateTime(DateTime.UtcNow.AddHours(3)); // توقيت الرياض

    protected static string Day(DateOnly date) => date.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);

    internal sealed record Child(Guid Id, string Phone, string Number);

    /// <summary>الصف الرابع بمادتين: الرياضيات ختامي، والاجتماعيات تكويني. فصل واحد مضى وفصل جارٍ.</summary>
    internal sealed record Setup(School School, Session Principal, Session Deputy, Session MathTeacher, Session OtherTeacher, Guid Section, Guid Grade, Guid Term1, Guid Term2, Dictionary<string, Guid> Subjects);

    private protected Task<JsonElement> GetAsync(string url, Session session, HttpStatusCode status = HttpStatusCode.OK) => ReadAsync(Flows.GetAsync(Api.Sis, url, session), status);

    private protected Task<JsonElement> PostAsync(string url, object body, Session session, HttpStatusCode status = HttpStatusCode.OK) => ReadAsync(Flows.PostAsync(Api.Sis, url, body, session), status);

    private protected Task<JsonElement> PutAsync(string url, object body, Session session, HttpStatusCode status = HttpStatusCode.OK) => ReadAsync(Flows.PutAsync(Api.Sis, url, body, session), status);

    private protected static async Task<JsonElement> ReadAsync(Task<HttpResponseMessage> response, HttpStatusCode status = HttpStatusCode.OK) => await Flows.ReadAsync(await response, status);

    protected static string Code(JsonElement problem) => problem.GetProperty("code").GetString()!;

    private protected async Task<Setup> SetupAsync(string grade = "G4", string[]? subjects = null, bool lastTermOnly = false)
    {
        var school = await Api.CreateSchoolAsync();
        var (_, principal) = await Api.SchoolAdminAsync(school);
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
        var (deputy, math, other) = (await Api.StaffAsync(principal, "deputy"), await Api.StaffAsync(principal, "teacher", kind: "teacher"), await Api.StaffAsync(principal, "teacher", kind: "teacher"));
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
    protected static object Template(JsonElement template, Guid[] keep, Action<Dictionary<string, object?>>? change = null)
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

    private protected async Task<Child> StudentAsync(Setup s, string name, DateOnly? enrolledOn = null)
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

    private protected async Task<string> SheetAsync(Setup s, Guid term, string subject, string part)
    {
        var overview = await GetAsync($"/assessment/overview?term_id={term}", s.Principal);
        var plan = overview.GetProperty("sections").EnumerateArray().Single().GetProperty("subjects").EnumerateArray().Single(x => x.GetProperty("subject_id").GetGuid() == s.Subjects[subject]);
        return $"/assessment/sheets/{s.Section}/{plan.GetProperty("plan_id").GetGuid()}/{part}";
    }

    /// <summary>«18+غ+36» بترتيب خانات الجزء لكل طالب.</summary>
    private protected static object[] Marks(JsonElement sheet, string part, params (Child Child, string Marks)[] rows)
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

    private protected async Task<JsonElement> EnterAsync(Setup s, Session teacher, string url, params (Child Child, string Marks)[] rows)
    {
        var sheet = await GetAsync(url, teacher);
        return await PutAsync(url, new { version = sheet.GetProperty("version").GetInt32(), marks = Marks(sheet, url[^3..], rows) }, teacher);
    }

    /// <summary>رصد ورفع واعتماد في خطوة.</summary>
    private protected async Task ApprovedAsync(Setup s, Guid term, string subject, string part, params (Child Child, string Marks)[] rows)
    {
        var (url, teacher) = (await SheetAsync(s, term, subject, part), subject is "MAT" ? s.MathTeacher : s.OtherTeacher);
        var version = (await EnterAsync(s, teacher, url, rows)).GetProperty("version").GetInt32();
        await PostAsync(url + "/submit", new { version }, teacher);
        await PostAsync(url + "/approve", new { version }, s.Deputy);
    }

    private protected Task<JsonElement> PublishAsync(Setup s, Guid term, string kind, Session? who = null, HttpStatusCode status = HttpStatusCode.OK) =>
        PostAsync($"/assessment/sections/{s.Section}/terms/{term}/publish", new { kind }, who ?? s.Principal, status);

    private protected async Task<Session> FatherAsync(Setup s, Child child) => (await Api.GuardianAsync(s.School, child.Phone)).Session;

    private protected Task<List<string>> NoticesAsync(Setup s) => Host.CoreDb.QueryAsync(
        $"SELECT template_code || ':' || channel || ' ' || (SELECT string_agg(k, ',' ORDER BY k) FROM jsonb_object_keys(payload) k) FROM notify.message WHERE tenant_id = '{s.School.TenantId}' AND template_code LIKE 'results.%' ORDER BY created_at, channel::text", r => r.GetString(0));

    protected static async Task UntilAsync(Func<Task<bool>> done, string what)
    {
        var deadline = DateTime.UtcNow.AddSeconds(15);
        while (!await done())
        {
            Assert.True(DateTime.UtcNow < deadline, what);
            await Task.Delay(50);
        }
    }
}
