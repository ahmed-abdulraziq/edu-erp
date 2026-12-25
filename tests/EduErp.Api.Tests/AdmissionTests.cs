using System.Globalization;
using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;
using EduErp.Core.Notifications;
using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Platform.Security;
using EduErp.Sis.Admissions;
using Microsoft.Extensions.DependencyInjection;
using SkiaSharp;

namespace EduErp.Api.Tests;

/// <summary>القبول الإلكتروني: التقديم برمز، وخطوات الطلب، والمقاعد، والتحويل إلى طالب بفاتورته، والحذف بعد المدة، وحماية الصفحة العامة.</summary>
public sealed class AdmissionTests(ApiHost host) : FeeTestBase(host)
{
    private static CancellationToken Ct => TestContext.Current.CancellationToken;

    private static readonly DateOnly Today = DateOnly.FromDateTime(DateTime.UtcNow.AddHours(3));

    private sealed record Admissions(Setup S, string Slug, Guid IdDocument, Guid Certificate)
    {
        public Session Admin => S.Admin;
    }

    /// <summary>صفحة ولي أمر: عنوان شبكة خاص، وجوال، وجلسة بعد الرمز.</summary>
    private sealed class Applicant(ApiHost host, string slug, string phone)
    {
        public HttpClient Http { get; } = ApiHost.WithClientIp(host.Sis.CreateClient());

        public string Phone => phone;

        public string Token { get; set; } = "";

        public async Task<HttpResponseMessage> SendAsync(HttpMethod method, string path, object? body = null, HttpContent? content = null)
        {
            using var request = new HttpRequestMessage(method, $"apply/{slug}{path}") { Content = content ?? (body is null ? null : JsonContent.Create(body, options: Flows.Json)) };
            request.Headers.Add("X-Applicant-Token", Token);
            return await Http.SendAsync(request, Ct);
        }

        public async Task<object> ProofAsync()
        {
            var c = await Flows.ReadAsync(await SendAsync(HttpMethod.Post, "/challenge"), HttpStatusCode.OK);
            var (salt, target) = (c.GetProperty("salt").GetString()!, c.GetProperty("target").GetString()!);
            for (var n = 0; n < c.GetProperty("max").GetInt32(); n++)
            {
                if (Convert.ToHexStringLower(SHA256.HashData(Encoding.ASCII.GetBytes(salt + n.ToString(CultureInfo.InvariantCulture)))) == target)
                {
                    return new { token = c.GetProperty("token").GetString(), number = n };
                }
            }

            throw new InvalidOperationException("No solution.");
        }

        public async Task<HttpResponseMessage> CodeAsync(object? proof = null, string? typed = null) =>
            await SendAsync(HttpMethod.Post, "/code", new { phone = typed ?? phone, locale = "ar", proof = proof ?? await ProofAsync() });

        public string LastCode() => NotificationsModule.LastMessageTo(host.Core.Services, phone)!.Parameters["code"];

        public async Task<Applicant> SignInAsync()
        {
            await Flows.ReadAsync(await CodeAsync(), HttpStatusCode.NoContent);
            Token = (await Flows.ReadAsync(await SendAsync(HttpMethod.Post, "/session", new { phone, code = LastCode() }), HttpStatusCode.OK)).GetProperty("token").GetString()!;
            return this;
        }

        public async Task<JsonElement> MineAsync(Guid? id = null)
        {
            var all = await Flows.ReadAsync(await SendAsync(HttpMethod.Get, "/applications"), HttpStatusCode.OK);
            return id is null ? all : all.EnumerateArray().Single(a => a.GetProperty("id").GetGuid() == id);
        }

        public async Task<HttpResponseMessage> UploadAsync(Guid application, Guid document, byte[] bytes, string type = "application/pdf")
        {
            using var content = new MultipartFormDataContent { { new ByteArrayContent(bytes) { Headers = { ContentType = new MediaTypeHeaderValue(type) } }, "file", "my child's id.pdf" } };
            return await SendAsync(HttpMethod.Post, $"/applications/{application}/documents/{document}", content: content);
        }
    }

    private static readonly byte[] Pdf = Encoding.ASCII.GetBytes("%PDF-1.4\n1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n2 0 obj\n<< /Type /Pages /Kids [] /Count 0 >>\nendobj\ntrailer << /Root 1 0 R >>\n%%EOF");

    private async Task<Admissions> OpenAsync(Action<JsonObject>? change = null, bool fees = true)
    {
        var s = await SetupAsync(approve: fees);
        var slug = "s" + Guid.NewGuid().ToString("N")[..12];
        var setup = await Flows.ReadAsync(await SaveAsync(s, slug, change), HttpStatusCode.OK);
        var documents = setup.GetProperty("documents").EnumerateArray().Select(d => d.GetProperty("id").GetGuid()).ToList();
        return new Admissions(s, slug, documents[0], documents[1]);
    }

    private async Task<HttpResponseMessage> SaveAsync(Setup s, string slug, Action<JsonObject>? change = null)
    {
        var setup = JsonNode.Parse((await GetAsync($"/admission-setup?academicYearId={s.Year}", s.Admin)).GetRawText())!.AsObject();
        setup["slug"] = slug;
        setup["opens_on"] = Today.AddDays(-1).ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
        setup["closes_on"] = Today.AddDays(30).ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
        Seats(setup, s.Grades["G5"], 10, 10, null);
        Seats(setup, s.Grades["G7"], null, null, 2);
        change?.Invoke(setup);
        return await Flows.PutAsync(Api.Sis, "/admission-setup", setup, s.Admin);
    }

    private static void Seats(JsonObject setup, Guid grade, int? boys, int? girls, int? mixed, bool meeting = false)
    {
        var row = setup["grades"]!.AsArray().Single(g => (string)g!["grade_id"]! == grade.ToString())!.AsObject();
        (row["boys"], row["girls"], row["mixed"], row["needs_meeting"]) = (boys, girls, mixed, meeting);
    }

    private static JsonObject Child(Admissions a, string name = "ليان تركي المطيري", string grade = "G5", string gender = "female", string? id = null) => JsonSerializer.SerializeToNode(new
    {
        academic_year_id = a.S.Year,
        grade_id = a.S.Grades[grade],
        legal_name = new { ar = name, en = "Layan Turki Almutairi" },
        birth_date = "2016-03-14",
        gender,
        nationality = "SA",
        id_type = "national_id",
        id_number = id ?? RegistrationTests.ValidId(),
        address = "حي الملقا، الرياض",
        guardian_name = new { ar = "تركي سعد المطيري" },
        relationship = "father",
        second_name = new { ar = "منيرة فهد الشمري" },
        second_relationship = "mother",
        second_phone = Flows.UniquePhone(),
        payer = "applicant",
        locale = "ar",
    }, Flows.Json)!.AsObject();

    private async Task<Applicant> ApplicantAsync(Admissions a, string? phone = null) => await new Applicant(Host, a.Slug, phone ?? Flows.UniquePhone()).SignInAsync();

    private static async Task<JsonElement> DraftAsync(Applicant who, JsonObject child) =>
        await Flows.ReadAsync(await who.SendAsync(HttpMethod.Post, "/applications", child), HttpStatusCode.Created);

    private static async Task<Guid> SubmitAsync(Admissions a, Applicant who, JsonObject child, string expected = "submitted")
    {
        var draft = await DraftAsync(who, child);
        var id = draft.GetProperty("id").GetGuid();
        foreach (var document in new[] { a.IdDocument, a.Certificate })
        {
            await Flows.ReadAsync(await who.UploadAsync(id, document, Pdf), HttpStatusCode.OK);
        }

        var sent = await Flows.ReadAsync(await who.SendAsync(HttpMethod.Post, $"/applications/{id}/submit", new { version = 0, consent = true }), HttpStatusCode.OK);
        Assert.Equal(expected, sent.GetProperty("status").GetString());
        return id;
    }

    private async Task<HttpResponseMessage> TryStepAsync(Session who, Guid id, string step, JsonObject? body = null)
    {
        body ??= [];
        body["version"] ??= (await GetAsync($"/admissions/{id}", who)).GetProperty("version").GetInt32();
        return await Flows.PostAsync(Api.Sis, $"/admissions/{id}/{step}", body, who);
    }

    private async Task<JsonElement> StepAsync(Session who, Guid id, string step, JsonObject? body = null) => await Flows.ReadAsync(await TryStepAsync(who, id, step, body), HttpStatusCode.OK);

    /// <summary>الرسالة التي وصلت الجوال بهذا القالب.</summary>
    private Task<Core.Contracts.OutboundMessage?> MessageAsync(string phone, string template) =>
        RegistrationTests.EventuallyAsync(() => Task.FromResult(NotificationsModule.LastMessageTo(Host.Core.Services, phone)), m => m?.Template == template);

    private static string Status(JsonElement e) => e.GetProperty("status").GetString()!;

    // ------------------------------------------------------------- من الجوال إلى الفاتورة

    [Fact]
    public async Task An_application_from_a_phone_becomes_a_student_with_a_section_and_a_first_invoice()
    {
        var a = await OpenAsync();
        var phone = Flows.UniquePhone();
        var brother = await StudentAsync(a.S, "سيف تركي المطيري", "G7", Father(phone, "تركي المطيري"));
        var page = await Flows.ReadAsync(await Api.Sis.GetAsync($"apply/{a.Slug}", Ct), HttpStatusCode.OK);
        var round = Assert.Single(page.GetProperty("rounds").EnumerateArray());
        Assert.Equal(["boys", "girls", "mixed"], round.GetProperty("grades").EnumerateArray().Select(g => g.GetProperty("gender").GetString()));
        Assert.Equal(90, page.GetProperty("retention_days").GetInt32());

        var who = await ApplicantAsync(a, phone);
        var child = Child(a);
        var draft = await DraftAsync(who, child);
        var id = draft.GetProperty("id").GetGuid();
        Assert.Equal(JsonValueKind.Null, draft.GetProperty("number").ValueKind);
        // الموظف لا يرى مسودة
        Assert.Equal(0, (await GetAsync("/admissions", a.Admin)).GetProperty("total").GetInt32());
        await Flows.ReadAsync(await Flows.GetAsync(Api.Sis, $"/admissions/{id}", a.Admin), HttpStatusCode.NotFound);

        await Flows.ReadAsync(await who.UploadAsync(id, a.IdDocument, Pdf), HttpStatusCode.OK);
        Assert.Equal("documents_missing", await RefusedAsync(await who.SendAsync(HttpMethod.Post, $"/applications/{id}/submit", new { version = 0, consent = true })));
        await Flows.ReadAsync(await who.UploadAsync(id, a.Certificate, Pdf), HttpStatusCode.OK);
        await Flows.ReadAsync(await who.SendAsync(HttpMethod.Post, $"/applications/{id}/submit", new { version = 0, consent = false }), HttpStatusCode.BadRequest);
        var sent = await Flows.ReadAsync(await who.SendAsync(HttpMethod.Post, $"/applications/{id}/submit", new { version = 0, consent = true }), HttpStatusCode.OK);
        var number = sent.GetProperty("number").GetString()!;
        Assert.Matches("^ADM-2026-[0-9]{6}$", number);
        var arrived = await MessageAsync(phone, "admissions.submitted");
        Assert.Equal((number, $"http://portal.test/apply/{a.Slug}"), (arrived!.Parameters["number"], arrived.Parameters["link"]));
        Assert.DoesNotContain(arrived.Parameters.Values, v => v.Contains("ليان", StringComparison.Ordinal));

        // ولي أمرها معروف في المدرسة، بلا أن يقال ذلك في الصفحة العامة
        var detail = await GetAsync($"/admissions/{id}", a.Admin);
        Assert.Equal(brother, Assert.Single(detail.GetProperty("known_guardian").GetProperty("children").EnumerateArray()).GetProperty("student_id").GetGuid());
        Assert.False((await who.MineAsync(id)).TryGetProperty("known_guardian", out _));

        var accepted = await StepAsync(a.Admin, id, "accept", new JsonObject { ["message"] = "أهلًا بليان" });
        Assert.Equal(Today.AddDays(14).ToString("yyyy-MM-dd", CultureInfo.InvariantCulture), accepted.GetProperty("confirm_by").GetString());
        Assert.Equal(accepted.GetProperty("confirm_by").GetString(), (await MessageAsync(phone, "admissions.accepted"))!.Parameters["date"]);
        var seen = await who.MineAsync(id);
        Assert.Equal(12575m, seen.GetProperty("fees").GetProperty("total").GetDecimal());
        await Flows.ReadAsync(await who.SendAsync(HttpMethod.Post, $"/applications/{id}/confirm", new { version = seen.GetProperty("version").GetInt32() }), HttpStatusCode.OK);

        var preview = await GetAsync($"/admissions/{id}/registration", a.Admin);
        Assert.Equal(JsonValueKind.Null, preview.GetProperty("problem").ValueKind);
        var section = Assert.Single(preview.GetProperty("sections").EnumerateArray()); // شعبة البنات وحدها
        Assert.Equal("5A", section.GetProperty("code").GetString());
        var plan = preview.GetProperty("fees").GetProperty("plans").EnumerateArray().First(p => p.GetProperty("is_default").GetBoolean());
        var version = (await GetAsync($"/admissions/{id}", a.Admin)).GetProperty("version").GetInt32();
        var body = new { version, section_id = section.GetProperty("id").GetGuid(), plan_id = plan.GetProperty("id").GetGuid(), issue_invoice = true };
        var done = await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/admissions/{id}/register", body, a.Admin), HttpStatusCode.OK);
        Assert.Equal(JsonValueKind.Null, done.GetProperty("invoice_problem").ValueKind);
        var invoices = done.GetProperty("invoices").EnumerateArray().ToList();
        Assert.NotEmpty(invoices);
        var studentId = done.GetProperty("student_id").GetGuid();

        var profile = await GetAsync($"/students/{studentId}", a.Admin);
        Assert.Equal("ليان تركي المطيري", profile.GetProperty("legal_name").GetProperty("ar").GetString());
        Assert.Equal((string)child["id_number"]!, profile.GetProperty("id_number").GetString());
        Assert.Equal("5A", profile.GetProperty("enrollment").GetProperty("section_code").GetString());
        Assert.Contains(profile.GetProperty("siblings").EnumerateArray(), x => x.GetProperty("student_id").GetGuid() == brother);
        var guardians = profile.GetProperty("guardians").EnumerateArray().ToList();
        Assert.Equal(2, guardians.Count);
        Assert.True(guardians.Single(g => g.GetProperty("relationship").GetString() == "father").GetProperty("is_financially_responsible").GetBoolean());
        Assert.Equal(2, (await GetAsync($"/students/{studentId}/admission", a.Admin)).GetProperty("files").GetArrayLength());

        // فاتورة لها وحدها، لا لأخيها
        var billed = await Host.SisDb.QueryAsync($"SELECT DISTINCT student_id FROM fees.invoice_line WHERE tenant_id = '{a.S.School.TenantId}' AND student_id IS NOT NULL", r => r.GetGuid(0));
        Assert.Equal([studentId], billed);
        Assert.Equal("registered", Status(await who.MineAsync(id)));
        await MessageAsync(phone, "admissions.registered");

        // إعادة الطلب نفسه لا تسجّل ولا تفوتر مرتين
        var again = await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/admissions/{id}/register", body, a.Admin), HttpStatusCode.OK);
        Assert.Equal(studentId, again.GetProperty("student_id").GetGuid());
        Assert.Equal(invoices.Select(i => i.GetProperty("id").GetGuid()), again.GetProperty("invoices").EnumerateArray().Select(i => i.GetProperty("id").GetGuid()));
    }

    [Fact]
    public async Task Two_registrations_of_one_application_at_once_make_one_student()
    {
        var a = await OpenAsync();
        var who = await ApplicantAsync(a);
        var id = await SubmitAsync(a, who, Child(a));
        var version = (await StepAsync(a.Admin, id, "accept")).GetProperty("version").GetInt32();
        var answers = await Task.WhenAll(Enumerable.Range(0, 4).Select(_ => Flows.PostAsync(Api.Sis, $"/admissions/{id}/register", new { version, issue_invoice = true }, a.Admin)));
        Assert.Contains(answers, r => r.StatusCode == HttpStatusCode.OK);
        Assert.All(answers, r => Assert.True(r.StatusCode is HttpStatusCode.OK or HttpStatusCode.Conflict, $"{r.StatusCode}"));
        Assert.Equal(1, (await Host.SisDb.QueryAsync($"SELECT count(*)::int FROM student.student WHERE tenant_id = '{a.S.School.TenantId}'", r => r.GetInt32(0)))[0]);
    }

    [Fact]
    public async Task A_registrar_registers_without_issuing_and_the_deputy_decides()
    {
        var a = await OpenAsync();
        var who = await ApplicantAsync(a);
        var id = await SubmitAsync(a, who, Child(a));
        var registrar = await Api.StaffAsync(a.Admin, "registrar");
        var deputy = await Api.StaffAsync(a.Admin, "deputy");
        Assert.Equal(HttpStatusCode.Forbidden, (await TryStepAsync(registrar, id, "accept")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await Flows.GetAsync(Api.Sis, "/admission-setup", deputy)).StatusCode);
        var version = (await StepAsync(deputy, id, "accept")).GetProperty("version").GetInt32();
        Assert.False((await GetAsync($"/admissions/{id}/registration", registrar)).GetProperty("may_issue").GetBoolean());
        Assert.Equal(HttpStatusCode.Forbidden, (await Flows.PostAsync(Api.Sis, $"/admissions/{id}/register", new { version, issue_invoice = true }, registrar)).StatusCode);
        var done = await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/admissions/{id}/register", new { version, issue_invoice = false }, registrar), HttpStatusCode.OK);
        Assert.Equal(0, done.GetProperty("invoices").GetArrayLength());
        var teacher = await Api.StaffAsync(a.Admin, "teacher", kind: "teacher");
        Assert.Equal(HttpStatusCode.Forbidden, (await Flows.GetAsync(Api.Sis, "/admissions", teacher)).StatusCode);
    }

    [Fact]
    public async Task A_student_stays_registered_when_the_invoice_cannot_be_issued()
    {
        var a = await OpenAsync(fees: false);
        var who = await ApplicantAsync(a);
        var id = await SubmitAsync(a, who, Child(a));
        var version = (await StepAsync(a.Admin, id, "accept")).GetProperty("version").GetInt32();
        Assert.Equal(JsonValueKind.Null, (await who.MineAsync(id)).GetProperty("fees").ValueKind); // رسوم لم تُعتمد لا تُقال لولي الأمر
        var done = await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/admissions/{id}/register", new { version, issue_invoice = true }, a.Admin), HttpStatusCode.OK);
        Assert.Equal(0, done.GetProperty("invoices").GetArrayLength());
        Assert.NotNull(done.GetProperty("invoice_problem").GetString());
    }

    // ------------------------------------------------------------- الخطوات

    [Fact]
    public async Task A_returned_application_is_completed_and_a_meeting_is_kept_before_the_decision()
    {
        var a = await OpenAsync(x => { Seats(x, Guid.Parse((string)x["grades"]!.AsArray().Single(g => (int)g!["grade_order"]! == 5)!["grade_id"]!), 10, 10, null, meeting: true); });
        var who = await ApplicantAsync(a);
        var child = Child(a);
        var id = await SubmitAsync(a, who, child);
        await Flows.ReadAsync(await who.SendAsync(HttpMethod.Put, $"/applications/{id}", child), HttpStatusCode.Conflict); // أُرسل فلا يُعدَّل

        await Flows.ReadAsync(await TryStepAsync(a.Admin, id, "return"), HttpStatusCode.BadRequest);
        await StepAsync(a.Admin, id, "return", new JsonObject { ["message"] = "صورة الشهادة غير واضحة" });
        await MessageAsync(who.Phone, "admissions.returned");
        var mine = await who.MineAsync(id);
        Assert.True(mine.GetProperty("editable").GetBoolean());
        Assert.Equal("صورة الشهادة غير واضحة", mine.GetProperty("steps")[0].GetProperty("message").GetString());
        child["version"] = mine.GetProperty("version").GetInt32() - 1;
        Assert.Equal("stale_version", await RefusedAsync(await who.SendAsync(HttpMethod.Put, $"/applications/{id}", child)));
        child["version"] = mine.GetProperty("version").GetInt32();
        child["address"] = "حي الياسمين";
        mine = await Flows.ReadAsync(await who.SendAsync(HttpMethod.Put, $"/applications/{id}", child), HttpStatusCode.OK);
        var back = await Flows.ReadAsync(await who.SendAsync(HttpMethod.Post, $"/applications/{id}/submit", new { version = mine.GetProperty("version").GetInt32(), consent = true }), HttpStatusCode.OK);
        Assert.Equal(("submitted", "resubmitted"), (Status(back), back.GetProperty("steps")[0].GetProperty("kind").GetString()));

        Assert.Equal("meeting_needed", await RefusedAsync(await TryStepAsync(a.Admin, id, "accept")));
        await Flows.ReadAsync(await TryStepAsync(a.Admin, id, "meeting", new JsonObject { ["kind"] = "interview", ["starts_at"] = DateTimeOffset.UtcNow.AddHours(-1), ["place"] = "مكتب القبول" }), HttpStatusCode.BadRequest);
        await StepAsync(a.Admin, id, "meeting", new JsonObject { ["kind"] = "interview", ["starts_at"] = DateTimeOffset.UtcNow.AddDays(2), ["place"] = "مكتب القبول" });
        Assert.Equal("meeting_not_due", await RefusedAsync(await TryStepAsync(a.Admin, id, "meeting-result", new JsonObject { ["attended"] = true })));
        // موعد جديد يلغي الأول. وبعد دقيقة: يومه اليوم
        await StepAsync(a.Admin, id, "meeting", new JsonObject { ["kind"] = "test", ["starts_at"] = DateTimeOffset.UtcNow.AddSeconds(5), ["place"] = "المختبر" });
        Assert.Equal("test", (await who.MineAsync(id)).GetProperty("meeting").GetProperty("kind").GetString());
        await MessageAsync(who.Phone, "admissions.meeting");
        var after = await StepAsync(a.Admin, id, "meeting-result", new JsonObject { ["attended"] = true, ["note"] = "مستواها ممتاز" });
        Assert.Equal(["attended", "cancelled"], after.GetProperty("meetings").EnumerateArray().Select(Status));
        Assert.DoesNotContain("ممتاز", (await who.MineAsync()).GetRawText(), StringComparison.Ordinal);
        Assert.Equal("accepted", Status(await StepAsync(a.Admin, id, "accept")));
    }

    [Fact]
    public async Task A_declined_guardian_sees_the_message_and_not_the_reason()
    {
        var a = await OpenAsync();
        var who = await ApplicantAsync(a);
        var id = await SubmitAsync(a, who, Child(a));
        await Flows.ReadAsync(await TryStepAsync(a.Admin, id, "decline", new JsonObject { ["reason"] = "bad" }), HttpStatusCode.BadRequest);
        await StepAsync(a.Admin, id, "decline", new JsonObject { ["reason"] = "assessment", ["message"] = "نعتذر لكم هذا العام", ["internal_note"] = "ملاحظة سرية" });
        await MessageAsync(who.Phone, "admissions.declined");
        var mine = (await who.MineAsync(id)).GetRawText();
        Assert.Contains("نعتذر", mine, StringComparison.Ordinal);
        Assert.DoesNotContain("assessment", mine, StringComparison.Ordinal);
        Assert.DoesNotContain("سرية", mine, StringComparison.Ordinal);
        Assert.Equal("application_status", await RefusedAsync(await TryStepAsync(a.Admin, id, "accept")));
        // ويقدّم للطفل نفسه ثانية
        Assert.NotEqual(id, await SubmitAsync(a, who, Child(a, id: (await GetAsync($"/admissions/{id}", a.Admin)).GetProperty("data").GetProperty("id_number").GetString())));
    }

    [Fact]
    public async Task The_last_seat_goes_to_one_and_the_rest_wait_in_order()
    {
        var a = await OpenAsync();
        var people = new List<(Applicant Who, Guid Id)>();
        for (var i = 0; i < 4; i++)
        {
            var who = await ApplicantAsync(a);
            people.Add((who, await SubmitAsync(a, who, Child(a, $"طالب {i} الحربي", "G7", i % 2 == 0 ? "male" : "female"))));
        }

        // مقعدان مختلطان، وأربعة يُقبلون في اللحظة نفسها
        var answers = await Task.WhenAll(people.Select(async p => await TryStepAsync(a.Admin, p.Id, "accept")));
        Assert.Equal(2, answers.Count(r => r.StatusCode == HttpStatusCode.OK));
        foreach (var refused in answers.Where(r => r.StatusCode != HttpStatusCode.OK))
        {
            Assert.Equal("no_seats", await RefusedAsync(refused));
        }

        var list = await GetAsync("/admissions", a.Admin);
        var pool = list.GetProperty("seats").EnumerateArray().Single(p => p.GetProperty("gender").GetString() == "mixed");
        Assert.Equal((2, 0, 2), (pool.GetProperty("taken").GetInt32(), pool.GetProperty("free").GetInt32(), pool.GetProperty("pending").GetInt32()));
        var grade = (await Flows.ReadAsync(await Api.Sis.GetAsync($"apply/{a.Slug}", Ct), HttpStatusCode.OK)).GetProperty("rounds")[0].GetProperty("grades").EnumerateArray().Single(g => g.GetProperty("gender").GetString() == "mixed");
        Assert.True(grade.GetProperty("full").GetBoolean());

        // من قدّم بعد الامتلاء ينتظر وحده، ومن أُدخل القائمة بعده يليه
        var late = await ApplicantAsync(a);
        var lateId = await SubmitAsync(a, late, Child(a, "متأخر الشهري", "G7", "male"), "waitlisted");
        await MessageAsync(late.Phone, "admissions.waitlisted");
        var pendingId = people[answers.ToList().FindIndex(r => r.StatusCode != HttpStatusCode.OK)].Id;
        await StepAsync(a.Admin, pendingId, "waitlist");
        var waiting = (await GetAsync("/admissions?status=waitlisted", a.Admin)).GetProperty("items").EnumerateArray().ToList();
        Assert.Equal([(lateId, 1), (pendingId, 2)], waiting.Select(w => (w.GetProperty("id").GetGuid(), w.GetProperty("waiting_position").GetInt32())));
        Assert.DoesNotContain("position", (await late.MineAsync()).GetRawText(), StringComparison.Ordinal);

        // اعتذر مقبول: خلا مقعد، فيُقبل المنتظر
        var winner = people[answers.ToList().FindIndex(r => r.StatusCode == HttpStatusCode.OK)];
        await Flows.ReadAsync(await winner.Who.SendAsync(HttpMethod.Post, $"/applications/{winner.Id}/withdraw", new { version = (await winner.Who.MineAsync(winner.Id)).GetProperty("version").GetInt32() }), HttpStatusCode.OK);
        Assert.Equal("accepted", Status(await StepAsync(a.Admin, lateId, "accept")));
    }

    [Fact]
    public async Task An_accepted_applicant_of_a_planned_year_waits_until_the_year_opens()
    {
        var a = await OpenAsync();
        var next = await Academy.YearAsync(Api, a.Admin, "2027-2028");
        var setup = JsonNode.Parse((await GetAsync($"/admission-setup?academicYearId={next}", a.Admin)).GetRawText())!.AsObject();
        // المقترح للعام القادم من شعبه، ولا شعب له بعد
        Assert.All(setup["grades"]!.AsArray(), g => Assert.Null(g!["suggested_girls"]));
        setup["opens_on"] = Today.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
        setup["closes_on"] = Today.AddDays(60).ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
        Seats(setup, a.S.Grades["G5"], null, 5, null);
        await Flows.ReadAsync(await Flows.PutAsync(Api.Sis, "/admission-setup", setup, a.Admin), HttpStatusCode.OK);
        var who = await ApplicantAsync(a);
        var child = Child(a);
        child["academic_year_id"] = next.ToString();
        var id = await SubmitAsync(a, who, child);
        Assert.StartsWith("ADM-2027-", (await who.MineAsync(id)).GetProperty("number").GetString(), StringComparison.Ordinal);
        var version = (await StepAsync(a.Admin, id, "accept")).GetProperty("version").GetInt32();
        Assert.Equal("year_not_open", (await GetAsync($"/admissions/{id}/registration", a.Admin)).GetProperty("problem").GetString());
        Assert.Equal("year_not_open", await RefusedAsync(await Flows.PostAsync(Api.Sis, $"/admissions/{id}/register", new { version, issue_invoice = false }, a.Admin)));
    }

    // ------------------------------------------------------------- الصفحة العامة: الحماية والخصوصية

    [Fact]
    public async Task A_code_costs_a_proof_and_is_limited_for_a_phone_across_schools()
    {
        var a = await OpenAsync();
        var b = await OpenAsync();
        var who = new Applicant(Host, a.Slug, Flows.UniquePhone());
        Assert.Equal("proof_invalid", await RefusedAsync(await who.CodeAsync(new { token = "1.x", number = 1 })));
        var other = new Applicant(Host, b.Slug, who.Phone);
        Assert.Equal("proof_invalid", await RefusedAsync(await who.CodeAsync(await other.ProofAsync()))); // إثبات مدرسة أخرى
        var proof = await who.ProofAsync();
        await Flows.ReadAsync(await who.CodeAsync(proof), HttpStatusCode.NoContent);
        Assert.Equal("proof_invalid", await RefusedAsync(await who.CodeAsync(proof))); // صُرف
        // إثبات واحد من عشر طلبات متزامنة يرسل رسالة واحدة
        var shared = await who.ProofAsync();
        var parallel = await Task.WhenAll(Enumerable.Range(0, 10).Select(_ => who.CodeAsync(shared)));
        Assert.Equal(1, parallel.Count(r => r.StatusCode == HttpStatusCode.NoContent));
        await Flows.ReadAsync(await other.CodeAsync(), HttpStatusCode.NoContent);
        Assert.Equal("too_many_codes", await RefusedAsync(await who.CodeAsync(), HttpStatusCode.TooManyRequests)); // ثلاثة في عشر دقائق، في المدرستين
        Assert.Equal(3, (await Host.SisDb.QueryAsync($"SELECT count(*)::int FROM admission.phone_code WHERE phone = '{who.Phone}'", r => r.GetInt32(0)))[0]);
        await Host.SisDb.ExecuteAsync($"UPDATE admission.phone_code SET created_at = created_at - interval '1 hour' WHERE phone = '{who.Phone}'");
        await Host.SisDb.ExecuteAsync($"INSERT INTO admission.phone_code (id, tenant_id, phone, code_hash, created_at, expires_at) SELECT gen_random_uuid(), tenant_id, phone, code_hash, created_at, expires_at FROM admission.phone_code CROSS JOIN generate_series(1, 3) WHERE phone = '{who.Phone}'");
        Assert.Equal("too_many_codes_today", await RefusedAsync(await who.CodeAsync(), HttpStatusCode.TooManyRequests));

        foreach (var bad in new[] { "+14155550123", "0112345678", "05123", "" })
        {
            await Flows.ReadAsync(await who.CodeAsync(new { token = "x", number = 1 }, bad), HttpStatusCode.BadRequest);
        }
    }

    [Fact]
    public async Task A_school_under_attack_gets_harder_proofs_and_then_a_ceiling()
    {
        var a = await OpenAsync();
        Task FillAsync(int count) => Host.SisDb.ExecuteAsync($"INSERT INTO admission.phone_code (id, tenant_id, phone, code_hash, expires_at) SELECT gen_random_uuid(), '{a.S.School.TenantId}', '+96659' || lpad(n::text, 7, '0'), decode(repeat('00', 32), 'hex'), now() FROM generate_series(1, {count}) n");
        var who = new Applicant(Host, a.Slug, Flows.UniquePhone());
        async Task<int> MaxAsync() => (await Flows.ReadAsync(await who.SendAsync(HttpMethod.Post, "/challenge"), HttpStatusCode.OK)).GetProperty("max").GetInt32();
        Assert.Equal(ProofOfWork.Easy, await MaxAsync());
        await FillAsync(ApplicantAccess.BusyPerHour);
        Assert.Equal(ProofOfWork.Hard, await MaxAsync());
        await FillAsync(ApplicantAccess.SchoolPerHour - ApplicantAccess.BusyPerHour);
        Assert.Equal("too_many_codes", await RefusedAsync(await who.CodeAsync(), HttpStatusCode.TooManyRequests));
    }

    [Fact]
    public async Task A_wrong_code_has_five_tries_and_a_code_works_once()
    {
        var a = await OpenAsync();
        var who = new Applicant(Host, a.Slug, Flows.UniquePhone());
        await Flows.ReadAsync(await who.CodeAsync(), HttpStatusCode.NoContent);
        var code = who.LastCode();
        var wrong = code == "000000" ? "111111" : "000000";
        Task<HttpResponseMessage> EnterAsync(string value) => who.SendAsync(HttpMethod.Post, "/session", new { phone = who.Phone, code = value });
        for (var i = 0; i < 5; i++)
        {
            Assert.Equal("code_wrong", await RefusedAsync(await EnterAsync(wrong)));
        }

        Assert.Equal("code_expired", await RefusedAsync(await EnterAsync(code)));
        await Flows.ReadAsync(await who.CodeAsync(), HttpStatusCode.NoContent);
        var arabic = new string([.. who.LastCode().Select(c => (char)('٠' + (c - '0')))]);
        var token = (await Flows.ReadAsync(await EnterAsync(arabic), HttpStatusCode.OK)).GetProperty("token").GetString()!;
        Assert.Equal("code_expired", await RefusedAsync(await EnterAsync(who.LastCode())));

        Assert.Equal("applicant_session", await RefusedAsync(await who.SendAsync(HttpMethod.Get, "/applications"), HttpStatusCode.Unauthorized));
        who.Token = token;
        Assert.Equal(0, (await who.MineAsync()).GetArrayLength());
        // الرمز لا يُحفظ كما هو، ولا رمز الجلسة
        Assert.Equal(0, (await Host.SisDb.QueryAsync($"SELECT count(*)::int FROM admission.session WHERE token_hash = convert_to('{token}', 'UTF8')", r => r.GetInt32(0)))[0]);
        await Flows.ReadAsync(await who.SendAsync(HttpMethod.Delete, "/session"), HttpStatusCode.NoContent);
        Assert.Equal(HttpStatusCode.Unauthorized, (await who.SendAsync(HttpMethod.Get, "/applications")).StatusCode);
    }

    [Fact]
    public async Task An_applicant_reaches_only_their_own_applications_in_their_own_school()
    {
        var a = await OpenAsync();
        var b = await OpenAsync();
        var owner = await ApplicantAsync(a);
        var id = await SubmitAsync(a, owner, Child(a));
        var file = (await owner.MineAsync(id)).GetProperty("files")[0].GetProperty("id").GetGuid();
        var stranger = await ApplicantAsync(a);
        Assert.Equal(0, (await stranger.MineAsync()).GetArrayLength());
        foreach (var (method, path, body) in new (HttpMethod, string, object?)[]
        {
            (HttpMethod.Put, $"/applications/{id}", Child(a)), (HttpMethod.Delete, $"/applications/{id}", null), (HttpMethod.Delete, $"/applications/{id}/files/{file}", null),
            (HttpMethod.Post, $"/applications/{id}/submit", new { version = 1, consent = true }), (HttpMethod.Post, $"/applications/{id}/confirm", new { version = 1 }), (HttpMethod.Post, $"/applications/{id}/withdraw", new { version = 1 }),
        })
        {
            await Flows.ReadAsync(await stranger.SendAsync(method, path, body), HttpStatusCode.NotFound);
        }

        await Flows.ReadAsync(await stranger.UploadAsync(id, a.IdDocument, Pdf), HttpStatusCode.NotFound);

        // جلسة مدرسة لا تفتح أخرى، وموظف مدرسة لا يرى طلبات غيرها
        var crossed = new Applicant(Host, b.Slug, owner.Phone) { Token = owner.Token };
        Assert.Equal(HttpStatusCode.Unauthorized, (await crossed.SendAsync(HttpMethod.Get, "/applications")).StatusCode);
        await Flows.ReadAsync(await Flows.GetAsync(Api.Sis, $"/admissions/{id}", b.Admin), HttpStatusCode.NotFound);
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/admissions/{id}/accept", new { version = 1 }, b.Admin), HttpStatusCode.NotFound);

        // صف أو عام مدرسة أخرى
        var child = Child(b);
        await Flows.ReadAsync(await owner.SendAsync(HttpMethod.Post, "/applications", child), HttpStatusCode.Conflict);
        await Flows.ReadAsync(await owner.UploadAsync(id, b.IdDocument, Pdf), HttpStatusCode.Conflict); // أُرسل، ولا يُقبل فيه شيء
    }

    [Fact]
    public async Task The_same_child_from_another_phone_is_accepted_quietly_and_flagged_to_the_school()
    {
        var a = await OpenAsync();
        var id = RegistrationTests.ValidId();
        var father = await ApplicantAsync(a);
        var first = await SubmitAsync(a, father, Child(a, id: id));
        Assert.Equal("application_exists", await RefusedAsync(await father.SendAsync(HttpMethod.Post, "/applications", Child(a, id: id))));
        var mother = await ApplicantAsync(a);
        var second = await SubmitAsync(a, mother, Child(a, id: id)); // لا يقال لها إن له طلبًا
        Assert.Equal(first, Assert.Single((await GetAsync($"/admissions/{second}", a.Admin)).GetProperty("same_child").EnumerateArray()).GetProperty("application_id").GetGuid());
        Assert.All((await GetAsync("/admissions", a.Admin)).GetProperty("items").EnumerateArray(), i => Assert.True(i.GetProperty("duplicate").GetBoolean()));

        // سُجّل من أحدهما: لا يُسجَّل من الآخر
        foreach (var application in new[] { first, second })
        {
            await StepAsync(a.Admin, application, "accept");
        }

        async Task<HttpResponseMessage> RegisterAsync(Guid x) => await Flows.PostAsync(Api.Sis, $"/admissions/{x}/register", new { version = (await GetAsync($"/admissions/{x}", a.Admin)).GetProperty("version").GetInt32(), issue_invoice = false }, a.Admin);
        await Flows.ReadAsync(await RegisterAsync(first), HttpStatusCode.OK);
        Assert.Equal("student_exists", await RefusedAsync(await RegisterAsync(second)));
        Assert.Equal("accepted", Status(await GetAsync($"/admissions/{second}", a.Admin)));
    }

    [Fact]
    public async Task Admissions_belong_to_the_complete_plan_alone()
    {
        var school = await Api.CreateSchoolAsync("sis-essentials");
        var (_, admin) = await Api.SchoolAdminAsync(school);
        foreach (var path in new[] { "/admissions", "/admission-setup", "/admission-deletions" })
        {
            Assert.Equal(HttpStatusCode.Forbidden, (await Flows.GetAsync(Api.Sis, path, admin)).StatusCode);
        }

        // صفحة ضُبطت ثم خرجت الميزة من الباقة: كأنها غير موجودة
        var a = await OpenAsync();
        await Host.SisDb.ExecuteAsync($"UPDATE ref.entitlement SET enabled = false WHERE tenant_id = '{a.S.School.TenantId}' AND feature_code = 'sis.admissions'");
        Assert.Equal("apply_unknown", await RefusedAsync(await Api.Sis.GetAsync($"apply/{a.Slug}", Ct), HttpStatusCode.NotFound));
        Assert.Equal("apply_unknown", await RefusedAsync(await Api.Sis.GetAsync("apply/no-such-school", Ct), HttpStatusCode.NotFound));
    }

    [Fact]
    public async Task What_cannot_be_registered_is_refused_when_applying()
    {
        var a = await OpenAsync();
        var who = await ApplicantAsync(a);
        async Task<JsonElement> BadAsync(Action<JsonObject> change, HttpStatusCode status = HttpStatusCode.BadRequest)
        {
            var child = Child(a);
            change(child);
            return await Flows.ReadAsync(await who.SendAsync(HttpMethod.Post, "/applications", child), status);
        }

        static IEnumerable<string> Fields(JsonElement problem) => problem.GetProperty("errors").EnumerateObject().Select(p => p.Name);
        Assert.Contains("id_number", Fields(await BadAsync(c => c["id_number"] = "1234567890")));
        Assert.Contains("guardian_name", Fields(await BadAsync(c => c["guardian_name"] = null)));
        Assert.Contains("birth_date", Fields(await BadAsync(c => c["birth_date"] = "1990-01-01")));
        Assert.Contains("second_phone", Fields(await BadAsync(c => c["second_phone"] = who.Phone)));
        Assert.Contains("second_name", Fields(await BadAsync(c => (c["second_name"], c["second_phone"], c["payer"]) = (null, null, "second"))));
        Assert.Equal("grade_not_open", RegistrationTests.Code(await BadAsync(c => c["grade_id"] = a.S.Grades["G12"].ToString(), HttpStatusCode.Conflict)));

        for (var i = 0; i < 10; i++)
        {
            await DraftAsync(who, Child(a));
        }

        Assert.Equal("too_many_applications", RegistrationTests.Code(await BadAsync(_ => { }, HttpStatusCode.Conflict)));
        await Host.SisDb.ExecuteAsync($"UPDATE admission.round SET closes_on = opens_on WHERE tenant_id = '{a.S.School.TenantId}'");
        Assert.Equal("round_closed", RegistrationTests.Code(await BadAsync(_ => { }, HttpStatusCode.Conflict)));
        Assert.Equal(0, (await Flows.ReadAsync(await Api.Sis.GetAsync($"apply/{a.Slug}", Ct), HttpStatusCode.OK)).GetProperty("rounds").GetArrayLength());
    }

    [Fact]
    public async Task An_uploaded_file_is_checked_and_a_phone_photo_stands_upright()
    {
        var a = await OpenAsync();
        var who = await ApplicantAsync(a);
        var id = (await DraftAsync(who, Child(a))).GetProperty("id").GetGuid();
        async Task<string> RefusedFileAsync(byte[] bytes) => await RefusedAsync(await who.UploadAsync(id, a.IdDocument, bytes));
        Assert.Equal("file_infected", await RefusedFileAsync([.. Pdf, .. Encoding.ASCII.GetBytes("EICAR-STANDARD-" + "ANTIVIRUS-TEST-FILE")]));
        Assert.Equal("file_unsafe", await RefusedFileAsync(Encoding.ASCII.GetBytes("%PDF-1.4\n1 0 obj << /OpenAction << /S /JavaScript /JS (app.alert(1)) >> >> endobj")));
        Assert.Equal("file_not_supported", await RefusedFileAsync(Encoding.ASCII.GetBytes("<html><script>alert(1)</script></html>")));
        Assert.Equal("file_empty", await RefusedFileAsync([]));
        Assert.Equal("file_too_large", await RefusedFileAsync(new byte[(5 * 1024 * 1024) + 1]));
        await Flows.ReadAsync(await who.UploadAsync(id, Guid.NewGuid(), Pdf), HttpStatusCode.NotFound);

        var saved = await Flows.ReadAsync(await who.UploadAsync(id, a.IdDocument, SidewaysPhoto(), "image/jpeg"), HttpStatusCode.OK);
        var file = Assert.Single(saved.GetProperty("files").EnumerateArray());
        using var opened = await Api.Sis.GetAsync(file.GetProperty("link").GetProperty("path").GetString()!, Ct);
        Assert.Equal("image/jpeg", opened.Content.Headers.ContentType!.MediaType);
        Assert.DoesNotContain("child", opened.Content.Headers.ContentDisposition?.ToString() ?? "", StringComparison.Ordinal);
        using var upright = SKBitmap.Decode(await opened.Content.ReadAsByteArrayAsync(Ct));
        Assert.Equal((40, 80), (upright.Width, upright.Height));
        Assert.True(upright.GetPixel(20, 10).Red > 200 && upright.GetPixel(20, 70).Blue > 200, "The top of the photo is red.");

        await Flows.ReadAsync(await who.UploadAsync(id, a.IdDocument, Pdf), HttpStatusCode.OK);
        await Flows.ReadAsync(await who.UploadAsync(id, a.IdDocument, Pdf), HttpStatusCode.OK);
        Assert.Equal("too_many_files", await RefusedFileAsync(Pdf));
        var left = await Flows.ReadAsync(await who.SendAsync(HttpMethod.Delete, $"/applications/{id}/files/{file.GetProperty("id").GetGuid()}"), HttpStatusCode.OK);
        Assert.Equal(2, left.GetProperty("files").GetArrayLength());
        Assert.Equal(HttpStatusCode.NotFound, (await Api.Sis.GetAsync(file.GetProperty("link").GetProperty("path").GetString()!, Ct)).StatusCode);
        await Host.SisDb.ExecuteAsync($"UPDATE admission.application SET uploads = 60 WHERE id = '{id}'");
        Assert.Equal("too_many_files", await RefusedFileAsync(Pdf));
    }

    /// <summary>صورة جوال مائلة: 80×40 يسارها أحمر، ومكتوب معها أن تُدار 90 درجة، فأعلاها أحمر.</summary>
    private static byte[] SidewaysPhoto()
    {
        using var bitmap = new SKBitmap(80, 40);
        using (var canvas = new SKCanvas(bitmap))
        using (var red = new SKPaint { Color = SKColors.Red })
        {
            canvas.Clear(SKColors.Blue);
            canvas.DrawRect(0, 0, 40, 40, red);
        }

        using var data = bitmap.Encode(SKEncodedImageFormat.Jpeg, 95);
        var jpeg = data.ToArray();
        byte[] exif = [0xFF, 0xE1, 0, 34, .. "Exif"u8, 0, 0, .. "MM"u8, 0, 42, 0, 0, 0, 8, 0, 1, 0x01, 0x12, 0, 3, 0, 0, 0, 1, 0, 6, 0, 0, 0, 0, 0, 0];
        return [.. jpeg[..2], .. exif, .. jpeg[2..]];
    }

    // ------------------------------------------------------------- الحذف والإعداد

    [Fact]
    public async Task Data_of_who_was_not_registered_is_deleted_after_the_period_and_a_line_proves_it()
    {
        var a = await OpenAsync();
        var retention = Host.Sis.Services.GetRequiredService<AdmissionRetention>();
        var tenant = a.S.School.TenantId;
        var who = await ApplicantAsync(a);
        var declined = await SubmitAsync(a, who, Child(a, "سر الأسرار"));
        await StepAsync(a.Admin, declined, "decline", new JsonObject { ["reason"] = "no_seats" });
        var draft = (await DraftAsync(who, Child(a))).GetProperty("id").GetGuid();
        await Flows.ReadAsync(await who.UploadAsync(draft, a.IdDocument, Pdf), HttpStatusCode.OK);
        var registered = await SubmitAsync(a, who, Child(a));
        var version = (await StepAsync(a.Admin, registered, "accept")).GetProperty("version").GetInt32();
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/admissions/{registered}/register", new { version, issue_invoice = false }, a.Admin), HttpStatusCode.OK);
        var link = (await GetAsync($"/admissions/{declined}", a.Admin)).GetProperty("files")[0].GetProperty("link").GetProperty("path").GetString()!;
        Assert.Equal(Today.AddDays(90).ToString("yyyy-MM-dd", CultureInfo.InvariantCulture), (await GetAsync($"/admissions/{declined}", a.Admin)).GetProperty("deletes_on").GetString());

        var now = DateTimeOffset.UtcNow;
        Assert.Equal(0, await retention.RunAsync(now.AddDays(6), tenant, Ct));
        Assert.Equal(1, await retention.RunAsync(now.AddDays(8), tenant, Ct)); // المسودة
        // المدرسة أطالت المدة: من أرسل قبلها على ما قيل له. ويعمل وإن خرجت الميزة من الباقة
        await Host.SisDb.ExecuteAsync($"UPDATE admission.settings SET retention_days = 365 WHERE tenant_id = '{tenant}'; UPDATE ref.entitlement SET enabled = false WHERE tenant_id = '{tenant}'");
        Assert.Equal(0, await retention.RunAsync(now.AddDays(89), tenant, Ct));
        Assert.Equal(1, await retention.RunAsync(now.AddDays(91), tenant, Ct));
        Assert.Equal(0, await retention.RunAsync(now.AddDays(1000), tenant, Ct)); // المسجَّل يبقى مع ملفه
        await Host.SisDb.ExecuteAsync($"UPDATE ref.entitlement SET enabled = true WHERE tenant_id = '{tenant}'");

        await Flows.ReadAsync(await Flows.GetAsync(Api.Sis, $"/admissions/{declined}", a.Admin), HttpStatusCode.NotFound);
        Assert.Equal(HttpStatusCode.NotFound, (await Api.Sis.GetAsync(link, Ct)).StatusCode);
        var lines = await GetAsync("/admission-deletions", a.Admin);
        Assert.Equal([("retention", 2), ("draft_expired", 1)], lines.EnumerateArray().Select(l => (l.GetProperty("reason").GetString()!, l.GetProperty("files").GetInt32())));
        Assert.DoesNotContain("الأسرار", lines.GetRawText(), StringComparison.Ordinal);
        foreach (var table in new[] { "step", "attachment", "meeting" })
        {
            Assert.Equal(0, (await Host.SisDb.QueryAsync($"SELECT count(*)::int FROM admission.{table} WHERE application_id = '{declined}'", r => r.GetInt32(0)))[0]);
        }

        Assert.Equal(2, (await RegistrationTests.EventuallyAsync(() => Host.CoreDb.QueryAsync($"SELECT count(*)::int FROM audit.event WHERE data_tenant_id = '{tenant}' AND action = 'admission.deleted'", r => r.GetInt32(0)), n => n[0] == 2))[0]);
        // ولا أثر لاسم الطفل في سجل رسائل النواة
        Assert.Equal(0, (await Host.CoreDb.QueryAsync($"SELECT count(*)::int FROM notify.message m WHERE tenant_id = '{tenant}' AND m::text LIKE '%الأسرار%'", r => r.GetInt32(0)))[0]);
    }

    [Fact]
    public async Task A_guardian_discards_a_draft_at_once()
    {
        var a = await OpenAsync();
        var who = await ApplicantAsync(a);
        var id = (await DraftAsync(who, Child(a))).GetProperty("id").GetGuid();
        await Flows.ReadAsync(await who.SendAsync(HttpMethod.Delete, $"/applications/{id}"), HttpStatusCode.NoContent);
        Assert.Equal(0, (await who.MineAsync()).GetArrayLength());
        Assert.Equal("draft_discarded", Assert.Single((await GetAsync("/admission-deletions", a.Admin)).EnumerateArray()).GetProperty("reason").GetString());
    }

    [Fact]
    public async Task Discarding_and_withdrawing_do_not_reset_what_one_phone_may_do()
    {
        var a = await OpenAsync();
        var who = await ApplicantAsync(a);
        for (var i = 0; i < 10; i++)
        {
            await Flows.ReadAsync(await who.SendAsync(HttpMethod.Delete, $"/applications/{(await DraftAsync(who, Child(a))).GetProperty("id").GetGuid()}"), HttpStatusCode.NoContent);
        }

        Assert.Equal("too_many_applications_today", await RefusedAsync(await who.SendAsync(HttpMethod.Post, "/applications", Child(a))));

        // جلسة جديدة تفتح عشرًا أخرى، والمرفوض من الملفات محسوب كغيره
        await who.SignInAsync();
        var id = (await DraftAsync(who, Child(a))).GetProperty("id").GetGuid();
        Assert.Equal("file_not_supported", await RefusedAsync(await who.UploadAsync(id, a.IdDocument, Encoding.ASCII.GetBytes("not a document"))));
        await Flows.ReadAsync(await who.UploadAsync(id, a.IdDocument, Pdf), HttpStatusCode.OK);
        var used = await Host.SisDb.QueryAsync($"SELECT uploads::int, drafts::int FROM admission.session WHERE phone = '{who.Phone}' ORDER BY created_at DESC LIMIT 1", r => (r.GetInt32(0), r.GetInt32(1)));
        Assert.Equal((2, 1), used[0]);
        await Host.SisDb.ExecuteAsync($"UPDATE admission.session SET uploads = 60 WHERE phone = '{who.Phone}'");
        Assert.Equal("too_many_uploads", await RefusedAsync(await who.UploadAsync(id, a.Certificate, Pdf)));

        // ومن أرسل وسحب عشرًا في يوم ينتظر الغد ولو دخل برمز جديد
        await Host.SisDb.ExecuteAsync($"INSERT INTO admission.application (id, tenant_id, academic_year_id, grade_id, phone, locale, legal_name, birth_date, gender, nationality, id_type, id_number, guardian_name, relationship, payer, status, closed_at, number, submitted_at, retention_days) SELECT gen_random_uuid(), tenant_id, academic_year_id, grade_id, phone, locale, legal_name, birth_date, gender, nationality, id_type, id_number, guardian_name, relationship, payer, 'withdrawn', now(), 'ADM-2026-9' || lpad(n::text, 5, '0'), now(), 90 FROM admission.application, generate_series(1, 9) n WHERE id = '{id}'");
        Assert.Equal("too_many_applications_today", await RefusedAsync(await who.SendAsync(HttpMethod.Post, "/applications", Child(a))));
    }

    [Fact]
    public async Task The_setup_refuses_a_taken_address_and_mixed_seats_with_boys_and_girls()
    {
        var a = await OpenAsync();
        var b = await SetupAsync();
        var fresh = await GetAsync($"/admission-setup?academicYearId={b.Year}", b.Admin);
        Assert.Equal((JsonValueKind.Null, 3), (fresh.GetProperty("slug").ValueKind, fresh.GetProperty("documents").GetArrayLength()));
        // مقترح العام المفتوح: 28 مقعدًا في 5A ولا طالبة بعد
        Assert.Equal(28, fresh.GetProperty("grades").EnumerateArray().Single(g => g.GetProperty("grade_id").GetGuid() == b.Grades["G5"]).GetProperty("suggested_girls").GetInt32());
        Assert.Equal("slug_taken", await RefusedAsync(await SaveAsync(b, a.Slug)));
        foreach (var slug in new[] { "ab", "Has Space", "noor", "-x-", "مدرسة" })
        {
            await Flows.ReadAsync(await SaveAsync(b, slug), HttpStatusCode.BadRequest);
        }

        var good = "s" + Guid.NewGuid().ToString("N")[..12];
        await Flows.ReadAsync(await SaveAsync(b, good, x => Seats(x, b.Grades["G5"], 5, null, 5)), HttpStatusCode.BadRequest);
        await Flows.ReadAsync(await SaveAsync(b, good, x => x["retention_days"] = 10), HttpStatusCode.BadRequest);
        await Flows.ReadAsync(await SaveAsync(b, good, x => x["documents"]![0]!["id"] = a.IdDocument.ToString()), HttpStatusCode.BadRequest); // مستند مدرسة أخرى
        var saved = await Flows.ReadAsync(await SaveAsync(b, good, x => x["documents"]!.AsArray().RemoveAt(2)), HttpStatusCode.OK);
        Assert.Equal(2, saved.GetProperty("documents").GetArrayLength());
    }

    [Fact]
    public async Task Core_sends_a_direct_message_only_from_admission_templates_to_a_saudi_mobile_and_once()
    {
        var school = await Api.CreateSchoolAsync();
        var service = await Api.ServiceAsync("core.notifications.send");
        var phone = Flows.UniquePhone();
        async Task<HttpResponseMessage> SendAsync(string template, string to, string key, Session? who)
        {
            using var request = new HttpRequestMessage(HttpMethod.Post, "notifications/direct")
            {
                Content = JsonContent.Create(new { tenant_id = school.TenantId, template_code = template, phone = to, locale = "en", variables = new { school = "م", school_en = "S", code = "123456" } }, options: Flows.Json),
            };
            request.Headers.Add("Idempotency-Key", key);
            if (who is not null)
            {
                request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", who.AccessToken);
            }

            return await Api.Core.SendAsync(request, Ct);
        }

        var first = await Flows.ReadAsync(await SendAsync("admissions.code", phone, "direct-key-1:" + school.TenantId, service), HttpStatusCode.Accepted);
        var second = await Flows.ReadAsync(await SendAsync("admissions.code", phone, "direct-key-1:" + school.TenantId, service), HttpStatusCode.Accepted);
        Assert.Equal(first.GetRawText(), second.GetRawText());
        var row = Assert.Single(await Host.CoreDb.QueryAsync($"SELECT m::text FROM notify.message m WHERE tenant_id = '{school.TenantId}' AND template_code = 'admissions.code'", r => r.GetString(0)));
        Assert.DoesNotContain("123456", row, StringComparison.Ordinal);
        Assert.DoesNotContain(phone, row, StringComparison.Ordinal);
        await Flows.ReadAsync(await SendAsync("auth.otp", phone, "direct-key-2", service), HttpStatusCode.BadRequest);
        await Flows.ReadAsync(await SendAsync("admissions.nothing", phone, "direct-key-3", service), HttpStatusCode.BadRequest);
        await Flows.ReadAsync(await SendAsync("admissions.code", "+14155550123", "direct-key-4", service), HttpStatusCode.BadRequest);
        Assert.Equal(HttpStatusCode.Unauthorized, (await SendAsync("admissions.code", phone, "direct-key-5", null)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await SendAsync("admissions.code", phone, "direct-key-6", await Api.ServiceAsync())).StatusCode);
    }

    [Fact]
    public async Task The_applicant_tables_are_closed_to_a_connection_without_a_school()
    {
        var a = await OpenAsync();
        await SubmitAsync(a, await ApplicantAsync(a), Child(a));
        var db = Host.Sis.Services.GetRequiredService<TenantDataSource>();
        await using var tx = await db.BeginWithoutTenantAsync(Ct);
        await using var cmd = tx.CreateCommand("SELECT (SELECT count(*) FROM admission.application) + (SELECT count(*) FROM admission.phone_code) + (SELECT count(*) FROM admission.session)");
        Assert.Equal(0L, await cmd.ExecuteScalarAsync(Ct));
        await using var other = await db.BeginAsync(new TenantId(Guid.NewGuid()), Ct);
        await using var again = other.CreateCommand("SELECT count(*) FROM admission.application");
        Assert.Equal(0L, await again.ExecuteScalarAsync(Ct));
    }
}
