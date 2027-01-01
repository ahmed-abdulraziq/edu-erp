using System.Globalization;
using System.IO.Compression;
using System.Net;
using System.Text;
using System.Text.Json;
using EduErp.Database.Tests;
using EduErp.Sis.Privacy;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Api.Tests;

/// <summary>طلبات أصحاب البيانات: نسخة بلا بيانات غير صاحبها، وتصحيح يصل إلى كل مكان، وحذف لا يبقى بعده أثر، بمواعيد يُذكَّر بها.</summary>
public sealed class PrivacyTests(ApiHost host) : ResultsTestBase(host)
{
    private static CancellationToken Ct => TestContext.Current.CancellationToken;

    private readonly HttpClient _anyone = ApiHost.WithClientIp(host.Sis.CreateClient());

    private Task RunJobsAsync(Setup s, DateTimeOffset? now = null) => Host.Sis.Services.GetRequiredService<PrivacyJobs>().RunAsync(now ?? DateTimeOffset.UtcNow, s.School.TenantId, Ct);

    private static string Number(JsonElement request) => request.GetProperty("number").GetString()!;

    private async Task<string> SheetTextAsync(JsonElement link)
    {
        using var response = await _anyone.GetAsync(link.GetProperty("path").GetString(), Ct);
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        Assert.Contains(".xlsx", response.Content.Headers.ContentDisposition!.ToString(), StringComparison.Ordinal);
        await using var zip = await ZipArchive.CreateAsync(await response.Content.ReadAsStreamAsync(Ct), ZipArchiveMode.Read, false, Encoding.UTF8, Ct);
        var text = new StringBuilder();
        foreach (var entry in zip.Entries)
        {
            using var reader = new StreamReader(await entry.OpenAsync(Ct));
            text.Append(await reader.ReadToEndAsync(Ct));
        }

        return text.ToString();
    }

    private Task<List<string>> MessagesAsync(Setup s, string code) => Host.CoreDb.QueryAsync(
        $"SELECT channel::text FROM notify.message WHERE tenant_id = '{s.School.TenantId}' AND template_code = '{code}' ORDER BY 1", r => r.GetString(0));

    [Fact]
    public async Task A_guardian_gets_a_copy_of_the_childs_data_and_of_their_own_without_anyone_elses()
    {
        var s = await SetupAsync();
        var (reem, sara) = (await StudentAsync(s, "ريم عبدالله سعد القحطاني"), await StudentAsync(s, "سارة محمد العتيبي"));
        await ApprovedAsync(s, s.Term1, "MAT", "mid", (reem, "19+16"), (sara, "15+15"));
        await ApprovedAsync(s, s.Term1, "SOC", "mid", (reem, "20+28"), (sara, "18+25"));
        await PublishAsync(s, s.Term1, "mid");
        var mother = Flows.UniquePhone();
        await PostAsync($"/students/{reem.Id}/guardians", new { name = new { ar = "هند الفريدة" }, phone = mother, relationship = "mother", is_financially_responsible = false, is_authorized_pickup = false, is_primary_contact = false },
            s.Principal, HttpStatusCode.Created);
        await PutAsync($"/students/{reem.Id}/health", new { allergies = "حساسية الفستق" }, await Api.StaffAsync(s.Principal, "nurse"));
        var father = await FatherAsync(s, reem);

        var mine = await GetAsync("/my/data-requests", father);
        Assert.Equal(2, mine.GetProperty("subjects").GetArrayLength()); // هو وابنته
        await PostAsync("/my/data-requests", new { kind = "access", student_id = sara.Id }, father, HttpStatusCode.NotFound);
        await PostAsync("/my/data-requests", new { kind = "copy" }, father, HttpStatusCode.BadRequest);
        var asked = await PostAsync("/my/data-requests", new { kind = "access", student_id = reem.Id }, father, HttpStatusCode.Created);
        var number = Number(asked);
        Assert.StartsWith($"DR-{Today.Year}-", number, StringComparison.Ordinal);
        Assert.Equal((Day(Today), Day(Today.AddDays(15)), "open"), (asked.GetProperty("received_on").GetString(), asked.GetProperty("due_on").GetString(), asked.GetProperty("status").GetString()));
        Assert.Equal("request_open", Code(await PostAsync("/my/data-requests", new { kind = "access", student_id = reem.Id }, father, HttpStatusCode.Conflict)));

        // المدرسة: من له الإذن وحده، ومدرسة أخرى لا تراه
        await GetAsync("/data-requests", s.Deputy, HttpStatusCode.Forbidden);
        var list = await GetAsync("/data-requests", s.Principal);
        Assert.Equal((1, Day(Today.AddDays(15))), (list.GetProperty("open").GetInt32(), list.GetProperty("nearest_due").GetString()));
        var url = $"/data-requests/{asked.GetProperty("id").GetGuid()}";
        var other = await SetupAsync();
        await GetAsync(url, other.Principal, HttpStatusCode.NotFound);
        await PostAsync(url + "/deliver", new { }, other.Principal, HttpStatusCode.NotFound);
        await PostAsync(url + "/correct", new { manual = false }, s.Principal, HttpStatusCode.NotFound); // ليس تصحيحًا

        var done = await PostAsync(url + "/deliver", new { }, s.Principal);
        Assert.Equal("done", done.GetProperty("status").GetString());
        Assert.Equal("request_closed", Code(await PostAsync(url + "/deliver", new { }, s.Principal, HttpStatusCode.Conflict)));
        await PostAsync(url + "/file", new { }, s.Principal, HttpStatusCode.NotFound); // النسخة لصاحبها، لا للموظف
        var my = $"/my/data-requests/{asked.GetProperty("id").GetGuid()}/file";
        await PostAsync(my, new { }, await FatherAsync(s, sara), HttpStatusCode.NotFound);
        var copy = await SheetTextAsync(await PostAsync(my, new { }, father));
        var id = (await Host.SisDb.QueryAsync($"SELECT id_number FROM student.student WHERE id = '{reem.Id}'", r => r.GetString(0)))[0];
        foreach (var present in new[] { "ريم عبدالله سعد القحطاني", id, "حساسية الفستق", number, "الرياضيات" })
        {
            Assert.Contains(present, copy, StringComparison.Ordinal);
        }

        foreach (var absent in new[] { "هند الفريدة", mother[4..], "سارة", reem.Phone[4..] })
        {
            Assert.DoesNotContain(absent, copy, StringComparison.Ordinal);
        }

        // بياناته هو: جواله ورسائله وصلته بابنته، لا درجاتها ولا صحتها
        var own = await PostAsync("/my/data-requests", new { kind = "access" }, father, HttpStatusCode.Created);
        await PostAsync($"/data-requests/{own.GetProperty("id").GetGuid()}/deliver", new { }, s.Principal);
        var self = await SheetTextAsync(await PostAsync($"/my/data-requests/{own.GetProperty("id").GetGuid()}/file", new { }, father));
        Assert.Contains(reem.Phone[1..], self, StringComparison.Ordinal);
        Assert.DoesNotContain("الفستق", self, StringComparison.Ordinal);
        Assert.DoesNotContain("هند الفريدة", self, StringComparison.Ordinal);

        await RunJobsAsync(s);
        await UntilAsync(async () => (await MessagesAsync(s, "privacy.ready")).Count == 4, "two copies, each in the app and by SMS");
        Assert.Contains("email", await MessagesAsync(s, "privacy.staff_new"));

        // بعد 14 يومًا لا يفتحها أحد
        await Host.SisDb.ExecuteAsync($"UPDATE privacy.request SET file_until = now() - interval '1 minute' WHERE tenant_id = '{s.School.TenantId}'");
        await PostAsync(my, new { }, father, HttpStatusCode.NotFound);
    }

    [Fact]
    public async Task A_correction_is_reviewed_then_reaches_every_place_the_value_lives()
    {
        var s = await SetupAsync();
        var reem = await StudentAsync(s, "ريم عبدالله سعد القحطاني");
        var father = await FatherAsync(s, reem);
        async Task<string> AskAsync(object body) => $"/data-requests/{(await PostAsync("/my/data-requests", body, father, HttpStatusCode.Created)).GetProperty("id").GetGuid()}";

        await PostAsync("/my/data-requests", new { kind = "correction", student_id = reem.Id, field = "status", proposed = "x" }, father, HttpStatusCode.BadRequest);
        await PostAsync("/my/data-requests", new { kind = "correction", student_id = reem.Id, field = "birth_date" }, father, HttpStatusCode.BadRequest);
        await PostAsync("/my/data-requests", new { kind = "correction", field = "birth_date", proposed = "2016-03-15" }, father, HttpStatusCode.BadRequest); // عن نفسه: الاسم ووسيلة التواصل

        var birth = await AskAsync(new { kind = "correction", student_id = reem.Id, field = "birth_date", proposed = "2016-03-15", note = "كما في شهادة الميلاد" });
        var detail = await GetAsync(birth, s.Principal);
        Assert.Equal(("2016-03-14", true), (detail.GetProperty("current_value").GetString(), detail.GetProperty("automatic").GetBoolean()));
        Assert.Equal("birth_date", (await GetAsync($"/students/{reem.Id}/corrections", s.Deputy))[0].GetProperty("field").GetString());
        await PostAsync(birth + "/correct", new { manual = false }, s.Principal);
        Assert.Equal("2016-03-15", (await GetAsync($"/students/{reem.Id}", s.Principal)).GetProperty("birth_date").GetString());
        Assert.Equal(0, (await GetAsync($"/students/{reem.Id}/corrections", s.Principal)).GetArrayLength());

        // قيمة لا تقبلها شاشة التعديل لا تُحفظ من هنا، ويبقى الطلب مفتوحًا فيصححه الموظف بنفسه ويكتب ما فعل
        var id = await AskAsync(new { kind = "correction", student_id = reem.Id, field = "id_number", proposed = "1234567890" });
        await PostAsync(id + "/correct", new { manual = false }, s.Principal, HttpStatusCode.BadRequest);
        await PostAsync(id + "/correct", new { manual = true }, s.Principal, HttpStatusCode.BadRequest);
        await PostAsync(id + "/correct", new { manual = true, answer = "صُحّح من أصل الهوية" }, s.Principal);

        // اسم ولي الأمر: في النواة، ثم في نسخة إدارة الطلاب
        var name = await AskAsync(new { kind = "correction", field = "legal_name", proposed = "عبدالله سعد القحطاني" });
        await PostAsync(name + "/correct", new { manual = false }, s.Principal);
        await UntilAsync(async () => (await GetAsync($"/students/{reem.Id}", s.Principal)).GetProperty("guardians")[0].GetProperty("name").GetProperty("ar").GetString() == "عبدالله سعد القحطاني", "the guardian's new name");

        // له ملف في مدرسة أخرى: مدرسة وحدها لا تغيّر اسمه، وهو من التطبيق يغيّره
        var other = await SetupAsync();
        await PostAsync("/students", new
        {
            legal_name = new { ar = "نورة عبدالله القحطاني" },
            birth_date = "2015-01-10",
            gender = "female",
            nationality = "SA",
            id_type = "national_id",
            id_number = RegistrationTests.ValidId(),
            grade_id = other.Grade,
            guardians = new[] { new { name = new { ar = "عبدالله" }, phone = reem.Phone, relationship = "father", is_financially_responsible = true, is_authorized_pickup = true, is_primary_contact = true } },
        }, other.Principal, HttpStatusCode.Created);
        var profile = (await Host.SisDb.QueryAsync($"SELECT guardian_profile_id FROM student.guardian_link WHERE student_id = '{reem.Id}'", r => r.GetGuid(0)))[0];
        var recorded = await PostAsync("/data-requests", new { kind = "correction", field = "legal_name", proposed = "اسم آخر", requester_profile_id = profile, identity_check = "حضر بهويته الوطنية" }, s.Principal, HttpStatusCode.Created);
        Assert.Equal("name_shared", Code(await PostAsync($"/data-requests/{recorded.GetProperty("id").GetGuid()}/correct", new { manual = false }, s.Principal, HttpStatusCode.Conflict)));
        Assert.Equal("open", (await GetAsync($"/data-requests/{recorded.GetProperty("id").GetGuid()}", s.Principal)).GetProperty("request").GetProperty("status").GetString());
    }

    [Fact]
    public async Task The_deadline_is_watched_extended_once_with_a_reason_and_a_refusal_says_why()
    {
        var s = await SetupAsync();
        var reem = await StudentAsync(s, "ريم عبدالله سعد القحطاني");
        var father = await FatherAsync(s, reem);
        var asked = await PostAsync("/my/data-requests", new { kind = "access", student_id = reem.Id }, father, HttpStatusCode.Created);
        var url = $"/data-requests/{asked.GetProperty("id").GetGuid()}";
        await RunJobsAsync(s);
        await UntilAsync(async () => (await MessagesAsync(s, "privacy.staff_new")).Count == 2, "the principal is told, in the portal and by email");
        await RunJobsAsync(s, DateTimeOffset.UtcNow.AddDays(9));
        Assert.Empty(await MessagesAsync(s, "privacy.staff_due"));
        await RunJobsAsync(s, DateTimeOffset.UtcNow.AddDays(10));
        await RunJobsAsync(s, DateTimeOffset.UtcNow.AddDays(11));
        Assert.Equal(2, (await MessagesAsync(s, "privacy.staff_due")).Count);

        await PostAsync(url + "/extend", new { reason = "لا" }, s.Principal, HttpStatusCode.BadRequest);
        Assert.Equal(Day(Today.AddDays(30)), (await PostAsync(url + "/extend", new { reason = "سجلات قديمة محفوظة على الورق" }, s.Principal)).GetProperty("due_on").GetString());
        Assert.Equal("already_extended", Code(await PostAsync(url + "/extend", new { reason = "سبب آخر للتمديد" }, s.Principal, HttpStatusCode.Conflict)));
        Assert.Equal("سجلات قديمة محفوظة على الورق", (await GetAsync("/my/data-requests", father)).GetProperty("requests")[0].GetProperty("extension_reason").GetString());
        await RunJobsAsync(s, DateTimeOffset.UtcNow.AddDays(16));
        Assert.Empty(await MessagesAsync(s, "privacy.staff_overdue"));
        await RunJobsAsync(s, DateTimeOffset.UtcNow.AddDays(31));
        Assert.Equal(2, (await MessagesAsync(s, "privacy.staff_overdue")).Count);

        await PostAsync(url + "/refuse", new { refusal = "busy", answer = "لا وقت لدينا الآن" }, s.Principal, HttpStatusCode.BadRequest);
        await PostAsync(url + "/refuse", new { refusal = "repetitive", answer = "سُلّمت النسخة نفسها قبل أسبوع" }, s.Principal);
        var mine = (await GetAsync("/my/data-requests", father)).GetProperty("requests")[0];
        Assert.Equal(("refused", "repetitive", "سُلّمت النسخة نفسها قبل أسبوع"), (mine.GetProperty("status").GetString(), mine.GetProperty("refusal").GetString(), mine.GetProperty("answer").GetString()));
        await UntilAsync(async () => (await MessagesAsync(s, "privacy.refused")).Contains("sms"), "the guardian is told");

        // ما يسجله الموظف: بيوم وصوله، وكيف تحقق من صاحبه، وعن طالب لصاحبه صلة به
        var profile = Guid.Parse(father.Claim("pid")!);
        var stranger = await StudentAsync(s, "سارة محمد العتيبي");
        await PostAsync("/data-requests", new { kind = "access", student_id = reem.Id, requester_profile_id = profile }, s.Principal, HttpStatusCode.BadRequest);
        Assert.Equal("minor_student", Code(await PostAsync("/data-requests", new { kind = "access", student_id = reem.Id, identity_check = "حضرت بهويتها" }, s.Principal, HttpStatusCode.Conflict)));
        await PostAsync("/data-requests", new { kind = "access", student_id = stranger.Id, requester_profile_id = profile, identity_check = "حضر بهويته الوطنية" }, s.Principal, HttpStatusCode.BadRequest);
        await PostAsync("/data-requests", new { kind = "access", student_id = reem.Id, requester_profile_id = profile, identity_check = "حضر بهويته الوطنية", received_on = Day(Today.AddDays(1)) }, s.Principal, HttpStatusCode.BadRequest);
        var recorded = await PostAsync("/data-requests", new { kind = "access", student_id = reem.Id, requester_profile_id = profile, identity_check = "حضر بهويته الوطنية", received_on = Day(Today.AddDays(-4)) }, s.Principal,
            HttpStatusCode.Created);
        Assert.Equal(Day(Today.AddDays(11)), recorded.GetProperty("due_on").GetString());
        url = $"/data-requests/{recorded.GetProperty("id").GetGuid()}";
        await PostAsync(url + "/deliver", new { }, s.Principal);
        Assert.Contains("ريم عبدالله", await SheetTextAsync(await PostAsync(url + "/file", new { }, s.Principal)), StringComparison.Ordinal);
    }

    [Fact]
    public async Task A_student_of_18_asks_for_themselves_and_not_through_a_guardian()
    {
        var s = await SetupAsync();
        var reem = await StudentAsync(s, "ريم عبدالله سعد القحطاني");
        var father = await FatherAsync(s, reem);
        await PutAsync("/student-portal/settings", new { from_grade_id = s.Grade }, s.Principal);
        var issued = await PostAsync($"/my/children/{reem.Id}/portal", new { consent = true }, father);
        var signed = await Flows.ReadAsync(await Api.TokenAsync(("grant_type", "urn:edu-erp:grant-type:student"), ("client_id", "student-portal"), ("username", issued.GetProperty("username").GetString()!),
            ("code", issued.GetProperty("code").GetString()!), ("new_password", "وردة-على-النافذة7")), HttpStatusCode.OK);
        var student = new Session(signed.GetProperty("access_token").GetString()!, null);
        Assert.Equal("minor_student", Code(await PostAsync("/student/data-requests", new { kind = "access", student_id = reem.Id }, student, HttpStatusCode.Conflict)));

        await Host.SisDb.ExecuteAsync($"UPDATE student.student SET birth_date = current_date - interval '18 years 2 days' WHERE id = '{reem.Id}'");
        Assert.Equal("adult_student", Code(await PostAsync("/my/data-requests", new { kind = "access", student_id = reem.Id }, father, HttpStatusCode.Conflict)));
        var asked = await PostAsync("/student/data-requests", new { kind = "access", student_id = reem.Id }, student, HttpStatusCode.Created);
        // وإن حضر إلى المدرسة بنفسه سُجّل باسمه
        var recorded = await PostAsync("/data-requests", new { kind = "erasure", student_id = reem.Id, identity_check = "حضرت بهويتها الوطنية" }, s.Principal, HttpStatusCode.Created);
        Assert.Equal("student", recorded.GetProperty("requester_kind").GetString());
        await PostAsync($"/data-requests/{asked.GetProperty("id").GetGuid()}/deliver", new { }, s.Principal);
        var copy = await SheetTextAsync(await PostAsync($"/student/data-requests/{asked.GetProperty("id").GetGuid()}/file", new { }, student));
        Assert.Contains("ريم عبدالله سعد القحطاني", copy, StringComparison.Ordinal);
        Assert.DoesNotContain(reem.Phone[4..], copy, StringComparison.Ordinal);
        await GetAsync("/my/data-requests", student, HttpStatusCode.Forbidden);
    }

    [Fact]
    public async Task Deleting_an_enrolled_childs_data_takes_what_is_not_needed_and_keeps_the_record()
    {
        var s = await SetupAsync();
        var reem = await StudentAsync(s, "ريم عبدالله سعد القحطاني");
        var nurse = await Api.StaffAsync(s.Principal, "nurse");
        await PutAsync($"/students/{reem.Id}/health", new { allergies = "حساسية الفستق" }, nurse);
        await Host.SisDb.ExecuteAsync($$"""UPDATE student.student SET home_address = '{"text": "حي النرجس"}' WHERE id = '{{reem.Id}}'""");
        var father = await FatherAsync(s, reem);
        var asked = await PostAsync("/my/data-requests", new { kind = "erasure", student_id = reem.Id }, father, HttpStatusCode.Created);
        var url = $"/data-requests/{asked.GetProperty("id").GetGuid()}";
        var preview = (await GetAsync(url, s.Principal)).GetProperty("erasure");
        Assert.Equal(["health", "address", "enrolled", "backups"], preview.GetProperty("items").EnumerateArray().Select(i => i.GetProperty("code").GetString()!));
        Assert.False(preview.GetProperty("guardian_too").GetBoolean());
        await PostAsync(url + "/erase", new { confirm = "DR-1", academic = false }, s.Principal, HttpStatusCode.BadRequest);
        Assert.Equal("student_enrolled", Code(await PostAsync(url + "/erase", new { confirm = Number(asked), academic = true }, s.Principal, HttpStatusCode.Conflict)));
        await PostAsync(url + "/erase", new { confirm = Number(asked).ToLowerInvariant(), academic = false }, s.Principal);
        await RunJobsAsync(s);
        await UntilAsync(async () => (await GetAsync(url, s.Principal)).GetProperty("request").GetProperty("status").GetString() == "done", "finished");
        Assert.Equal(("ريم عبدالله سعد القحطاني", false), await ProfileAsync());
        Assert.Equal(1, (await GetAsync("/my/data-requests", father)).GetProperty("requests").GetArrayLength()); // وحسابه يعمل

        // وعن نفسه وله ابنة مسجلة: لا
        var own = await PostAsync("/my/data-requests", new { kind = "erasure" }, father, HttpStatusCode.Created);
        Assert.Equal("guardian_has_children", Code(await PostAsync($"/data-requests/{own.GetProperty("id").GetGuid()}/erase", new { confirm = Number(own), academic = false }, s.Principal, HttpStatusCode.Conflict)));

        async Task<(string?, bool)> ProfileAsync()
        {
            var profile = await GetAsync($"/students/{reem.Id}", s.Principal);
            return (profile.GetProperty("legal_name").GetProperty("ar").GetString(), profile.TryGetProperty("address", out var a) && a.ValueKind == JsonValueKind.String);
        }
    }

    [Fact]
    public async Task After_deletion_no_table_of_either_database_knows_the_person_and_a_restored_copy_forgets_them_again()
    {
        var s = await SetupAsync();
        var mark = Guid.NewGuid().ToString("N")[..10];
        var (reem, sara) = (await StudentAsync(s, $"ريم أثر{mark}"), await StudentAsync(s, "سارة محمد العتيبي"));
        foreach (var part in new[] { "mid", "end" })
        {
            await ApprovedAsync(s, s.Term1, "MAT", part, (reem, part == "mid" ? "19+16" : "19+16+30"), (sara, part == "mid" ? "15+15" : "15+15+25"));
            await ApprovedAsync(s, s.Term1, "SOC", part, (reem, part == "mid" ? "20+28" : "20+27"), (sara, "18+25"));
        }

        await PublishAsync(s, s.Term1, "end");
        var father = await FatherAsync(s, reem);
        var release = (await GetAsync($"/students/{reem.Id}/results", s.Principal)).GetProperty("results")[0].GetProperty("release_id").GetGuid();
        await PostAsync($"/my/children/{reem.Id}/results/{release}/notice", new { }, father);
        await PostAsync($"/my/children/{reem.Id}/document-requests", new { kind = "statement", note = $"إفادة أثر{mark}" }, father, HttpStatusCode.Created);
        await PutAsync($"/students/{reem.Id}/health", new { allergies = $"أثر{mark}" }, await Api.StaffAsync(s.Principal, "nurse"));
        await PutAsync("/student-portal/settings", new { from_grade_id = s.Grade }, s.Principal);
        await PostAsync($"/my/children/{reem.Id}/portal", new { consent = true }, father);

        var tenant = s.School.TenantId;
        var (profile, person, id) = (await Host.SisDb.QueryAsync($"SELECT g.guardian_profile_id, g.guardian_person_id, s.id_number FROM student.guardian_link g JOIN student.student s ON s.id = g.student_id WHERE s.id = '{reem.Id}'",
            r => (r.GetGuid(0), r.GetGuid(1), r.GetString(2))))[0];
        var year = (await Host.SisDb.QueryAsync($"SELECT academic_year_id FROM student.enrollment WHERE student_id = '{reem.Id}'", r => r.GetGuid(0)))[0];
        // ما لا يُنشئه هذا الاختبار بشاشته: سطر استيراد، وطلب قبول، وسلوك وتطوع وحضور بملاحظات، ونقل اعتُذر عنه
        await Host.SisDb.ExecuteAsync($$"""
            UPDATE student.student SET home_address = '{"text": "حي أثر{{mark}}"}' WHERE id = '{{reem.Id}}';
            INSERT INTO assessment.conduct (tenant_id, term_id, student_id, positive, distinguished, note, saved_by) VALUES ('{{tenant}}', '{{s.Term1}}', '{{reem.Id}}', 80, 20, 'أثر{{mark}}', '{{s.Principal.Claim("pid")}}');
            INSERT INTO assessment.volunteer_work (id, tenant_id, student_id, activity, done_on, hours, recorded_by) VALUES (gen_random_uuid(), '{{tenant}}', '{{reem.Id}}', 'أثر{{mark}}', current_date - 40, 3, '{{s.Principal.Claim("pid")}}');
            WITH b AS (INSERT INTO student.import_batch (id, tenant_id, academic_year_id, file_name, status, header_row, columns, mapping, total_rows, created_by, completed_by, completed_at) VALUES (gen_random_uuid(), '{{tenant}}', '{{year}}', 'x.xlsx', 'completed', 1, '[]', '{}', 1, '{{s.Principal.Claim("pid")}}', '{{s.Principal.Claim("pid")}}', now()) RETURNING id)
                INSERT INTO student.import_row (tenant_id, import_id, row_number, cells, outcome) SELECT '{{tenant}}', id, 2, '["ريم أثر{{mark}}", "{{id}}", "{{reem.Phone}}"]'::jsonb, 'ready' FROM b;
            INSERT INTO admission.application (id, tenant_id, number, status, academic_year_id, grade_id, phone, locale, legal_name, birth_date, gender, nationality, id_type, id_number, guardian_name, relationship, submitted_at, student_id, retention_days)
                VALUES (gen_random_uuid(), '{{tenant}}', 'ADM-2026-000001', 'registered', '{{year}}', '{{s.Grade}}', '{{reem.Phone}}', 'ar', '{"ar": "ريم أثر{{mark}}"}', '2016-03-14', 'female', 'SA', 'national_id', '{{id}}', '{"ar": "أب أثر{{mark}}"}', 'father',
                        now(), '{{reem.Id}}', 90);
            """);
        await PostAsync($"/students/{reem.Id}/withdrawal", new { effective_date = Day(Today), reason_code = "relocation", note = $"انتقلوا أثر{mark}" }, s.Principal);

        var asked = await PostAsync("/my/data-requests", new { kind = "erasure", student_id = reem.Id, note = $"أثر{mark}" }, father, HttpStatusCode.Created);
        var url = $"/data-requests/{asked.GetProperty("id").GetGuid()}";
        var preview = (await GetAsync(url, s.Principal)).GetProperty("erasure");
        Assert.True(preview.GetProperty("guardian_too").GetBoolean());
        Assert.Equal(["health", "address", "portal", "conduct", "volunteer", "application", "academic", "guardian_account", "backups"], preview.GetProperty("items").EnumerateArray().Select(i => i.GetProperty("code").GetString()!));

        // رصيد لم يُسوَّ يمنع الحذف، في الشاشة وفي القاعدة نفسها
        await Host.SisDb.ExecuteAsync($"INSERT INTO fees.guardian_balance (tenant_id, guardian_profile_id, billed) VALUES ('{tenant}', '{profile}', 100) ON CONFLICT (tenant_id, guardian_profile_id) DO UPDATE SET billed = 100");
        Assert.Equal("balance_open", Code(await PostAsync(url + "/erase", new { confirm = Number(asked), academic = true }, s.Principal, HttpStatusCode.Conflict)));
        await Host.SisDb.ExecuteAsync($"UPDATE fees.guardian_balance SET billed = 0 WHERE tenant_id = '{tenant}' AND guardian_profile_id = '{profile}'");

        string[] traces = [$"أثر{mark}", id, reem.Phone[1..], person.ToString()];
        Assert.NotEmpty(await TracesAsync(Host.SisDb, traces[0]));
        Assert.NotEmpty(await TracesAsync(Host.CoreDb, traces[0]));
        await PostAsync(url + "/erase", new { confirm = Number(asked), academic = true }, s.Principal);
        await RunJobsAsync(s);
        await UntilAsync(async () => (await GetAsync(url, s.Principal)).GetProperty("request").GetProperty("status").GetString() == "done", "finished");

        // الأحداث المنشورة لها مدتها، فتُزاد لحظتها إلى ما بعدها قبل البحث
        foreach (var (db, services) in new[] { (Host.SisDb, Host.Sis.Services), (Host.CoreDb, Host.Core.Services) })
        {
            await db.ExecuteAsync($"UPDATE platform.outbox SET published_at = now() - interval '15 days' WHERE published_at IS NOT NULL AND tenant_id = '{tenant}' OR payload::text LIKE '%{person}%' OR payload::text LIKE '%أثر{mark}%'");
            await services.GetRequiredService<EduErp.Platform.Messaging.MessageCleanup>().RunOnceAsync(Ct);
        }

        await Host.CoreDb.ExecuteAsync($"DELETE FROM platform.idempotency WHERE response::text LIKE '%{person}%'"); // عمرها يومان
        foreach (var trace in traces[..3])
        {
            Assert.Empty(await TracesAsync(Host.SisDb, trace));
            Assert.Empty(await TracesAsync(Host.CoreDb, trace));
        }

        // المعرّف وحده في سجل التدقيق: مدته ثلاث سنوات، ولا اسم فيه ولا جوال
        foreach (var trace in traces[3..])
        {
            Assert.Empty(await TracesAsync(Host.SisDb, trace));
            Assert.All(await TracesAsync(Host.CoreDb, trace), t => Assert.StartsWith("audit.", t, StringComparison.Ordinal));
        }

        Assert.NotEqual(HttpStatusCode.OK, (await Api.TokenAsync(("grant_type", "refresh_token"), ("client_id", "guardian-app"), ("refresh_token", father.RefreshToken!))).StatusCode);
        Assert.Empty(await Host.SisDb.QueryAsync($"SELECT 1 FROM student.student WHERE tenant_id = '{tenant}' AND student_number = '{reem.Number}'", r => 0));
        Assert.Equal("سارة محمد العتيبي", (await GetAsync($"/students/{sara.Id}", s.Principal)).GetProperty("legal_name").GetProperty("ar").GetString());
        Assert.Equal(sara.Id, Assert.Single(await Host.SisDb.QueryAsync($"SELECT DISTINCT student_id FROM assessment.score WHERE tenant_id = '{tenant}'", r => r.GetGuid(0))));

        // نسخة أقدم أُعيدت: يعود الشخص، ثم يُعاد الحذف من السجل
        await Host.SisDb.ExecuteAsync($$"""
            UPDATE student.student SET legal_name = '{"ar": "ريم أثر{{mark}}"}', id_type = 'national_id', id_number = '{{id}}', erased_at = NULL WHERE id = '{{reem.Id}}';
            INSERT INTO ref.person (person_id, display_name, preferred_locale, status, version) VALUES ('{{person}}', '{"ar": "أب أثر{{mark}}"}', 'ar', 'active', 1);
            UPDATE ref.profile SET person_id = '{{person}}', status = 'active', version = 1 WHERE profile_id = '{{profile}}';
            SELECT privacy.reapply('{{tenant}}');
            """);
        await Host.CoreDb.ExecuteAsync($$"""
            INSERT INTO identity.person (id, display_name, status) VALUES ('{{person}}', '{"ar": "أب أثر{{mark}}"}', 'active');
            INSERT INTO identity.profile (id, person_id, tenant_id, kind, status) VALUES ('{{profile}}', '{{person}}', '{{tenant}}', 'guardian', 'active');
            SELECT identity.reapply_erasures('{{tenant}}');
            """);
        Assert.Empty(await TracesAsync(Host.SisDb, $"أثر{mark}"));
        Assert.Empty(await TracesAsync(Host.CoreDb, $"أثر{mark}"));
    }

    /// <summary>كل جدول في القاعدة فيه هذا النص، في أي عمود نصي أو jsonb أو معرّف.</summary>
    private static async Task<List<string>> TracesAsync(TestDatabase db, string text)
    {
        var tables = await db.QueryAsync("""
            SELECT format('%I.%I', c.table_schema, c.table_name), string_agg(format('coalesce(%I::text, '''')', c.column_name), ' || ''|'' || ')
            FROM information_schema.columns c JOIN information_schema.tables t USING (table_schema, table_name)
            WHERE t.table_type = 'BASE TABLE' AND c.table_schema NOT IN ('pg_catalog', 'information_schema', 'public') AND c.data_type IN ('text', 'jsonb', 'json', 'uuid', 'ARRAY', 'USER-DEFINED', 'character varying', 'character')
              AND NOT EXISTS (SELECT 1 FROM pg_inherits i WHERE i.inhrelid = format('%I.%I', c.table_schema, c.table_name)::regclass)
            GROUP BY 1
            """, r => (Table: r.GetString(0), Columns: r.GetString(1)));
        Assert.True(tables.Count > 40, string.Create(CultureInfo.InvariantCulture, $"only {tables.Count} tables were searched"));
        var sql = string.Join(" UNION ALL ", tables.Select(t => $"SELECT '{t.Table}' WHERE EXISTS (SELECT 1 FROM {t.Table} WHERE position('{text}' IN {t.Columns}) > 0)"));
        return await db.QueryAsync(sql, r => r.GetString(0));
    }
}
