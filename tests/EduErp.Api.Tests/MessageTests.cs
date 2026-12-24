using System.Globalization;
using System.Net;
using System.Text.Json;
using EduErp.Core.Notifications;
using EduErp.Platform;
using EduErp.Sis.Communication;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Api.Tests;

/// <summary>رسائل المدرسة: لمن تصل وكم تكلّف قبل إرسالها، ومن وصلته بعده، وما يوقفه ولي الأمر. والإعلانات لمن وُجّهت إليه وحده.</summary>
public sealed class MessageTests(ApiHost host)
{
    private readonly Flows _api = new(host);

    private static readonly DateOnly Today = DateOnly.FromDateTime(DateTime.UtcNow.AddHours(3)); // توقيت الرياض

    private static string Day(DateOnly date) => date.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);

    private async Task<JsonElement> GetAsync(string url, Session session, HttpStatusCode status = HttpStatusCode.OK) => await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, url, session), status);

    private static async Task<JsonElement> ReadAsync(Task<HttpResponseMessage> response, HttpStatusCode status = HttpStatusCode.OK) => await Flows.ReadAsync(await response, status);

    private static async Task<string> RefusedAsync(Task<HttpResponseMessage> response, HttpStatusCode status = HttpStatusCode.Conflict) => RegistrationTests.Code(await ReadAsync(response, status));

    private sealed record Setup(School School, Session Admin, Guid Girls, Guid Boys, Guid Grade4, Guid Grade5);

    private async Task<Setup> SetupAsync()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var start = Today.AddDays(-100);
        var (_, grades) = await Academy.OpenYearAsync(_api, admin, $"{start.Year}-{start.Year + 1}", Day(start), Day(Today.AddDays(150)));
        var girls = (await Academy.SectionAsync(_api, admin, grades["G4"], "4A", 60, "girls")).GetProperty("id").GetGuid();
        var boys = (await Academy.SectionAsync(_api, admin, grades["G5"], "5C", 60, "boys")).GetProperty("id").GetGuid();
        return new Setup(school, admin, girls, boys, grades["G4"], grades["G5"]);
    }

    private static object Guardian(string name, string phone, bool primary) =>
        new { name = new { ar = name }, phone, relationship = primary ? "father" : "mother", is_financially_responsible = primary, is_primary_contact = primary };

    private async Task<Guid> StudentAsync(Setup s, bool girl, string name, params object[] guardians) => (await ReadAsync(Flows.PostAsync(_api.Sis, "/students", new
    {
        legal_name = new { ar = name },
        birth_date = "2016-03-14",
        gender = girl ? "female" : "male",
        nationality = "SA",
        id_type = "national_id",
        id_number = RegistrationTests.ValidId(),
        grade_id = girl ? s.Grade4 : s.Grade5,
        section_id = girl ? s.Girls : s.Boys,
        enrolled_on = Day(Today.AddDays(-90)),
        guardians,
    }, s.Admin), HttpStatusCode.Created)).GetProperty("id").GetGuid();

    private static object Content(string text, string audience = "all", bool both = false, string? english = null, params Guid[] ids) =>
        new { title = "تقديم الانصراف", title_en = english is null ? null : "Early finish", text, text_en = english, audience, audience_ids = ids, both_guardians = both };

    private static object Request(object content, string sms, decimal cost = 0, Guid? id = null) => new { request_id = id ?? Guid.NewGuid(), content, sms, accepted_cost = cost };

    private async Task<JsonElement> SentAsync(Setup s, object request, Session? who = null)
    {
        var id = (await ReadAsync(Flows.PostAsync(_api.Sis, "/messages", request, who ?? s.Admin), HttpStatusCode.Created)).GetProperty("id").GetGuid();
        return await RegistrationTests.EventuallyAsync(() => GetAsync($"/messages/{id}", who ?? s.Admin), m => m.GetProperty("finished_at").ValueKind != JsonValueKind.Null);
    }

    private static (int Read, int App, int Sms, int Missed) Reach(JsonElement report)
    {
        var r = report.GetProperty("reach");
        return (r.GetProperty("read").GetInt32(), r.GetProperty("app").GetInt32(), r.GetProperty("sms").GetInt32(), r.GetProperty("missed").GetInt32());
    }

    private static JsonElement Option(JsonElement preview, string sms) => preview.GetProperty("options").EnumerateArray().Single(o => o.GetProperty("sms").GetString() == sms);

    [Theory]
    [InlineData(70, 'س', 1)]
    [InlineData(71, 'س', 2)]
    [InlineData(134, 'س', 2)]
    [InlineData(135, 'س', 3)]
    [InlineData(160, 'a', 1)]
    [InlineData(161, 'a', 2)]
    [InlineData(80, '[', 1)] // حرف بخانتين
    [InlineData(81, '[', 2)]
    public void Text_messages_are_counted_in_parts_as_operators_do(int length, char letter, int parts) => Assert.Equal(parts, SmsText.Parts(new string(letter, length)));

    [Fact]
    public async Task The_school_sees_who_gets_the_message_and_its_cost_then_who_received_it()
    {
        var s = await SetupAsync();
        var (father, mother, other) = (Flows.UniquePhone(), Flows.UniquePhone(), Flows.UniquePhone());
        await StudentAsync(s, true, "ريم القحطاني", Guardian("عبدالله القحطاني", father, true), Guardian("نورة القحطاني", mother, false));
        await StudentAsync(s, false, "سيف القحطاني", Guardian("عبدالله القحطاني", father, true)); // أخوها: ولي الأمر نفسه مرة واحدة
        await StudentAsync(s, false, "فهد الشهري", Guardian("ناصر الشهري", other, true));
        var (_, _, session) = await _api.GuardianAsync(s.School, father); // دخل التطبيق

        var name = (await ReadAsync(Flows.PostAsync(_api.Sis, "/messages/preview", new { audience = "all", both_guardians = false }, s.Admin))).GetProperty("sms_text").GetString()!;
        var text = new string('ن', 90 - name.Length); // جزءان مع اسم المدرسة
        var preview = await ReadAsync(Flows.PostAsync(_api.Sis, "/messages/preview", Content(text), s.Admin));
        Assert.Equal((3, 2, 1, 2), (preview.GetProperty("students").GetInt32(), preview.GetProperty("guardians").GetInt32(), preview.GetProperty("not_joined").GetInt32(), preview.GetProperty("parts_ar").GetInt32()));
        Assert.Equal((1, 2, 0m), (Option(preview, "not_joined").GetProperty("recipients").GetInt32(), Option(preview, "not_joined").GetProperty("parts").GetInt32(), Option(preview, "not_joined").GetProperty("cost").GetDecimal()));
        Assert.Equal(4, Option(preview, "all").GetProperty("parts").GetInt32());
        Assert.Equal(3, (await ReadAsync(Flows.PostAsync(_api.Sis, "/messages/preview", Content(text, both: true), s.Admin))).GetProperty("guardians").GetInt32());
        Assert.Equal(1, (await ReadAsync(Flows.PostAsync(_api.Sis, "/messages/preview", Content(text, "sections", false, null, s.Girls), s.Admin))).GetProperty("guardians").GetInt32());
        Assert.Equal(2, (await ReadAsync(Flows.PostAsync(_api.Sis, "/messages/preview", Content(text, "grades", false, null, s.Grade5), s.Admin))).GetProperty("guardians").GetInt32());

        var before = await GetAsync("/messages/allowance", s.Admin);
        var request = Request(Content(text), "not_joined");
        var report = await SentAsync(s, request);
        Assert.Equal((0, 1, 1, 0), Reach(report));
        // الإرسال الفعلي كما عُرض قبله: ما عدّته النواة من سجلها
        Assert.Equal(2, report.GetProperty("sms_parts").GetInt32());
        Assert.Equal(before.GetProperty("used").GetInt32() + 2, (await GetAsync("/messages/allowance", s.Admin)).GetProperty("used").GetInt32());
        Assert.Equal("messages.school", NotificationsModule.LastMessageTo(host.Core.Services, other)!.Template);
        Assert.NotEqual("messages.school", NotificationsModule.LastMessageTo(host.Core.Services, father)!.Template);

        // الضغط مرتين، أو إعادة الطلب بعد انقطاع: الرسالة نفسها
        Assert.Equal(report.GetProperty("id").GetGuid(), (await SentAsync(s, request)).GetProperty("id").GetGuid());
        Assert.Equal(1, (await GetAsync("/messages", s.Admin)).GetProperty("total").GetInt32());

        // قرأها في التطبيق: يظهر في التقرير، والنص كما كُتب
        var inbox = await Flows.ReadAsync(await Flows.GetAsync(_api.Core, "/me/notifications", session), HttpStatusCode.OK);
        var item = inbox.GetProperty("items").EnumerateArray().Single(i => i.GetProperty("category").GetString() == "messages");
        Assert.Equal((text, "تقديم الانصراف"), (item.GetProperty("body").GetProperty("ar").GetString(), item.GetProperty("title").GetProperty("ar").GetString()));
        await Flows.PostAsync(_api.Core, "/me/notifications/read", new { ids = new[] { item.GetProperty("id").GetGuid() } }, session);
        var id = report.GetProperty("id").GetGuid();
        await host.SisDb.ExecuteAsync($"UPDATE comms.broadcast SET reads_synced_at = now() - interval '2 minutes' WHERE id = '{id}'");
        Assert.Equal((1, 0, 1, 0), Reach(await GetAsync($"/messages/{id}", s.Admin)));
        var read = Assert.Single((await GetAsync($"/messages/{id}/recipients?state=read", s.Admin)).GetProperty("items").EnumerateArray());
        Assert.Equal(("عبدالله القحطاني", 2), (read.GetProperty("name").GetProperty("ar").GetString(), read.GetProperty("students").GetArrayLength()));
        Assert.Equal("not_joined", (await GetAsync($"/messages/{id}/recipients?q=ناصر", s.Admin)).GetProperty("items")[0].GetProperty("note").GetString());
        using var file = await Flows.GetAsync(_api.Sis, $"/messages/{id}/export", s.Admin);
        Assert.Equal(HttpStatusCode.OK, file.StatusCode);

        // المدرسة الأخرى لا ترى شيئًا، ولا المعلم
        var (_, stranger) = await _api.SchoolAdminAsync(await _api.CreateSchoolAsync());
        await GetAsync($"/messages/{id}", stranger, HttpStatusCode.NotFound);
        Assert.Equal(0, (await GetAsync($"/messages/{id}/recipients", stranger)).GetProperty("total").GetInt32());
        var teacher = await _api.StaffAsync(s.Admin, "teacher", kind: "teacher");
        await GetAsync("/messages", teacher, HttpStatusCode.Forbidden);
        await ReadAsync(Flows.PostAsync(_api.Sis, "/messages", Request(Content("نص"), "none"), teacher), HttpStatusCode.Forbidden);
        await GetAsync("/messages", session, HttpStatusCode.Forbidden);
    }

    [Fact]
    public async Task Texts_beyond_the_plan_are_charged_only_after_the_sender_accepts_the_cost()
    {
        var s = await SetupAsync();
        var phones = new[] { Flows.UniquePhone(), Flows.UniquePhone(), Flows.UniquePhone() };
        for (var i = 0; i < phones.Length; i++)
        {
            await StudentAsync(s, true, $"طالبة {i}", Guardian($"ولي {i}", phones[i], true));
        }

        var used = (await GetAsync("/messages/allowance", s.Admin)).GetProperty("used").GetInt32();
        await host.CoreDb.ExecuteAsync($"UPDATE commerce.entitlement SET limit_value = {used + 1} WHERE tenant_id = '{s.School.TenantId}' AND feature_code = 'sis.sms_messages'");
        var content = Content("نص قصير");
        var all = Option(await ReadAsync(Flows.PostAsync(_api.Sis, "/messages/preview", content, s.Admin)), "all");
        Assert.Equal((3, 2, 0.24m), (all.GetProperty("parts").GetInt32(), all.GetProperty("overage").GetInt32(), all.GetProperty("cost").GetDecimal())); // 2 × 0.12
        Assert.Equal("cost_changed", await RefusedAsync(Flows.PostAsync(_api.Sis, "/messages", Request(content, "all"), s.Admin)));
        Assert.Equal((0, 0, 3, 0), Reach(await SentAsync(s, Request(content, "all", 0.24m))));

        // الطويل للتطبيق وحده، ولا رسالة بلا مستلمين
        Assert.Equal("sms_too_long", await RefusedAsync(Flows.PostAsync(_api.Sis, "/messages", Request(Content(new string('ن', 400)), "all", 100), s.Admin)));
        Assert.Equal((0, 0, 0, 3), Reach(await SentAsync(s, Request(Content(new string('ن', 400)), "none")))); // لم يدخل أحد التطبيق بعد
        Assert.Equal("no_recipients", await RefusedAsync(Flows.PostAsync(_api.Sis, "/messages", Request(Content("نص", "grades", false, null, s.Grade5), "none"), s.Admin)));
        await ReadAsync(Flows.PostAsync(_api.Sis, "/messages", Request(Content("نص", "grades"), "none"), s.Admin), HttpStatusCode.BadRequest);

        // رموز التحقق على حسابنا: دخول ولي أمر لا ينقص الباقة
        var now = (await GetAsync("/messages/allowance", s.Admin)).GetProperty("used").GetInt32();
        await _api.GuardianSignInAsync(phones[0]);
        Assert.Equal(now, (await GetAsync("/messages/allowance", s.Admin)).GetProperty("used").GetInt32());
    }

    [Fact]
    public async Task What_the_guardian_turns_off_stays_quietly_in_the_inbox_and_absence_and_fees_cannot_be_turned_off()
    {
        var s = await SetupAsync();
        var phone = Flows.UniquePhone();
        await StudentAsync(s, true, "ريم القحطاني", Guardian("عبدالله القحطاني", phone, true));
        var (_, _, father) = await _api.GuardianAsync(s.School, phone);
        Task<HttpResponseMessage> Change(object body) => Flows.PutAsync(_api.Core, "/me/notification-preferences", body, father);

        var all = await Flows.ReadAsync(await Flows.GetAsync(_api.Core, "/me/notification-preferences", father), HttpStatusCode.OK);
        Assert.All(all.GetProperty("categories").EnumerateArray(), c => Assert.True(c.GetProperty("app").GetBoolean() && c.GetProperty("sms").GetBoolean()));
        Assert.Equal(["attendance", "fees"], all.GetProperty("categories").EnumerateArray().Where(c => c.GetProperty("app_always").GetBoolean()).Select(c => c.GetProperty("category").GetString()));
        Assert.Equal("always_on", await RefusedAsync(Change(new { category = "attendance", app = false })));
        Assert.Equal("always_on", await RefusedAsync(Change(new { category = "fees", app = false, sms = false })));
        await ReadAsync(Change(new { category = "fees", sms = false }));
        await ReadAsync(Change(new { category = "other", sms = false }), HttpStatusCode.BadRequest);

        await ReadAsync(Change(new { category = "messages", app = false, sms = false }));
        var preview = await ReadAsync(Flows.PostAsync(_api.Sis, "/messages/preview", Content("نص"), s.Admin));
        Assert.Equal((1, 1, 0), (preview.GetProperty("muted").GetInt32(), preview.GetProperty("sms_muted").GetInt32(), Option(preview, "all").GetProperty("parts").GetInt32()));
        var unread = (await Flows.ReadAsync(await Flows.GetAsync(_api.Core, "/me/notifications/unread", father), HttpStatusCode.OK)).GetProperty("unread").GetInt32();
        var report = await SentAsync(s, Request(Content("نص"), "all"));
        Assert.Equal((0, 1, 0, 0), Reach(report));
        Assert.Equal("muted", (await GetAsync($"/messages/{report.GetProperty("id").GetGuid()}/recipients", s.Admin)).GetProperty("items")[0].GetProperty("note").GetString());
        var inbox = await Flows.ReadAsync(await Flows.GetAsync(_api.Core, "/me/notifications", father), HttpStatusCode.OK);
        Assert.Equal(unread, inbox.GetProperty("unread").GetInt32());
        Assert.Contains(inbox.GetProperty("items").EnumerateArray(), i => i.GetProperty("category").GetString() == "messages");

        await ReadAsync(Change(new { category = "messages", app = true, sms = true }));
        Assert.Equal((0, 0, 1, 0), Reach(await SentAsync(s, Request(Content("نص"), "all"))));
    }

    [Fact]
    public async Task An_interrupted_message_is_sent_again_and_reaches_no_one_twice()
    {
        var s = await SetupAsync();
        var phones = Enumerable.Range(0, 12).Select(_ => Flows.UniquePhone()).ToList();
        foreach (var phone in phones)
        {
            await StudentAsync(s, true, "طالبة", Guardian("ولي", phone, true));
        }

        var report = await SentAsync(s, Request(Content("نص"), "all"));
        var id = report.GetProperty("id").GetGuid();
        // الخدمة توقفت بعد أن قبلت النواة وقبل أن يُحفظ ذلك هنا
        await host.SisDb.ExecuteAsync($"UPDATE comms.recipient SET status = 'waiting', next_attempt_at = now(), in_app_id = NULL, sms_status = NULL, sms_parts = 0, sent_at = NULL WHERE broadcast_id = '{id}'");
        var job = host.Sis.Services.GetRequiredService<BroadcastJob>();
        await Task.WhenAll(job.SendWaitingAsync(DateTimeOffset.UtcNow.AddMinutes(1), s.School.TenantId, CancellationToken.None), job.SendWaitingAsync(DateTimeOffset.UtcNow.AddMinutes(1), s.School.TenantId, CancellationToken.None));
        Assert.Equal((0, 0, 12, 0), Reach(await GetAsync($"/messages/{id}", s.Admin)));
        var logged = (await host.CoreDb.QueryAsync($"SELECT channel::text, count(*)::int FROM notify.message WHERE tenant_id = '{s.School.TenantId}' AND template_code = 'messages.school' GROUP BY 1 ORDER BY 1",
            r => (r.GetString(0), r.GetInt32(1)))).Order();
        Assert.Equal([("in_app", 12), ("sms", 12)], logged);
    }

    [Fact]
    public async Task An_announcement_is_shown_to_whom_it_is_for_between_its_dates()
    {
        var s = await SetupAsync();
        var (girl, boy) = (Flows.UniquePhone(), Flows.UniquePhone());
        await StudentAsync(s, true, "ريم القحطاني", Guardian("عبدالله القحطاني", girl, true));
        await StudentAsync(s, false, "فهد الشهري", Guardian("ناصر الشهري", boy, true));
        var (_, _, girlFather) = await _api.GuardianAsync(s.School, girl);
        var (_, _, boyFather) = await _api.GuardianAsync(s.School, boy);
        object Input(string title, string audience, DateOnly from, DateOnly to, bool guardians = true, bool students = true, params Guid[] ids) =>
            new { title, text = "نص الإعلان", audience, audience_ids = ids, for_guardians = guardians, for_students = students, starts_on = Day(from), ends_on = Day(to) };
        async Task<Guid> Post(object input) => (await ReadAsync(Flows.PostAsync(_api.Sis, "/announcements", input, s.Admin), HttpStatusCode.Created)).GetProperty("id").GetGuid();
        async Task<string[]> Seen(Session who) => [.. (await GetAsync("/my/announcements", who)).EnumerateArray().Select(a => a.GetProperty("title").GetProperty("ar").GetString()!).Order(StringComparer.Ordinal)];

        await Post(Input("للكل", "all", Today, Today));
        var section = await Post(Input("لشعبة البنات", "sections", Today.AddDays(-3), Today.AddDays(3), true, true, s.Girls));
        await Post(Input("للصف الخامس", "grades", Today, Today.AddDays(3), true, true, s.Grade5));
        await Post(Input("انتهى أمس", "all", Today.AddDays(-5), Today.AddDays(-1)));
        await Post(Input("يبدأ غدًا", "all", Today.AddDays(1), Today.AddDays(2)));
        await Post(Input("للطلاب", "all", Today, Today, guardians: false));
        Assert.Equal("لشعبة البنات|للكل", string.Join('|', await Seen(girlFather)));
        Assert.Equal("للصف الخامس|للكل", string.Join('|', await Seen(boyFather)));
        Assert.Equal(["ended", "shown", "upcoming"], (await GetAsync("/announcements", s.Admin)).EnumerateArray().Select(a => a.GetProperty("state").GetString()).Distinct().Order());

        await ReadAsync(Flows.PutAsync(_api.Sis, $"/announcements/{section}", Input("لشعبة البنات", "sections", Today.AddDays(-3), Today.AddDays(-1), true, true, s.Girls), s.Admin));
        Assert.Equal(["للكل"], await Seen(girlFather)); // انتهى بتاريخه الجديد
        Assert.Equal(HttpStatusCode.NoContent, (await Flows.DeleteAsync(_api.Sis, $"/announcements/{section}", s.Admin)).StatusCode);

        await ReadAsync(Flows.PostAsync(_api.Sis, "/announcements", Input("لا أحد", "all", Today, Today, false, false), s.Admin), HttpStatusCode.BadRequest);
        await ReadAsync(Flows.PostAsync(_api.Sis, "/announcements", Input("مقلوب", "all", Today, Today.AddDays(-1)), s.Admin), HttpStatusCode.BadRequest);
        await ReadAsync(Flows.PostAsync(_api.Sis, "/announcements", Input("نص", "all", Today, Today), girlFather), HttpStatusCode.Forbidden);
        var (_, stranger) = await _api.SchoolAdminAsync(await _api.CreateSchoolAsync());
        Assert.Empty((await GetAsync("/announcements", stranger)).EnumerateArray());
    }
}
