using System.Net;
using System.Net.Http.Json;
using System.Text.Json;

namespace EduErp.Api.Tests;

/// <summary>الإرسال الفعلي: البريد يصل إلى خادم البريد، والرسالة القصيرة إلى المحوّل الوهمي، والسجل بلا أسرار.</summary>
public sealed class NotificationTests(ApiHost host)
{
    private readonly Flows _api = new(host);

    private async Task<JsonElement> MailToAsync(string to)
    {
        var deadline = DateTime.UtcNow.AddSeconds(10);
        while (true)
        {
            var found = await host.Mailpit.GetFromJsonAsync<JsonElement>($"search?query={Uri.EscapeDataString($"to:\"{to}\"")}");
            if (found.GetProperty("messages") is { } list && list.GetArrayLength() > 0)
            {
                var id = list[0].GetProperty("ID").GetString();
                return await host.Mailpit.GetFromJsonAsync<JsonElement>($"message/{id}");
            }

            if (DateTime.UtcNow > deadline)
            {
                throw new TimeoutException($"No mail reached {to}.");
            }

            await Task.Delay(100);
        }
    }

    [Fact]
    public async Task An_invitation_email_reaches_the_mail_server_and_the_log_holds_no_secret()
    {
        var school = await _api.CreateSchoolAsync(plan: null);
        var email = $"teacher-{Guid.NewGuid():N}@example.test";
        var (_, admin) = await _api.SchoolAdminAsync(school);
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/staff/invitations",
            new { email, display_name = new { ar = "معلم" }, role = "teacher", kind = "teacher" }, admin), HttpStatusCode.Created);

        var mail = await MailToAsync(email);
        Assert.Equal("دعوة للانضمام", mail.GetProperty("Subject").GetString());
        var token = _api.LastToken(email);
        Assert.Contains(token, mail.GetProperty("Text").GetString(), StringComparison.Ordinal);

        var log = (await host.CoreDb.QueryAsync($"""
            SELECT status::text, recipient_hint, payload::text, tenant_id::text, recipient_person_id IS NOT NULL FROM notify.message
            WHERE template_code = 'auth.invitation' AND tenant_id = '{school.TenantId}' AND recipient_hint = '{email[0]}***@example.test'
            """, r => (Status: r.GetString(0), Hint: r.GetString(1), Payload: r.GetString(2), Tenant: r.GetString(3), Person: r.GetBoolean(4)))).Single();
        Assert.Equal("sent", log.Status);
        Assert.True(log.Person);
        Assert.DoesNotContain(token.Split('.')[1], log.Payload, StringComparison.Ordinal);
        Assert.Contains("[redacted]", log.Payload, StringComparison.Ordinal);
    }

    [Fact]
    public async Task An_english_template_is_used_for_an_english_recipient()
    {
        var school = await _api.CreateSchoolAsync(plan: null);
        var email = $"staff-{Guid.NewGuid():N}@example.test";
        var (_, admin) = await _api.SchoolAdminAsync(school);
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/staff/invitations",
            new { email, display_name = new { en = "Staff" }, role = "registrar", locale = "en" }, admin), HttpStatusCode.Created);

        Assert.Equal("You are invited", (await MailToAsync(email)).GetProperty("Subject").GetString());
    }

    [Fact]
    public async Task A_login_code_is_logged_without_tenant_and_without_the_code()
    {
        var school = await _api.CreateSchoolAsync(plan: null);
        var (phone, _, _) = await _api.GuardianAsync(school);
        var code = _api.LastOtp(phone);

        var rows = await host.CoreDb.QueryAsync($"""
            SELECT status::text, provider_ref, payload::text FROM notify.message
            WHERE template_code = 'auth.otp' AND tenant_id IS NULL AND recipient_person_id IS NULL AND recipient_hint = '***{phone[^4..]}' ORDER BY created_at DESC LIMIT 1
            """, r => (Status: r.GetString(0), Ref: r.GetString(1), Payload: r.GetString(2)));
        var row = Assert.Single(rows); // التطبيق لا يرى رسائل النظام؛ المالك (قاعدة الاختبار) يراها
        Assert.Equal("sent", row.Status);
        Assert.StartsWith("fake-sms-", row.Ref, StringComparison.Ordinal);
        Assert.DoesNotContain(code, row.Payload, StringComparison.Ordinal);
    }
}
