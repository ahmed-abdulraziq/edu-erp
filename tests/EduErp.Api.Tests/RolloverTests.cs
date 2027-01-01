using System.Net;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;
using EduErp.Platform;
using EduErp.Sis.Students;
using EduErp.Sis.Students.Import;
using EduErp.Sis.Students.Rollover;
using Microsoft.Extensions.DependencyInjection;
using RabbitMQ.Client;

namespace EduErp.Api.Tests;

/// <summary>الشريحة 1أ، المرحلة 2: الانسحاب والنقل للخارج، والانتقال لعام جديد، وقراءة الاستخدام اليومية.</summary>
public sealed class RolloverTests(ApiHost host)
{
    private readonly Flows _api = new(host);

    private async Task<JsonElement> StudentAsync(Session admin, string name, Guid grade, Guid? section = null, string gender = "female", string? guardian = null) =>
        await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/students", new
        {
            legal_name = new { ar = name },
            birth_date = "2015-03-14",
            gender,
            nationality = "SA",
            id_type = "national_id",
            id_number = RegistrationTests.ValidId(),
            grade_id = grade,
            section_id = section,
            enrolled_on = "2025-08-24",
            guardians = new[] { new { name = new { ar = "ولي أمر" }, phone = guardian ?? Flows.UniquePhone(), relationship = "father", is_financially_responsible = true, is_authorized_pickup = true, is_primary_contact = true } },
        }, admin), HttpStatusCode.Created);

    private static string Get(JsonElement e, string name) => e.GetProperty(name).GetString()!;

    private static Guid Id(JsonElement e) => e.GetProperty("id").GetGuid();

    private async Task<JsonElement> ReadStudentAsync(Session admin, Guid id) => await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, $"/students/{id}", admin), HttpStatusCode.OK);

    /// <summary>أحداث الطالب من الوسيط، كل منها على عقده.</summary>
    private async Task<Func<int, Task<List<JsonNode>>>> CaptureAsync(Guid tenant)
    {
        // ما صدر قبل الالتقاط يصل الوسيط أولًا، وإلا وصل حدث سابق بعد الربط واختلط بالمنتظر
        for (var deadline = DateTime.UtcNow.AddSeconds(20); await host.SisDb.ScalarAsync($"SELECT count(*) FROM platform.outbox WHERE tenant_id = '{tenant}' AND published_at IS NULL") > 0;)
        {
            Assert.True(DateTime.UtcNow < deadline, "outbox did not drain");
            await Task.Delay(50);
        }

        var connection = await new ConnectionFactory { Uri = new Uri(host.BrokerUri) }.CreateConnectionAsync();
        var channel = await connection.CreateChannelAsync();
        await channel.ExchangeDeclarePassiveAsync("sis.events");
        var queue = (await channel.QueueDeclareAsync($"contract.{Guid.NewGuid():N}", durable: false, exclusive: true, autoDelete: true)).QueueName;
        await channel.QueueBindAsync(queue, "sis.events", "student.#");
        return async expected =>
        {
            var seen = new List<JsonNode>();
            var deadline = DateTime.UtcNow.AddSeconds(20);
            while (seen.Count < expected && DateTime.UtcNow < deadline)
            {
                if (await channel.BasicGetAsync(queue, autoAck: true) is not { } delivery)
                {
                    await Task.Delay(100);
                    continue;
                }

                var json = JsonNode.Parse(Encoding.UTF8.GetString(delivery.Body.Span))!;
                if ((string?)json["tenant_id"] != tenant.ToString() || (string)json["event_type"]! is "StudentRegistered" or "GuardianLinked")
                {
                    continue; // مدرسة اختبار آخر، أو أحداث التسجيل قبل الالتقاط
                }

                var message = Contract.Messages[(string)json["event_type"]!];
                Assert.Equal(message.Address, delivery.RoutingKey);
                Assert.True(message.Validate(json, out var errors), $"{errors}\n{json.ToJsonString()}");
                seen.Add(json);
            }

            await connection.DisposeAsync();
            return seen;
        };
    }

    // ------------------------------------------------------------- الخروج

    [Fact]
    public async Task A_student_who_leaves_frees_the_seat_and_keeps_the_record()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var (_, grades) = await Academy.OpenYearAsync(_api, admin, "2025-2026");
        var structure = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/academic/structure", admin), HttpStatusCode.OK);
        var section = structure.GetProperty("stages").EnumerateArray().SelectMany(s => s.GetProperty("grades").EnumerateArray()).SelectMany(g => g.GetProperty("sections").EnumerateArray())
            .First(s => Get(s, "code") == "5A").GetProperty("id").GetGuid();
        var reem = await StudentAsync(admin, "ريم", grades["G5"], section);
        var hind = await StudentAsync(admin, "هند", grades["G5"], section);
        var events = await CaptureAsync(school.TenantId);

        var url = $"/students/{Id(reem)}/withdrawal";
        await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, url, new { effective_date = "2026-01-15", reason_code = "moon", fee_policy = "cancel_unissued" }, admin), HttpStatusCode.BadRequest);
        foreach (var date in new[] { "2025-08-01", "2099-01-01" }) // قبل تسجيلها، وفي المستقبل
        {
            Assert.Equal("invalid_effective_date", RegistrationTests.Code(await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, url,
                new { effective_date = date, reason_code = "relocation", fee_policy = "cancel_unissued" }, admin), HttpStatusCode.Conflict)));
        }

        var left = await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, url,
            new { effective_date = "2026-01-15", reason_code = "relocation", fee_policy = "prorate_credit", note = "انتقلت الأسرة إلى جدة" }, admin), HttpStatusCode.OK);
        Assert.Equal("withdrawn", Get(left, "status"));
        Assert.Equal("2026-01-15", Get(left.GetProperty("enrollment"), "ended_on"));
        var entry = left.GetProperty("history")[0];
        Assert.Equal(("enrolled", "withdrawn", "relocation", "انتقلت الأسرة إلى جدة"), (Get(entry, "from_status"), Get(entry, "to_status"), Get(entry, "reason_code"), Get(entry, "note")));
        Assert.Equal("student_not_enrolled", RegistrationTests.Code(await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, url,
            new { effective_date = "2026-01-15", reason_code = "relocation", fee_policy = "prorate_credit" }, admin), HttpStatusCode.Conflict)));

        var moved = await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, $"/students/{Id(hind)}/transfer",
            new { effective_date = "2026-02-01", destination_name = "مدارس الواحة" }, admin), HttpStatusCode.OK);
        Assert.Equal("transferred_out", Get(moved, "status"));
        Assert.Equal(0, (await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, $"/academic/sections/{section}", admin), HttpStatusCode.OK)).GetProperty("students").GetArrayLength());

        var seen = await events(2);
        Assert.Equal(["StudentWithdrawn", "StudentTransferred"], seen.Select(e => (string)e["event_type"]!));
        Assert.Equal("prorate_credit", (string)seen[0]["data"]!["fee_policy"]!);
        Assert.DoesNotContain("جدة", string.Concat(seen.Select(e => e.ToJsonString())), StringComparison.Ordinal);
        Assert.DoesNotContain("\\u062C\\u062F\\u0629", string.Concat(seen.Select(e => e.ToJsonString())), StringComparison.Ordinal); // «جدة» بترميز JSON
    }

    // ------------------------------------------------------------- الانتقال

    [Fact]
    public async Task A_school_moves_to_a_new_year_without_entering_its_students_again()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var (year, grades) = await Academy.OpenYearAsync(_api, admin, "2025-2026");
        var sections = new Dictionary<string, Guid>();
        foreach (var (grade, code, gender) in new[] { ("G6", "6A", "girls"), ("G6", "6B", "boys"), ("G12", "12A", "boys") })
        {
            sections[code] = Id(await Academy.SectionAsync(_api, admin, grades[grade], code, 28, gender));
        }

        var structure = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/academic/structure", admin), HttpStatusCode.OK);
        foreach (var s in structure.GetProperty("stages").EnumerateArray().SelectMany(s => s.GetProperty("grades").EnumerateArray()).SelectMany(g => g.GetProperty("sections").EnumerateArray()))
        {
            sections[Get(s, "code")] = Id(s);
        }

        var family = Flows.UniquePhone();
        var reem = await StudentAsync(admin, "ريم", grades["G5"], sections["5A"], guardian: family);
        var fahd = await StudentAsync(admin, "فهد", grades["G12"], sections["12A"], "male", family);
        var repeater = await StudentAsync(admin, "سالم", grades["G5"], sections["5B"], "male");
        var leaver = await StudentAsync(admin, "نجود", grades["G6"], sections["6A"]);
        var gone = await StudentAsync(admin, "هيا", grades["G5"], sections["5A"]);
        await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, $"/students/{Id(gone)}/transfer", new { effective_date = "2026-01-01" }, admin), HttpStatusCode.OK);

        // إغلاق عام فيه طلاب مباشرة مرفوض: الانتقال هو الذي يغلقه
        Assert.Equal("year_has_students", RegistrationTests.Code(await Flows.ReadAsync(
            await Flows.PostAsync(_api.Sis, $"/academic/years/{year}/status", new { status = "closed" }, admin), HttpStatusCode.Conflict)));

        var next = await Academy.YearAsync(_api, admin, "2026-2027");
        Assert.Equal(5, (await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, $"/academic/years/{next}/copy-sections", new { }, admin), HttpStatusCode.OK)).GetProperty("copied").GetInt32());
        Assert.Equal(0, (await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, $"/academic/years/{next}/copy-sections", new { }, admin), HttpStatusCode.OK)).GetProperty("copied").GetInt32());

        var url = $"/rollovers/{next}";
        var preview = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, url, admin), HttpStatusCode.OK);
        Assert.Empty(preview.GetProperty("blockers").EnumerateArray());
        Assert.Equal("""{"promoted":3,"repeated":0,"graduated":1,"leaving":0,"undecided":0}""", preview.GetProperty("counts").GetRawText());
        var stale = preview.GetProperty("counts");

        preview = await Flows.ReadAsync(await Flows.PutAsync(_api.Sis, $"{url}/students", new
        {
            items = new[] { new { student_id = Id(repeater), action = "repeat" }, new { student_id = Id(leaver), action = "leave" } },
        }, admin), HttpStatusCode.OK);
        Assert.Equal("""{"promoted":1,"repeated":1,"graduated":1,"leaving":1,"undecided":0}""", preview.GetProperty("counts").GetRawText());
        var fifth = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, $"{url}/students?grade_id={grades["G5"]}", admin), HttpStatusCode.OK);
        Assert.Equal(["ريم promote 6A", "سالم repeat 5B"], fifth.EnumerateArray().Select(s => $"{Get(s.GetProperty("legal_name"), "ar")} {Get(s, "action")} {Get(s, "next_section_code")}"));
        Assert.Equal("student_not_enrolled", RegistrationTests.Code(await Flows.ReadAsync(await Flows.PutAsync(_api.Sis, $"{url}/students",
            new { items = new[] { new { student_id = Id(gone), action = "repeat" } } }, admin), HttpStatusCode.Conflict)));

        // ما اعتُمد هو ما رُوجع
        Assert.Equal("rollover_changed", RegistrationTests.Code(await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, $"{url}/approve", new { counts = stale }, admin), HttpStatusCode.Conflict)));
        var events = await CaptureAsync(school.TenantId);
        var result = await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, $"{url}/approve", new { counts = preview.GetProperty("counts") }, admin), HttpStatusCode.OK);
        Assert.Equal((2, 0), (result.GetProperty("placed").GetInt32(), result.GetProperty("unplaced").GetInt32()));

        var years = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/academic/years", admin), HttpStatusCode.OK);
        Assert.Equal(["2026-2027 open", "2025-2026 closed"], years.EnumerateArray().Select(y => $"{Get(y, "code")} {Get(y, "status")}"));
        async Task<string> Now(JsonElement student)
        {
            var p = await ReadStudentAsync(admin, Id(student));
            var e = p.GetProperty("enrollment");
            return $"{Get(p, "status")} {Get(e, "year_code")} {Get(e.GetProperty("grade"), "code")} {Get(e, "section_code")}";
        }

        Assert.Equal("enrolled 2026-2027 G6 6A", await Now(reem));
        Assert.Equal("enrolled 2026-2027 G5 5B", await Now(repeater));
        Assert.Equal("graduated 2025-2026 G12 12A", await Now(fahd));
        Assert.Equal("withdrawn 2025-2026 G6 6A", await Now(leaver));
        Assert.Equal("transferred_out 2025-2026 G5 5A", await Now(gone));
        Assert.Equal(2, await host.SisDb.ScalarAsync($"SELECT count(*) FROM student.enrollment WHERE tenant_id = '{school.TenantId}' AND ended_on IS NULL"));
        Assert.Equal(["graduated 2026-06-10", "transferred_out 2026-01-01", "withdrawn 2026-06-10", "year_closed 2026-06-10", "year_closed 2026-06-10"], (await host.SisDb.QueryAsync(
            $"SELECT end_reason || ' ' || ended_on FROM student.enrollment WHERE tenant_id = '{school.TenantId}' AND ended_on IS NOT NULL", r => r.GetString(0))).Order());

        // الأحداث على عقودها، وتكرار الاعتماد لا ينقل مرتين
        var seen = await events(4);
        Assert.Equal(["StudentGraduated", "StudentPlacementChanged", "StudentPlacementChanged", "StudentWithdrawn"], seen.Select(e => (string)e["event_type"]!).Order());
        Assert.Equal(["promotion", "repeat"], seen.Where(e => (string)e["event_type"]! == "StudentPlacementChanged").Select(e => (string)e["data"]!["reason"]!).Order());
        Assert.Equal("rollover_done", RegistrationTests.Code(await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, $"{url}/approve", new { counts = preview.GetProperty("counts") }, admin), HttpStatusCode.Conflict)));
    }

    [Fact]
    public async Task A_year_is_not_closed_in_its_middle()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var today = DateTime.UtcNow.Year;
        await Academy.OpenYearAsync(_api, admin, $"{today}-{today + 1}", endsOn: $"{today + 1}-12-31");
        var next = await Academy.YearAsync(_api, admin, $"{today + 1}-{today + 2}", startsOn: $"{today + 2}-01-10", endsOn: $"{today + 2}-12-01");
        var preview = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, $"/rollovers/{next}", admin), HttpStatusCode.OK);
        Assert.Equal("year_not_ending", Assert.Single(preview.GetProperty("blockers").EnumerateArray()).GetString());
        Assert.Equal("year_not_ending", RegistrationTests.Code(await Flows.ReadAsync(
            await Flows.PostAsync(_api.Sis, $"/rollovers/{next}/approve", new { counts = preview.GetProperty("counts") }, admin), HttpStatusCode.Conflict)));
        var (_, other) = await _api.SchoolAdminAsync(await _api.CreateSchoolAsync());
        Assert.Equal(HttpStatusCode.NotFound, (await Flows.GetAsync(_api.Sis, $"/rollovers/{next}", other)).StatusCode);
    }

    [Fact]
    public void Sections_move_together_and_overflow_goes_to_the_widest_that_fits()
    {
        var (g5, g6) = (new GradeOption(Guid.NewGuid(), "G5", 5, new LocalizedText("5", null)), new GradeOption(Guid.NewGuid(), "G6", 6, new LocalizedText("6", null)));
        var (boys, girls) = (Guid.NewGuid(), Guid.NewGuid());
        SectionOption Section(GradeOption g, string code, string gender, int capacity) => new(Guid.NewGuid(), g.Id, code, gender, capacity, gender == "boys" ? boys : girls, 0);
        SectionOption[] current = [Section(g5, "5A", "girls", 3), Section(g5, "5B", "boys", 3), Section(g5, "5C", "girls", 3)];
        SectionOption[] next = [Section(g6, "6A", "girls", 2), Section(g6, "6B", "boys", 1), Section(g6, "6C", "girls", 5), Section(g5, "5A", "girls", 3)];
        RolloverStudent Student(string name, SectionOption? section, string gender, string? exception = null) =>
            new(Guid.NewGuid(), Guid.NewGuid(), name, new LocalizedText(name, null), gender, g5.Id, section?.Id, exception);

        var plan = RolloverPlan.Build(
        [
            Student("a1", current[0], "female"), Student("a2", current[0], "female"), Student("a3", current[0], "female"),
            Student("c1", current[2], "female"), Student("b1", current[1], "male"), Student("b2", current[1], "male"),
            Student("n1", null, "female"), Student("r1", current[2], "female", "repeat"),
        ], [g6, g5], current, next).ToDictionary(d => d.Student.Number, d => $"{d.Action} {d.Section?.Code ?? "-"}");
        Assert.Equal("promote 6A", plan["a1"]);
        Assert.Equal("promote 6A", plan["a2"]);
        Assert.Equal("promote 6C", plan["a3"]); // امتلأت 6A
        Assert.Equal("promote 6C", plan["c1"]); // الثانية بين شعب البنات
        Assert.Equal("promote 6B", plan["b1"]);
        Assert.Equal("promote -", plan["b2"]);  // لا شعبة بنين أخرى
        Assert.Equal("promote 6C", plan["n1"]);
        Assert.Equal("repeat 5A", plan["r1"]);
    }

    // ------------------------------------------------------------- الاستخدام

    [Fact]
    public async Task The_core_learns_the_enrolled_count_every_day_and_a_change_replaces_it()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var (_, grades) = await Academy.OpenYearAsync(_api, admin, "2025-2026");
        var first = await StudentAsync(admin, "ريم", grades["G5"]);
        await StudentAsync(admin, "هند", grades["G5"]);
        var jobs = host.Sis.Services.GetRequiredService<StudentJobs>();
        Task<List<string>> Recorded() => host.CoreDb.QueryAsync(
            $"SELECT trim_scale(value)::text || ' ' || (measured_on = (now() AT TIME ZONE 'Asia/Riyadh')::date) FROM commerce.usage_snapshot WHERE tenant_id = '{school.TenantId}'", r => r.GetString(0));

        await jobs.ReportUsageAsync(CancellationToken.None);
        Assert.Equal(["2 true"], await Recorded());
        await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, $"/students/{Id(first)}/transfer", new { effective_date = "2026-01-01" }, admin), HttpStatusCode.OK);
        await jobs.ReportUsageAsync(CancellationToken.None);
        await jobs.ReportUsageAsync(CancellationToken.None);
        Assert.Equal(["1 true"], await Recorded());

        // ملف استيراد متروك منذ شهر يُحذف بصفوفه، وما بعده يبقى
        await host.SisDb.ExecuteAsync($"""
            INSERT INTO student.import_batch (id, tenant_id, academic_year_id, file_name, header_row, columns, mapping, total_rows, created_by, created_at)
            SELECT gen_random_uuid(), '{school.TenantId}', y.id, 'x' || d, 1, '[]', '[]', 1, gen_random_uuid(), now() - make_interval(days => d)
            FROM academic.academic_year y, unnest(ARRAY[1, 31]) d WHERE y.tenant_id = '{school.TenantId}'
            """);
        await jobs.DeleteAbandonedImportsAsync(CancellationToken.None);
        Assert.Equal(["x1"], await host.SisDb.QueryAsync($"SELECT file_name FROM student.import_batch WHERE tenant_id = '{school.TenantId}'", r => r.GetString(0)));
    }
}
