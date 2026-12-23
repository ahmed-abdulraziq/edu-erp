using System.Diagnostics;
using System.Globalization;
using System.Net;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;
using EduErp.Core.Notifications;
using RabbitMQ.Client;

namespace EduErp.Api.Tests;

/// <summary>الحضور اليومي: من يسجّل ماذا، والحفظ والتعديل، وإشعار الغياب من الطرف إلى الطرف، وما يراه ولي الأمر والإدارة.</summary>
public sealed class AttendanceTests(ApiHost host)
{
    private readonly Flows _api = new(host);

    private static readonly DateOnly Today = DateOnly.FromDateTime(DateTime.UtcNow.AddHours(3)); // توقيت الرياض

    private static string Day(DateOnly date) => date.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);

    private sealed record Child(Guid Id, string Phone);

    private sealed record Setup(School School, Session Admin, Session Teacher, Guid TeacherProfile, Guid Girls, Guid Boys, Dictionary<string, Guid> Grades);

    private Task<JsonElement> GetAsync(string url, Session session, HttpStatusCode status = HttpStatusCode.OK) => ReadAsync(Flows.GetAsync(_api.Sis, url, session), status);

    private static async Task<JsonElement> ReadAsync(Task<HttpResponseMessage> response, HttpStatusCode status = HttpStatusCode.OK) => await Flows.ReadAsync(await response, status);

    /// <summary>عام حول اليوم، وشعبتا بنات وبنين، ومعلمة رائدة لشعبة البنات وحدها.</summary>
    private async Task<Setup> SetupAsync()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var start = Today.AddDays(-100);
        var (_, grades) = await Academy.OpenYearAsync(_api, admin, $"{start.Year}-{start.Year + 1}", Day(start), Day(Today.AddDays(150)));
        var girls = (await Academy.SectionAsync(_api, admin, grades["G4"], "4A", 40, "girls")).GetProperty("id").GetGuid();
        var boys = (await Academy.SectionAsync(_api, admin, grades["G4"], "4B", 40, "boys")).GetProperty("id").GetGuid();
        var teacher = await _api.StaffAsync(admin, "teacher", kind: "teacher");
        var profile = Guid.Parse(teacher.Claim("pid")!);
        await RegistrationTests.EventuallyAsync(() => GetAsync("/academic/teachers", admin), t => t.GetArrayLength() == 1);
        await AssignAsync(admin, girls, profile, homeroom: true);
        return new Setup(school, admin, teacher, profile, girls, boys, grades);
    }

    private async Task AssignAsync(Session admin, Guid section, Guid teacher, bool homeroom)
    {
        Guid? subject = homeroom ? null : (await GetAsync("/academic/subjects", admin)).EnumerateArray().First().GetProperty("id").GetGuid();
        await ReadAsync(Flows.PutAsync(_api.Sis, $"/academic/sections/{section}/assignments",
            new { assignments = new[] { new { subject_id = subject, teacher_profile_id = teacher, is_homeroom = homeroom } } }, admin));
    }

    private async Task<Child> StudentAsync(Setup s, Guid section, string name, string gender = "female", DateOnly? enrolledOn = null)
    {
        var phone = Flows.UniquePhone();
        var created = await ReadAsync(Flows.PostAsync(_api.Sis, "/students", new
        {
            legal_name = new { ar = name, en = "Reem Alqahtani" },
            birth_date = "2016-03-14",
            gender,
            nationality = "SA",
            id_type = "national_id",
            id_number = RegistrationTests.ValidId(),
            grade_id = s.Grades["G4"],
            section_id = section,
            enrolled_on = Day(enrolledOn ?? Today.AddDays(-90)),
            guardians = new[] { new { name = new { ar = "عبدالله القحطاني" }, phone, relationship = "father", is_financially_responsible = true, is_authorized_pickup = true, is_primary_contact = true } },
        }, s.Admin), HttpStatusCode.Created);
        return new Child(created.GetProperty("id").GetGuid(), phone);
    }

    private Task<JsonElement> SheetAsync(Session who, Guid section, DateOnly? date = null, HttpStatusCode status = HttpStatusCode.OK) =>
        GetAsync($"/attendance/sections/{section}/days/{Day(date ?? Today)}", who, status);

    private Task<HttpResponseMessage> PutAsync(Session who, Guid section, int? version, IEnumerable<(Guid Student, string Status, int? Minutes)> marks, DateOnly? date = null) =>
        Flows.PutAsync(_api.Sis, $"/attendance/sections/{section}/days/{Day(date ?? Today)}",
            new { version, marks = marks.Select(m => new { student_id = m.Student, status = m.Status, minutes_late = m.Minutes }).ToArray() }, who);

    private static int? Version(JsonElement sheet) => sheet.GetProperty("version").ValueKind == JsonValueKind.Null ? null : sheet.GetProperty("version").GetInt32();

    private static async Task<string> RefusedAsync(Task<HttpResponseMessage> response, HttpStatusCode status = HttpStatusCode.Conflict) => RegistrationTests.Code(await ReadAsync(response, status));

    private string? LastSms(string phone) => NotificationsModule.LastMessageTo(host.Core.Services, phone) is { } m && m.Template.StartsWith("attendance.", StringComparison.Ordinal)
        ? $"{m.Template}|{m.Parameters["student"]}|{m.Parameters["status"]}" : null;

    private Task<List<string>> NoticesAsync(Setup s) => host.CoreDb.QueryAsync(
        $"SELECT template_code || ':' || channel FROM notify.message WHERE tenant_id = '{s.School.TenantId}' AND template_code LIKE 'attendance.%' ORDER BY created_at, channel::text", r => r.GetString(0));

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
    public async Task The_teacher_records_the_section_and_the_guardian_of_the_absent_student_is_told_at_once()
    {
        var s = await SetupAsync();
        var (reem, sara, late) = (await StudentAsync(s, s.Girls, "ريم القحطاني"), await StudentAsync(s, s.Girls, "سارة القحطاني"), await StudentAsync(s, s.Girls, "هند القحطاني"));
        var mine = await GetAsync("/attendance/sections", s.Teacher);
        var section = Assert.Single(mine.GetProperty("sections").EnumerateArray());
        Assert.Equal((s.Girls, 3, false, true), (section.GetProperty("section_id").GetGuid(), section.GetProperty("students").GetInt32(), section.GetProperty("recorded").GetBoolean(), section.GetProperty("can_record").GetBoolean()));

        var sheet = await SheetAsync(s.Teacher, s.Girls);
        Assert.Null(Version(sheet));
        Assert.Equal(Today.DayOfWeek is not (DayOfWeek.Friday or DayOfWeek.Saturday), sheet.GetProperty("is_school_day").GetBoolean()); // عام بلا فصول مُدخلة
        Assert.All(sheet.GetProperty("students").EnumerateArray(), x => Assert.Equal(JsonValueKind.Null, x.GetProperty("status").ValueKind));
        var saved = await ReadAsync(PutAsync(s.Teacher, s.Girls, null, [(reem.Id, "absent", null), (sara.Id, "present", null), (late.Id, "late", 18)]));
        Assert.Equal((1, 1, 0), (Version(saved), saved.GetProperty("absent_notified").GetInt32(), saved.GetProperty("absent_without_guardian").GetInt32()));

        // بلا تشغيل يدوي لأي مهمة: الحفظ وحده يوصل الإشعار
        await UntilAsync(async () => (await NoticesAsync(s)).Count == 3, "The absence notice did not arrive.");
        Assert.Equal("attendance.absent|ريم|حاضرة", LastSms(reem.Phone));
        Assert.Null(LastSms(sara.Phone));
        Assert.Null(LastSms(late.Phone)); // التأخر في التطبيق وحده
        Assert.Equal(["attendance.absent:in_app", "attendance.absent:sms", "attendance.late:in_app"], (await NoticesAsync(s)).Order());

        var (_, _, father) = await _api.GuardianAsync(s.School, reem.Phone);
        var today = await GetAsync("/my/attendance/today", father);
        var child = Assert.Single(today.GetProperty("children").EnumerateArray());
        Assert.Equal((reem.Id, "absent"), (child.GetProperty("student_id").GetGuid(), child.GetProperty("status").GetString()));
        var days = await GetAsync($"/my/children/{reem.Id}/attendance", father);
        Assert.Equal((1, 1), (days.GetProperty("counts").GetProperty("days").GetInt32(), days.GetProperty("counts").GetProperty("absent").GetInt32()));
        await GetAsync($"/my/children/{sara.Id}/attendance", father, HttpStatusCode.NotFound); // ليست ابنته
        await GetAsync("/attendance/sections", father, HttpStatusCode.Forbidden);
    }

    [Fact]
    public async Task A_correction_reaches_the_guardian_once_and_saving_the_same_thing_changes_nothing()
    {
        var s = await SetupAsync();
        var (reem, sara) = (await StudentAsync(s, s.Girls, "ريم القحطاني"), await StudentAsync(s, s.Girls, "سارة القحطاني"));
        await ReadAsync(PutAsync(s.Teacher, s.Girls, null, [(reem.Id, "absent", null), (sara.Id, "present", null)]));
        await UntilAsync(async () => (await NoticesAsync(s)).Count == 2, "The absence notice did not arrive.");

        // الشبكة انقطعت قبل الرد فأعاد الجوال الطلب نفسه بإصداره القديم
        Assert.Equal(1, Version(await ReadAsync(PutAsync(s.Teacher, s.Girls, null, [(reem.Id, "absent", null), (sara.Id, "present", null)]))));
        // ومن فتح الكشف قبل الحفظ لا يمحو ما حُفظ بعده
        Assert.Equal("attendance_changed", await RefusedAsync(PutAsync(s.Admin, s.Girls, null, [(reem.Id, "present", null), (sara.Id, "present", null)])));

        var edited = await ReadAsync(PutAsync(s.Teacher, s.Girls, 1, [(reem.Id, "late", 25), (sara.Id, "present", null)]));
        Assert.Equal((2, 0), (Version(edited), edited.GetProperty("absent_notified").GetInt32()));
        await UntilAsync(async () => (await NoticesAsync(s)).Count == 4, "The correction did not arrive.");
        Assert.Equal("attendance.corrected|ريم|متأخرة", LastSms(reem.Phone));

        await ReadAsync(PutAsync(s.Teacher, s.Girls, 2, [(reem.Id, "excused", null), (sara.Id, "present", null)])); // يعرف أنها ليست غائبة: لا رسالة ثالثة
        await ReadAsync(PutAsync(s.Teacher, s.Girls, 3, [(reem.Id, "absent", null), (sara.Id, "present", null)]));
        await UntilAsync(async () => (await NoticesAsync(s)).Count == 6, "The second absence did not arrive.");
        Assert.Equal("attendance.absent|ريم|حاضرة", LastSms(reem.Phone));

        var versions = await host.SisDb.QueryAsync($"SELECT aggregate_version FROM platform.outbox WHERE tenant_id = '{s.School.TenantId}' AND event_type = 'AttendanceRecorded' ORDER BY 1", r => r.GetInt32(0));
        Assert.True(versions.Count == 0 || versions.SequenceEqual([1, 2, 3, 4]), string.Join(',', versions)); // أو نشرها المُرحّل وحذفها
    }

    [Fact]
    public async Task Each_one_records_what_is_theirs_to_record()
    {
        var s = await SetupAsync();
        var (girl, boy) = (await StudentAsync(s, s.Girls, "ريم القحطاني"), await StudentAsync(s, s.Boys, "فيصل القحطاني", "male"));

        // شعبة ليست للمعلمة كأنها غير موجودة، ولا ملفات طلاب
        await SheetAsync(s.Teacher, s.Boys, status: HttpStatusCode.NotFound);
        Assert.Equal(HttpStatusCode.NotFound, (await PutAsync(s.Teacher, s.Boys, null, [(boy.Id, "present", null)])).StatusCode);
        await GetAsync("/students", s.Teacher, HttpStatusCode.Forbidden);
        await GetAsync($"/students/{girl.Id}/attendance", s.Teacher, HttpStatusCode.Forbidden);

        // معلمة مادة في شعبة لها رائد: ترى ولا تسجّل
        var other = await _api.StaffAsync(s.Admin, "teacher", kind: "teacher");
        await RegistrationTests.EventuallyAsync(() => GetAsync("/academic/teachers", s.Admin), t => t.GetArrayLength() == 2);
        var subject = (await GetAsync("/academic/subjects", s.Admin)).EnumerateArray().First().GetProperty("id").GetGuid();
        await ReadAsync(Flows.PutAsync(_api.Sis, $"/academic/sections/{s.Girls}/assignments", new
        {
            assignments = new object[]
            {
                new { teacher_profile_id = s.TeacherProfile, is_homeroom = true },
                new { subject_id = subject, teacher_profile_id = Guid.Parse(other.Claim("pid")!), is_homeroom = false },
            },
        }, s.Admin));
        Assert.False((await SheetAsync(other, s.Girls)).GetProperty("section").GetProperty("can_record").GetBoolean());
        Assert.Equal("homeroom_records", await RefusedAsync(PutAsync(other, s.Girls, null, [(girl.Id, "present", null)])));

        // المعلمة يومها وحده؛ والإدارة تصحح ما سبق، ولا أحد يسجّل الغد
        var yesterday = Today.AddDays(-1);
        Assert.Equal("day_closed", await RefusedAsync(PutAsync(s.Teacher, s.Girls, null, [(girl.Id, "absent", null)], yesterday)));
        await ReadAsync(PutAsync(s.Admin, s.Girls, null, [(girl.Id, "absent", null)], yesterday));
        Assert.Equal("future_day", await RefusedAsync(PutAsync(s.Admin, s.Girls, null, [(girl.Id, "present", null)], Today.AddDays(1))));
        Assert.Equal("outside_year", await RefusedAsync(PutAsync(s.Admin, s.Girls, null, [(girl.Id, "present", null)], Today.AddDays(-101))));
        // يوم قديم يُسجَّل بلا إشعار
        await ReadAsync(PutAsync(s.Admin, s.Girls, null, [(girl.Id, "absent", null)], Today.AddDays(-30)));
        await UntilAsync(async () => (await NoticesAsync(s)).Count >= 2, "Yesterday's absence notice did not arrive.");
        Assert.Equal(1L, await host.SisDb.ScalarAsync($"SELECT count(*) FROM attendance.notice WHERE tenant_id = '{s.School.TenantId}'"));

        // الإدارة: كل الشعب التي فيها طلاب، وما لم يُسجّل منها، وملف الطالب
        await ReadAsync(PutAsync(s.Admin, s.Boys, null, [(boy.Id, "late", 7)]));
        var day = await GetAsync("/attendance/sections", s.Admin);
        var totals = day.GetProperty("totals");
        Assert.Equal((2, 1, 1, 1), (totals.GetProperty("sections").GetInt32(), totals.GetProperty("recorded_sections").GetInt32(), totals.GetProperty("attended").GetInt32(), totals.GetProperty("late").GetInt32()));
        var history = await GetAsync($"/students/{girl.Id}/attendance?from={Day(Today.AddDays(-60))}", s.Admin);
        Assert.Equal((2, Day(yesterday)), (history.GetProperty("counts").GetProperty("absent").GetInt32(), history.GetProperty("last_absent").GetString()));

        // والمسجّل يعرض ولا يسجّل، ومدرسة أخرى لا ترى شيئًا
        var registrar = await _api.StaffAsync(s.Admin, "registrar");
        Assert.False((await SheetAsync(registrar, s.Girls)).GetProperty("section").GetProperty("can_record").GetBoolean());
        Assert.Equal(HttpStatusCode.Forbidden, (await PutAsync(registrar, s.Girls, null, [(girl.Id, "present", null)])).StatusCode);
        var (_, stranger) = await _api.SchoolAdminAsync(await _api.CreateSchoolAsync());
        await SheetAsync(stranger, s.Girls, status: HttpStatusCode.NotFound);
    }

    [Fact]
    public async Task The_sheet_is_saved_whole_or_not_at_all()
    {
        var s = await SetupAsync();
        var (reem, sara) = (await StudentAsync(s, s.Girls, "ريم القحطاني"), await StudentAsync(s, s.Girls, "سارة القحطاني"));
        Assert.Equal("roster_changed", await RefusedAsync(PutAsync(s.Teacher, s.Girls, null, [(reem.Id, "present", null)])));
        foreach (var bad in new (Guid, string, int?)[][] { [], [(reem.Id, "present", null), (reem.Id, "absent", null)], [(reem.Id, "late", null), (sara.Id, "present", null)], [(reem.Id, "present", 5), (sara.Id, "present", null)], [(reem.Id, "gone", null), (sara.Id, "present", null)] })
        {
            await ReadAsync(PutAsync(s.Teacher, s.Girls, null, bad), HttpStatusCode.BadRequest);
        }

        Assert.Equal(0L, await host.SisDb.ScalarAsync($"SELECT count(*) FROM attendance.session WHERE tenant_id = '{s.School.TenantId}'"));
        await ReadAsync(PutAsync(s.Teacher, s.Girls, null, [(reem.Id, "present", null), (sara.Id, "present", null)]));

        // طالبة انضمت بعد التسجيل تظهر بلا حالة، ومن خرجت اليوم ليست في كشفه
        var hind = await StudentAsync(s, s.Girls, "هند القحطاني", enrolledOn: Today);
        await ReadAsync(Flows.PostAsync(_api.Sis, $"/students/{sara.Id}/withdrawal", new { effective_date = Day(Today), reason_code = "relocation" }, s.Admin));
        var sheet = await SheetAsync(s.Teacher, s.Girls);
        Assert.Equal([(reem.Id, "present"), (hind.Id, null)], sheet.GetProperty("students").EnumerateArray().Select(x => (x.GetProperty("student_id").GetGuid(), x.GetProperty("status").GetString())));
        var saved = await ReadAsync(PutAsync(s.Teacher, s.Girls, 1, [(reem.Id, "present", null), (hind.Id, "present", null)]));
        Assert.Equal(2, saved.GetProperty("section").GetProperty("present").GetInt32());
    }

    [Fact]
    public async Task Two_devices_saving_together_leave_one_session()
    {
        var s = await SetupAsync();
        var reem = await StudentAsync(s, s.Girls, "ريم القحطاني");
        var results = await Task.WhenAll(PutAsync(s.Teacher, s.Girls, null, [(reem.Id, "absent", null)]), PutAsync(s.Admin, s.Girls, null, [(reem.Id, "present", null)]));
        Assert.Equal([HttpStatusCode.OK, HttpStatusCode.Conflict], results.Select(r => r.StatusCode).Order());
        Assert.Equal(1, Version(await SheetAsync(s.Teacher, s.Girls)));
    }

    [Fact]
    public async Task A_section_of_forty_is_recorded_well_under_two_seconds_and_AttendanceRecorded_matches_its_contract()
    {
        var s = await SetupAsync();
        var students = new List<Child>();
        foreach (var batch in Enumerable.Range(0, 40).Chunk(8))
        {
            students.AddRange(await Task.WhenAll(batch.Select(i => StudentAsync(s, s.Girls, $"طالبة رقم{i}"))));
        }

        await using var connection = await new ConnectionFactory { Uri = new Uri(host.BrokerUri) }.CreateConnectionAsync();
        await using var channel = await connection.CreateChannelAsync();
        var queue = (await channel.QueueDeclareAsync()).QueueName;
        await channel.QueueBindAsync(queue, "sis.events", Contract.Messages["AttendanceRecorded"].Address);

        var clock = Stopwatch.StartNew();
        var sheet = await SheetAsync(s.Teacher, s.Girls);
        Assert.Equal(40, sheet.GetProperty("students").GetArrayLength());
        await ReadAsync(PutAsync(s.Teacher, s.Girls, null, students.Select((c, i) => (c.Id, i % 10 == 0 ? "absent" : i % 10 == 1 ? "late" : "present", i % 10 == 1 ? (int?)12 : null))));
        Assert.True(clock.ElapsedMilliseconds < 2000, $"{clock.ElapsedMilliseconds} ms"); // فتح الكشف وحفظه معًا

        var events = new List<JsonNode>();
        await UntilAsync(async () =>
        {
            while (await channel.BasicGetAsync(queue, autoAck: true) is { } delivery)
            {
                var json = JsonNode.Parse(Encoding.UTF8.GetString(delivery.Body.Span))!;
                if ((string?)json["tenant_id"] == s.School.TenantId.ToString())
                {
                    events.Add(json);
                }
            }

            return events.Count > 0;
        }, "AttendanceRecorded was not published.");
        var recorded = Assert.Single(events); // حدث واحد للشعبة
        Assert.True(Contract.Messages["AttendanceRecorded"].Validate(recorded, out var errors), $"{errors}\n{recorded.ToJsonString()}");
        Assert.Equal(40, recorded["data"]!["entries"]!.AsArray().Count);
        await UntilAsync(async () => (await NoticesAsync(s)).Count(n => n == "attendance.absent:sms") == 4, "Four absence messages.");
    }

    private static bool Weekend => Today.DayOfWeek is DayOfWeek.Friday or DayOfWeek.Saturday;

    [Fact]
    public async Task The_office_reminds_the_teacher_of_a_late_section_once_and_it_lands_in_the_portal_inbox()
    {
        var s = await SetupAsync();
        await StudentAsync(s, s.Girls, "ريم القحطاني");
        await StudentAsync(s, s.Boys, "فهد القحطاني", "male"); // شعبة بلا معلم

        Assert.Equal("07:30:00", (await GetAsync("/attendance/settings", s.Admin)).GetProperty("record_by").GetString());
        await ReadAsync(Flows.PutAsync(_api.Sis, "/attendance/settings", new { record_by = "23:00:00" }, s.Admin), HttpStatusCode.BadRequest);
        await ReadAsync(Flows.PutAsync(_api.Sis, "/attendance/settings", new { record_by = "05:00:00" }, s.Admin));
        Assert.Equal(HttpStatusCode.Forbidden, (await Flows.PostAsync(_api.Sis, "/attendance/reminders", new { }, s.Teacher)).StatusCode);

        var before = DateTime.UtcNow.AddHours(3).TimeOfDay - TimeSpan.FromHours(5);
        var girls = (await GetAsync("/attendance/sections", s.Admin)).GetProperty("sections").EnumerateArray().Single(x => x.GetProperty("section_id").GetGuid() == s.Girls);
        if (Weekend || before < TimeSpan.FromMinutes(1))
        {
            Assert.Equal(JsonValueKind.Null, girls.GetProperty("minutes_late").ValueKind);
        }
        else
        {
            Assert.InRange(girls.GetProperty("minutes_late").GetInt32(), (int)before.TotalMinutes, (int)before.TotalMinutes + 1);
        }

        if (Weekend)
        {
            Assert.Equal("not_school_day", await RefusedAsync(Flows.PostAsync(_api.Sis, "/attendance/reminders", new { }, s.Admin)));
            return;
        }

        static (int, int, int, int) Result(JsonElement r) =>
            (r.GetProperty("reminded").GetInt32(), r.GetProperty("recently_reminded").GetInt32(), r.GetProperty("without_teacher").GetInt32(), r.GetProperty("not_sent").GetInt32());
        // موظفان يضغطان معًا: رسالة واحدة
        var both = await Task.WhenAll(Enumerable.Range(0, 2).Select(_ => ReadAsync(Flows.PostAsync(_api.Sis, "/attendance/reminders", new { }, s.Admin))));
        Assert.Equal([(0, 1, 1, 0), (1, 0, 1, 0)], both.Select(Result).Order());
        Assert.NotEqual(JsonValueKind.Null, (await GetAsync("/attendance/sections", s.Admin)).GetProperty("sections").EnumerateArray()
            .Single(x => x.GetProperty("section_id").GetGuid() == s.Girls).GetProperty("reminded_at").ValueKind);

        var inbox = await ReadAsync(Flows.GetAsync(_api.Core, "/me/notifications", s.Teacher));
        var note = Assert.Single(inbox.GetProperty("items").EnumerateArray());
        Assert.Equal((1, "attendance.reminder", s.Girls), (inbox.GetProperty("unread").GetInt32(), note.GetProperty("template").GetString(), note.GetProperty("refs").GetProperty("section_id").GetGuid()));

        // سُجّلت: لا تذكير
        var sheet = await SheetAsync(s.Teacher, s.Girls);
        await ReadAsync(PutAsync(s.Teacher, s.Girls, null, sheet.GetProperty("students").EnumerateArray().Select(x => (x.GetProperty("student_id").GetGuid(), "present", (int?)null))));
        Assert.Equal((0, 0, 0, 0), Result(await ReadAsync(Flows.PostAsync(_api.Sis, "/attendance/reminders", new { section_ids = new[] { s.Girls } }, s.Admin))));
    }

    [Fact]
    public async Task The_report_counts_every_recorded_day_once_and_lists_the_most_absent()
    {
        var s = await SetupAsync();
        var (reem, sara) = (await StudentAsync(s, s.Girls, "ريم القحطاني"), await StudentAsync(s, s.Girls, "سارة القحطاني"));
        var fahd = await StudentAsync(s, s.Boys, "فهد القحطاني", "male");
        string[] statuses = ["present", "absent", "late", "excused"];
        var told = new List<(Guid Student, string Status)>();
        for (var back = 9; back >= 5; back--)
        {
            var day = Today.AddDays(-back);
            (Guid, string, int?) Mark(Guid student, string status)
            {
                told.Add((student, status));
                return (student, status, status == "late" ? 5 : null);
            }

            await ReadAsync(PutAsync(s.Admin, s.Girls, null, [Mark(reem.Id, back > 5 ? "absent" : "late"), Mark(sara.Id, statuses[back % 4])], day));
            await ReadAsync(PutAsync(s.Admin, s.Boys, null, [Mark(fahd.Id, "present")], day));
        }

        var report = await GetAsync("/reports/attendance", s.Admin);
        var totals = report.GetProperty("totals");
        int Told(string status) => told.Count(t => t.Status == status);
        Assert.Equal((3, 10, told.Count, Told("present"), Told("absent"), Told("late"), Told("excused")),
            (totals.GetProperty("students").GetInt32(), totals.GetProperty("sheets").GetInt32(), totals.GetProperty("entries").GetInt32(), totals.GetProperty("present").GetInt32(),
                totals.GetProperty("absent").GetInt32(), totals.GetProperty("late").GetInt32(), totals.GetProperty("excused").GetInt32()));
        Assert.Equal(told.Count, Assert.Single(report.GetProperty("rows").EnumerateArray()).GetProperty("entries").GetInt32());
        var top = Assert.Single(report.GetProperty("most_absent").EnumerateArray());
        Assert.Equal((reem.Id, 4, 1, 5, "4A"), (top.GetProperty("student_id").GetGuid(), top.GetProperty("absent").GetInt32(), top.GetProperty("late").GetInt32(), top.GetProperty("recorded").GetInt32(), top.GetProperty("section").GetString()));

        // طالبة سُجّلت في شعبتين في يوم واحد: الأحدث (حاضرة) وحده يُحسب، لا غيابها قبله
        await host.SisDb.ExecuteAsync($"""
            INSERT INTO student.placement (tenant_id, enrollment_id, academic_year_id, campus_unit_id, grade_id, section_id, valid_from, valid_to, reason)
                SELECT p.tenant_id, p.enrollment_id, p.academic_year_id, p.campus_unit_id, p.grade_id, '{s.Boys}', p.valid_from - 2, p.valid_from - 1, p.reason FROM student.placement p JOIN student.enrollment e ON e.id = p.enrollment_id WHERE e.student_id = '{sara.Id}';
            INSERT INTO attendance.entry (tenant_id, session_id, student_id, status)
                SELECT tenant_id, id, '{sara.Id}', 'present' FROM attendance.session WHERE section_id = '{s.Boys}' AND session_date = '{Day(Today.AddDays(-9))}'
            """);
        Assert.Equal(told.Count, (await GetAsync("/reports/attendance", s.Admin)).GetProperty("totals").GetProperty("entries").GetInt32());

        var excel = await Flows.GetAsync(_api.Sis, $"/reports/attendance/excel?from={Day(Today.AddDays(-9))}&to={Day(Today)}", s.Admin);
        using var book = new ClosedXML.Excel.XLWorkbook(await excel.Content.ReadAsStreamAsync());
        Assert.Equal((2, Told("absent") - 1), (book.Worksheets.Count, book.Worksheet(1).LastRowUsed()!.Cell(6).GetValue<int>()));
        Assert.Equal(HttpStatusCode.Forbidden, (await Flows.GetAsync(_api.Sis, "/reports/attendance", s.Teacher)).StatusCode);
    }
}
