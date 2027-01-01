using System.Globalization;
using System.Net;
using System.Text.Json;
using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Sis.Attendance;
using EduErp.Sis.Contracts;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging.Abstractions;

namespace EduErp.Api.Tests;

/// <summary>تقويم المدرسة: الإجازات وأيام الدراسة، وما يصمت في يوم الإجازة، والتذكير الآلي، وتنبيه الغياب بلا عذر. أيام الدراسة والغياب تُطابق حسابًا مستقلًا هنا.</summary>
public sealed class CalendarTests(ApiHost host)
{
    private readonly Flows _api = new(host);

    private static readonly DateOnly Today = DateOnly.FromDateTime(DateTime.UtcNow.AddHours(3)); // توقيت الرياض

    private static bool Weekend(DateOnly d) => d.DayOfWeek is DayOfWeek.Friday or DayOfWeek.Saturday;

    private static string Day(DateOnly date) => date.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);

    private async Task<JsonElement> GetAsync(string url, Session session, HttpStatusCode status = HttpStatusCode.OK) => await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, url, session), status);

    private static async Task<JsonElement> ReadAsync(Task<HttpResponseMessage> response, HttpStatusCode status = HttpStatusCode.OK) => await Flows.ReadAsync(await response, status);

    private static DateOnly Date(JsonElement e, string field) => DateOnly.ParseExact(e.GetProperty(field).GetString()!, "yyyy-MM-dd", CultureInfo.InvariantCulture);

    private static object Holiday(string name, DateOnly from, DateOnly to, string kind = "school") => new { name = new { ar = name }, kind, starts_on = Day(from), ends_on = Day(to) };

    private Task<HttpResponseMessage> AddAsync(Session who, Guid year, params object[] holidays) => Flows.PostAsync(_api.Sis, $"/academic/years/{year}/holidays", new { holidays }, who);

    private static async Task<string> RefusedAsync(Task<HttpResponseMessage> response, HttpStatusCode status = HttpStatusCode.Conflict) => RegistrationTests.Code(await ReadAsync(response, status));

    /// <summary>حساب مستقل: يومًا يومًا بلا قاعدة البيانات.</summary>
    private static int SchoolDays(IEnumerable<(DateOnly From, DateOnly To)> terms, IEnumerable<(DateOnly From, DateOnly To)> holidays) =>
        terms.Sum(t => Enumerable.Range(0, t.To.DayNumber - t.From.DayNumber + 1).Select(t.From.AddDays).Count(d => !Weekend(d) && !holidays.Any(h => d >= h.From && d <= h.To)));

    [Fact]
    public async Task The_ministry_calendar_is_suggested_and_the_school_days_match_an_independent_count()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        (DateOnly From, DateOnly To)[] terms = [(new(2026, 8, 23), new(2027, 1, 7)), (new(2027, 1, 17), new(2027, 6, 24))];
        var year = (await ReadAsync(Flows.PostAsync(_api.Sis, "/academic/years", new
        {
            code = "2026-2027",
            starts_on = "2026-08-23",
            ends_on = "2027-06-24",
            terms = new[] { new { code = "T1", starts_on = Day(terms[0].From), ends_on = Day(terms[0].To) }, new { code = "T2", starts_on = Day(terms[1].From), ends_on = Day(terms[1].To) } },
        }, admin), HttpStatusCode.Created)).GetProperty("id").GetGuid();

        var calendar = await GetAsync("/academic/calendar", admin);
        Assert.Equal(SchoolDays(terms, []), calendar.GetProperty("school_days").GetInt32());
        var suggested = calendar.GetProperty("suggested").EnumerateArray().ToList();
        Assert.Equal(6, suggested.Count);
        Assert.Equal(("إجازة اليوم الوطني", "2026-09-23"), (suggested[0].GetProperty("name").GetProperty("ar").GetString(), suggested[0].GetProperty("starts_on").GetString()));

        // كما راجعتها المدرسة: كلها، ومعها يوم لها
        var holidays = suggested.Select(s => (From: Date(s, "starts_on"), To: Date(s, "ends_on"))).ToList();
        holidays.Add((new(2026, 12, 13), new(2026, 12, 13)));
        calendar = await ReadAsync(AddAsync(admin, year, [.. suggested.Select(s => (object)new { name = s.GetProperty("name"), kind = "official", starts_on = s.GetProperty("starts_on"), ends_on = s.GetProperty("ends_on") }),
            Holiday("يوم الأنشطة", new(2026, 12, 13), new(2026, 12, 13))]));
        var expected = SchoolDays(terms, holidays);
        Assert.Equal((expected, expected / 10), (calendar.GetProperty("school_days").GetInt32(), calendar.GetProperty("absence_limit").GetInt32()));
        Assert.Equal([SchoolDays([terms[0]], holidays), SchoolDays([terms[1]], holidays)], calendar.GetProperty("terms").EnumerateArray().Select(t => t.GetProperty("days").GetInt32()));
        Assert.Empty(calendar.GetProperty("suggested").EnumerateArray());
        var midyear = calendar.GetProperty("holidays").EnumerateArray().Single(h => h.GetProperty("starts_on").GetString() == "2027-01-08");
        Assert.Equal(0, midyear.GetProperty("days").GetInt32()); // بين الفصلين: لا أيام دراسة تأخذها

        // يوم مغطى لا يُغطى ثانية، والدفعة كلها أو لا شيء
        Assert.Equal("holidays_overlap", await RefusedAsync(AddAsync(admin, year, Holiday("يوم", new(2026, 12, 14), new(2026, 12, 14)), Holiday("تداخل", new(2026, 9, 24), new(2026, 9, 24)))));
        Assert.Equal(expected, (await GetAsync("/academic/calendar", admin)).GetProperty("school_days").GetInt32());
        await ReadAsync(AddAsync(admin, year, Holiday("خارج العام", new(2027, 7, 1), new(2027, 7, 1))), HttpStatusCode.BadRequest);
        await ReadAsync(AddAsync(admin, year, Holiday("مقلوبة", new(2027, 4, 6), new(2027, 4, 5))), HttpStatusCode.BadRequest);

        var id = calendar.GetProperty("holidays").EnumerateArray().Single(h => h.GetProperty("kind").GetString() == "school").GetProperty("id").GetGuid();
        var longer = await ReadAsync(Flows.PutAsync(_api.Sis, $"/academic/holidays/{id}", Holiday("يوما الأنشطة", new(2026, 12, 13), new(2026, 12, 14)), admin));
        Assert.Equal(expected - 1, longer.GetProperty("school_days").GetInt32());
        var without = await ReadAsync(Flows.DeleteAsync(_api.Sis, $"/academic/holidays/{id}", admin));
        Assert.Equal(expected + 1, without.GetProperty("school_days").GetInt32());

        // المعلم يرى التقويم ولا يغيّره، ومدرسة أخرى لا تراه ولا تمسه
        var (_, other) = await _api.SchoolAdminAsync(await _api.CreateSchoolAsync());
        await ReadAsync(AddAsync(other, year, Holiday("يوم", new(2027, 4, 5), new(2027, 4, 5))), HttpStatusCode.NotFound);
        var any = without.GetProperty("holidays")[0].GetProperty("id").GetGuid();
        await ReadAsync(Flows.DeleteAsync(_api.Sis, $"/academic/holidays/{any}", other), HttpStatusCode.NotFound);
        var registrar = await _api.StaffAsync(admin, "registrar");
        await GetAsync("/academic/calendar", registrar);
        await ReadAsync(AddAsync(registrar, year, Holiday("يوم", new(2027, 4, 5), new(2027, 4, 5))), HttpStatusCode.Forbidden);
    }

    [Fact]
    public async Task On_a_holiday_nothing_is_recorded_late_or_reminded_and_on_a_school_day_the_teacher_is_reminded_once()
    {
        var (school, admin, year, grade) = await SchoolAsync();
        var section = (await Academy.SectionAsync(_api, admin, grade, "4A", 40, "girls")).GetProperty("id").GetGuid();
        var teacher = await _api.StaffAsync(admin, "teacher", kind: "teacher");
        await RegistrationTests.EventuallyAsync(() => GetAsync("/academic/teachers", admin), t => t.GetArrayLength() == 1);
        await ReadAsync(Flows.PutAsync(_api.Sis, $"/academic/sections/{section}/assignments", new { assignments = new[] { new { teacher_profile_id = teacher.Claim("pid"), is_homeroom = true } } }, admin));
        var student = await StudentAsync(admin, grade, section);

        var settings = await ReadAsync(Flows.PutAsync(_api.Sis, "/attendance/settings", new { auto_remind = true, auto_remind_after = 10 }, admin));
        Assert.Equal((true, 10, "07:30:00"), (settings.GetProperty("auto_remind").GetBoolean(), settings.GetProperty("auto_remind_after").GetInt32(), settings.GetProperty("record_by").GetString()));
        await ReadAsync(Flows.PutAsync(_api.Sis, "/attendance/settings", new { auto_remind_after = 3 }, admin), HttpStatusCode.BadRequest);

        var added = await ReadAsync(AddAsync(admin, year, Holiday("يوم المدرسة", Today, Today)));
        await RecordByAsync(school, minutesAgo: 20);
        var day = await GetAsync("/attendance/sections", admin);
        Assert.Equal((false, "يوم المدرسة"), (day.GetProperty("is_school_day").GetBoolean(), day.GetProperty("holiday").GetProperty("ar").GetString()));
        var row = Assert.Single(day.GetProperty("sections").EnumerateArray());
        Assert.Equal((JsonValueKind.Null, false), (row.GetProperty("minutes_late").ValueKind, row.GetProperty("can_record").GetBoolean()));
        Assert.Equal("holiday", await RefusedAsync(RecordAsync(admin, section, student, "absent")));
        Assert.Equal("not_school_day", await RefusedAsync(Flows.PostAsync(_api.Sis, "/attendance/reminders", new { }, admin)));
        await DueAsync(school);
        Assert.Equal(0, await RemindersAsync(school));

        // الإجازة أُلغيت: اليوم يوم دراسة، إلا في عطلة الأسبوع
        await ReadAsync(Flows.DeleteAsync(_api.Sis, $"/academic/holidays/{added.GetProperty("holidays")[0].GetProperty("id").GetGuid()}", admin));
        await RecordByAsync(school, minutesAgo: 5);
        await DueAsync(school);
        Assert.Equal(0, await RemindersAsync(school)); // لم يحن بعد
        await RecordByAsync(school, minutesAgo: 20);
        await Task.WhenAll(DueAsync(school), DueAsync(school));
        await DueAsync(school);
        Assert.Equal(Weekend(Today) ? 0 : 1, await RemindersAsync(school));
        await ReadAsync(RecordAsync(admin, section, student, "present"));
        await host.SisDb.ExecuteAsync($"DELETE FROM attendance.reminder WHERE tenant_id = '{school.TenantId}'");
        await DueAsync(school);
        Assert.Equal(0, await RemindersAsync(school)); // سُجّلت

        // غياب سُجّل ثم صار اليوم إجازة: لا يُحسب
        await ReadAsync(Flows.PutAsync(_api.Sis, $"/attendance/sections/{section}/days/{Day(Today)}", new { version = 1, marks = new[] { new { student_id = student, status = "absent" } } }, admin));
        Assert.Equal(1, (await GetAsync($"/students/{student}/attendance", admin)).GetProperty("counts").GetProperty("absent").GetInt32());
        var late = await ReadAsync(AddAsync(admin, year, Holiday("تعليق الدراسة", Today, Today)));
        Assert.Equal(1, late.GetProperty("holidays")[0].GetProperty("recorded_sheets").GetInt32());
        Assert.Equal(0, (await GetAsync($"/students/{student}/attendance", admin)).GetProperty("counts").GetProperty("absent").GetInt32());
    }

    [Fact]
    public async Task Unexcused_absence_over_a_tenth_of_the_year_matches_an_independent_count()
    {
        var (school, admin, year, grade) = await SchoolAsync();
        var sections = new List<Guid>();
        foreach (var code in new[] { "4A", "4B" })
        {
            sections.Add((await Academy.SectionAsync(_api, admin, grade, code, 60, "girls")).GetProperty("id").GetGuid());
        }

        var students = new List<Guid>();
        for (var i = 0; i < 6; i++)
        {
            students.Add(await StudentAsync(admin, grade, sections[i % 2]));
        }

        var (start, end) = (Today.AddDays(-100), Today.AddDays(150));
        (DateOnly From, DateOnly To)[] holidays = [(Today.AddDays(-60), Today.AddDays(-55)), (Today.AddDays(20), Today.AddDays(33))];
        await ReadAsync(AddAsync(admin, year, [.. holidays.Select((h, i) => Holiday($"إجازة {i}", h.From, h.To))]));
        var days = SchoolDays([(start, end)], holidays);

        // حضور كل يوم مضى، حتى ما صار إجازة وما كان جمعة؛ وعذر وتأخر لا يُحسبان. البذرة ثابتة
        var random = new Random(20261224);
        var share = new[] { 0.02, 0.5, 0.2, 0.33, 0.14, 0.9 };
        var expected = students.ToDictionary(s => s, _ => 0);
        var sql = new System.Text.StringBuilder();
        for (var d = start; d < Today; d = d.AddDays(1))
        {
            for (var s = 0; s < 2; s++)
            {
                var id = Guid.CreateVersion7();
                sql.Append(CultureInfo.InvariantCulture, $"INSERT INTO attendance.session (id, tenant_id, section_id, session_date, recorded_by_profile_id) VALUES ('{id}', '{school.TenantId}', '{sections[s]}', '{Day(d)}', '{admin.Claim("pid")}');");
                for (var i = s; i < students.Count; i += 2)
                {
                    var status = random.NextDouble() < share[i] ? "absent" : random.Next(3) switch { 0 => "excused", 1 => "late", _ => "present" };
                    sql.Append(CultureInfo.InvariantCulture, $"INSERT INTO attendance.entry (tenant_id, session_id, student_id, status, minutes_late) VALUES ('{school.TenantId}', '{id}', '{students[i]}', '{status}', {(status == "late" ? "5" : "NULL")});");
                    if (status == "absent" && !Weekend(d) && !holidays.Any(h => d >= h.From && d <= h.To))
                    {
                        expected[students[i]]++;
                    }
                }
            }
        }

        // انتقل أولهم في يوم: غائب في الشعبة الأولى ثم حاضر في الثانية بعدها. الأحدث هو الحكم، فلا يُحسب ذلك اليوم
        await host.SisDb.ExecuteAsync(sql.ToString());
        var moved = (await host.SisDb.QueryAsync($"""
            SELECT x.session_date FROM attendance.entry n JOIN attendance.session x ON x.id = n.session_id JOIN academic.school_days('{year}') d ON d.day = x.session_date
            WHERE n.student_id = '{students[1]}' AND n.status = 'absent' ORDER BY 1 LIMIT 1
            """, r => r.GetFieldValue<DateOnly>(0))).Single();
        await host.SisDb.ExecuteAsync($"""
            INSERT INTO attendance.entry (tenant_id, session_id, student_id, status)
            SELECT tenant_id, id, '{students[1]}', 'present' FROM attendance.session WHERE section_id = '{sections[0]}' AND session_date = '{Day(moved)}';
            UPDATE attendance.session SET recorded_at = now() + interval '1 minute' WHERE section_id = '{sections[0]}' AND session_date = '{Day(moved)}'
            """);
        expected[students[1]]--;

        var limits = await GetAsync("/attendance/absence-limits", admin);
        Assert.Equal((days, days / 10, true), (limits.GetProperty("school_days").GetInt32(), limits.GetProperty("limit").GetInt32(), limits.GetProperty("holidays_entered").GetBoolean()));
        var shown = limits.GetProperty("students").EnumerateArray().ToDictionary(s => s.GetProperty("student_id").GetGuid(), s => (s.GetProperty("absences").GetInt32(), s.GetProperty("exceeded").GetBoolean()));
        var due = expected.Where(e => e.Value >= Math.Ceiling(days / 10 * 0.7m)).ToDictionary(e => e.Key, e => (e.Value, e.Value > days * 0.1m));
        Assert.Equal(due.OrderBy(e => e.Key), shown.OrderBy(e => e.Key));
        Assert.Equal(due.Count(e => e.Value.Item2), limits.GetProperty("exceeded").GetInt32());
        Assert.InRange(limits.GetProperty("exceeded").GetInt32(), 1, 5);

        // لا يُمنع أحد آليًا: ما زالوا مسجلين كما كانوا
        Assert.Equal("enrolled", (await GetAsync($"/students/{students[5]}", admin)).GetProperty("status").GetString());
        var teacher = await _api.StaffAsync(admin, "teacher", kind: "teacher");
        await GetAsync("/attendance/absence-limits", teacher, HttpStatusCode.Forbidden);
    }

    private async Task<(School School, Session Admin, Guid Year, Guid Grade)> SchoolAsync()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var start = Today.AddDays(-100);
        var (year, grades) = await Academy.OpenYearAsync(_api, admin, $"{start.Year}-{start.Year + 1}", Day(start), Day(Today.AddDays(150)));
        return (school, admin, year, grades["G4"]);
    }

    private async Task<Guid> StudentAsync(Session admin, Guid grade, Guid section) => (await ReadAsync(Flows.PostAsync(_api.Sis, "/students", new
    {
        legal_name = new { ar = "ريم القحطاني" },
        birth_date = "2016-03-14",
        gender = "female",
        nationality = "SA",
        id_type = "national_id",
        id_number = RegistrationTests.ValidId(),
        grade_id = grade,
        section_id = section,
        enrolled_on = Day(Today.AddDays(-100)),
        guardians = new[] { new { name = new { ar = "عبدالله القحطاني" }, phone = Flows.UniquePhone(), relationship = "father", is_financially_responsible = true, is_primary_contact = true } },
    }, admin), HttpStatusCode.Created)).GetProperty("id").GetGuid();

    private Task<HttpResponseMessage> RecordAsync(Session who, Guid section, Guid student, string status) =>
        Flows.PutAsync(_api.Sis, $"/attendance/sections/{section}/days/{Day(Today)}", new { marks = new[] { new { student_id = student, status } } }, who);

    /// <summary>الموعد يتحرك بدل الساعة: كأنه كان قبل دقائق.</summary>
    private Task RecordByAsync(School school, int minutesAgo) =>
        host.SisDb.ExecuteAsync($"UPDATE attendance.settings SET record_by = ((now() AT TIME ZONE 'Asia/Riyadh') - interval '{minutesAgo} minutes')::time WHERE tenant_id = '{school.TenantId}'");

    private Task<TeacherReminderResult?> DueAsync(School school) => TeacherReminders.SendDueAsync(host.Sis.Services.GetRequiredService<TenantDataSource>(), host.Sis.Services.GetRequiredService<IProfileNotifier>(),
        NullLogger.Instance, new TenantId(school.TenantId), CancellationToken.None);

    private async Task<int> RemindersAsync(School school) =>
        (await host.SisDb.QueryAsync($"SELECT count(*)::int FROM attendance.reminder WHERE tenant_id = '{school.TenantId}' AND requested_by IS NULL", r => r.GetInt32(0))).Single();
}
