using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;

namespace EduErp.Api.Tests;

/// <summary>الأجهزة والإشعارات الفورية، وصندوق الإشعارات: لمن يصل، وماذا يحمل، وما يُقرأ منه.</summary>
public sealed class InboxTests(ApiHost host)
{
    private readonly Flows _api = new(host);
    private static readonly string[] Channels = ["in_app", "push", "sms"];

    private static string NewToken() => $"device-{Guid.NewGuid():N}";

    private async Task RegisterAsync(Session who, string token) =>
        await Flows.ReadAsync(await Flows.PutAsync(_api.Core, "/me/devices", new { token, platform = "android", app_version = "0.6.0" }, who), HttpStatusCode.NoContent);

    private async Task SendAsync(School school, Guid profile, string template, object variables, string category = "fees")
    {
        var service = await _api.ServiceAsync("core.notifications.send");
        using var request = new HttpRequestMessage(HttpMethod.Post, "/notifications")
        {
            Content = JsonContent.Create(new
            {
                tenant_id = school.TenantId,
                template_code = template,
                category,
                recipients = new[] { new { profile_id = profile } },
                channels = Channels,
                variables,
                link = "http://portal.test/pay/secret-token",
            }),
        };
        request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", service.AccessToken);
        request.Headers.Add("Idempotency-Key", Guid.NewGuid().ToString());
        await Flows.ReadAsync(await _api.Core.SendAsync(request), HttpStatusCode.Accepted);
    }

    private static object Invoice(string number, Guid? id = null) => new
    {
        school = "مدرسة المثال",
        school_en = "Example School",
        number,
        amount = "8,040.00",
        due_on = "2027-09-15",
        invoice_id = (id ?? Guid.NewGuid()).ToString(),
    };

    private async Task<JsonElement> InboxAsync(Session who, string query = "") => await Flows.ReadAsync(await Flows.GetAsync(_api.Core, $"/me/notifications{query}", who), HttpStatusCode.OK);

    [Fact]
    public async Task A_push_reaches_every_device_and_carries_no_personal_data()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, profile, guardian) = await _api.GuardianAsync(school);
        var (phone, tablet) = (NewToken(), NewToken());
        await SendAsync(school, profile, "fees.invoice_issued", Invoice("FEE-0")); // قبل تسجيل أي جهاز: لا رسالة فورية ولا سجل لها
        Assert.Equal(0L, await PushLogAsync(school, "sent"));

        await RegisterAsync(guardian, phone);
        await RegisterAsync(guardian, tablet);
        host.Push.Flaky[phone] = true; // تعثر عابر يُعاد
        await SendAsync(school, profile, "fees.invoice_issued", Invoice("FEE-1"));
        foreach (var device in new[] { phone, tablet })
        {
            var message = Assert.Single(host.Push.To(device));
            Assert.Equal("مدرسة المثال", message.GetProperty("notification").GetProperty("title").GetString());
            Assert.Equal("fees.invoice_issued", message.GetProperty("data").GetProperty("template").GetString());
            Assert.Equal(profile, message.GetProperty("data").GetProperty("profile_id").GetGuid()); // ولي أمر في مدرستين: التطبيق يفتح مدرستها
            Assert.Equal("HIGH", message.GetProperty("android").GetProperty("priority").GetString());
            var raw = message.GetRawText();
            Assert.All(["8,040", "FEE-1", "secret-token", "2027-09-15"], secret => Assert.DoesNotContain(secret, raw, StringComparison.Ordinal));
        }

        Assert.Equal(1L, await PushLogAsync(school, "sent")); // رسالة واحدة للشخص مهما كثرت أجهزته
    }

    private async Task<object?> PushLogAsync(School school, string status) =>
        await host.CoreDb.ScalarAsync($"SELECT count(*) FROM notify.message WHERE tenant_id = '{school.TenantId}' AND channel = 'push' AND status = '{status}'");

    [Fact]
    public async Task A_device_stops_receiving_after_sign_out_removal_or_a_new_owner()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, profile, guardian) = await _api.GuardianAsync(school);
        var (_, otherProfile, other) = await _api.GuardianAsync(school);
        var (shared, removed, left) = (NewToken(), NewToken(), NewToken());
        await RegisterAsync(guardian, shared);
        await RegisterAsync(guardian, removed);
        await RegisterAsync(guardian, left);

        await RegisterAsync(other, shared); // دخل به ولي أمر آخر
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/me/devices/forget", new { token = left }, other), HttpStatusCode.NoContent); // ليس جهازه: لا أثر
        host.Push.Removed[removed] = true;
        await SendAsync(school, profile, "fees.receipt", Invoice("R-1"));
        Assert.Empty(host.Push.To(shared));
        Assert.Single(host.Push.To(left));
        Assert.Equal(0L, await host.CoreDb.ScalarAsync($"SELECT count(*) FROM notify.device WHERE token = '{removed}'"));

        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/me/devices/forget", new { token = left }, guardian), HttpStatusCode.NoContent);
        await SendAsync(school, profile, "fees.receipt", Invoice("R-2"));
        await SendAsync(school, otherProfile, "fees.receipt", Invoice("R-3"));
        Assert.Single(host.Push.To(left));
        Assert.Single(host.Push.To(shared));

        host.Push.Removed[shared] = true; // آخر أجهزته: الرسالة الفورية فشلت، وبقية القنوات وصلت
        await SendAsync(school, otherProfile, "fees.receipt", Invoice("R-4"));
        Assert.Equal(1L, await PushLogAsync(school, "failed"));
        Assert.Equal(2, (await InboxAsync(other)).GetProperty("unread").GetInt32());

        Assert.Equal(HttpStatusCode.BadRequest, (await Flows.PutAsync(_api.Core, "/me/devices", new { token = "", platform = "watch" }, guardian)).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await Flows.PutAsync(_api.Core, "/me/devices", new { token = NewToken(), platform = "android" })).StatusCode);
    }

    [Fact]
    public async Task The_inbox_pages_counts_and_marks_what_belongs_to_its_owner()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, profile, guardian) = await _api.GuardianAsync(school);
        var (_, _, stranger) = await _api.GuardianAsync(school);
        var invoice = Guid.NewGuid();
        await SendAsync(school, profile, "fees.invoice_issued", Invoice("FEE-1", invoice));
        await SendAsync(school, profile, "attendance.absent",
            new { school = "مدرسة المثال", school_en = "Example School", student = "ريم", student_en = "Reem", date = "2027-09-12", student_id = Guid.NewGuid() }, "attendance");
        await SendAsync(school, profile, "fees.receipt", Invoice("R-1"));

        var page = await InboxAsync(guardian, "?limit=2");
        Assert.Equal(3, page.GetProperty("unread").GetInt32());
        Assert.Equal(["fees.receipt", "attendance.absent"], page.GetProperty("items").EnumerateArray().Select(i => i.GetProperty("template").GetString()!));
        var absence = page.GetProperty("items")[1];
        Assert.Equal("attendance", absence.GetProperty("category").GetString());
        Assert.Equal(("غياب", "Absence"), (absence.GetProperty("title").GetProperty("ar").GetString(), absence.GetProperty("title").GetProperty("en").GetString()));
        Assert.Equal("سُجّل غياب ريم يوم 12/09/2027.", absence.GetProperty("body").GetProperty("ar").GetString()); // بلا اسم المدرسة
        Assert.Equal("Reem was marked absent on 12 Sep 2027.", absence.GetProperty("body").GetProperty("en").GetString());

        var rest = await InboxAsync(guardian, $"?limit=2&before={page.GetProperty("next").GetGuid()}");
        var first = Assert.Single(rest.GetProperty("items").EnumerateArray());
        Assert.Equal(JsonValueKind.Null, rest.GetProperty("next").ValueKind);
        Assert.Equal(invoice.ToString(), first.GetProperty("refs").GetProperty("invoice_id").GetString());
        Assert.DoesNotContain("secret-token", rest.GetRawText(), StringComparison.Ordinal);

        // غيره لا يراها ولا يغيّرها
        var ids = new[] { first.GetProperty("id").GetGuid() };
        Assert.Equal(0, (await InboxAsync(stranger)).GetProperty("items").GetArrayLength());
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/me/notifications/read", new { ids }, stranger), HttpStatusCode.NoContent);
        Assert.Equal(3, await UnreadAsync(guardian));

        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/me/notifications/read", new { ids }, guardian), HttpStatusCode.NoContent);
        Assert.Equal(2, await UnreadAsync(guardian));
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/me/notifications/read", new { }, guardian), HttpStatusCode.NoContent);
        Assert.Equal(0, await UnreadAsync(guardian));
        Assert.All((await InboxAsync(guardian)).GetProperty("items").EnumerateArray(), i => Assert.True(i.GetProperty("read").GetBoolean()));
    }

    private async Task<int> UnreadAsync(Session who) =>
        (await Flows.ReadAsync(await Flows.GetAsync(_api.Core, "/me/notifications/unread", who), HttpStatusCode.OK)).GetProperty("unread").GetInt32();
}
