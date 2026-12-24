using System.Net;
using System.Text.Json;

namespace EduErp.Api.Tests;

/// <summary>بوابة الطالب: لا تفتح إلا بصف تختاره المدرسة وموافقة ولي الأمر، ولا يرى الطالب فيها إلا نفسه، ولا يرى الرسوم.</summary>
public sealed class StudentPortalTests(ApiHost host) : ResultsTestBase(host)
{
    private const string Grant = "urn:edu-erp:grant-type:student";
    private const string Password = "وردة-على-النافذة7";

    private Task<HttpResponseMessage> FirstAsync(string username, string code, string password = Password) =>
        Api.TokenAsync(("grant_type", Grant), ("client_id", "student-portal"), ("username", username), ("code", code), ("new_password", password));

    private Task<HttpResponseMessage> SignInAsync(string username, string password = Password) =>
        Api.TokenAsync(("grant_type", Grant), ("client_id", "student-portal"), ("username", username), ("password", password));

    private static async Task<Session> SessionAsync(Task<HttpResponseMessage> response)
    {
        var json = await ReadAsync(response);
        return new Session(json.GetProperty("access_token").GetString()!, json.GetProperty("refresh_token").GetString());
    }

    private static async Task<string> WhyAsync(Task<HttpResponseMessage> response) => (await ReadAsync(response, HttpStatusCode.BadRequest)).GetProperty("error_description").GetString()!;

    private async Task<(string Username, string Code)> CodeAsync(Child child, Session guardian)
    {
        var issued = await PostAsync($"/my/children/{child.Id}/portal", new { consent = true }, guardian);
        return (issued.GetProperty("username").GetString()!, issued.GetProperty("code").GetString()!);
    }

    private Task<JsonElement> OpenAsync(Setup s, Guid? from) => PutAsync("/student-portal/settings", new { from_grade_id = from }, s.Principal);

    [Fact]
    public async Task A_student_enters_with_the_guardians_consent_and_sees_only_what_is_theirs()
    {
        var s = await SetupAsync();
        var (reem, sara) = (await StudentAsync(s, "ريم عبدالله سعد القحطاني"), await StudentAsync(s, "سارة محمد العتيبي"));
        foreach (var part in new[] { "mid", "end" })
        {
            await ApprovedAsync(s, s.Term1, "MAT", part, (reem, part == "mid" ? "19+16" : "19+16+30"), (sara, part == "mid" ? "15+15" : "15+15+25"));
            await ApprovedAsync(s, s.Term1, "SOC", part, (reem, part == "mid" ? "20+28" : "20+27"), (sara, "18+25"));
        }

        await PublishAsync(s, s.Term1, "end");
        var father = await Api.GuardianSignInAsync(reem.Phone);
        var saraFather = await Api.GuardianSignInAsync(sara.Phone);

        // مغلقة حتى تفتحها المدرسة، ولا حساب بلا موافقة، ولا لغير ابنه
        Assert.False((await GetAsync($"/my/children/{reem.Id}/portal", father)).GetProperty("open").GetBoolean());
        Assert.Equal("portal_closed", Code(await PostAsync($"/my/children/{reem.Id}/portal", new { consent = true }, father, HttpStatusCode.Conflict)));
        var settings = await OpenAsync(s, s.Grade);
        Assert.Equal((2, 0), (settings.GetProperty("eligible").GetInt32(), settings.GetProperty("active").GetInt32()));
        await PostAsync($"/my/children/{reem.Id}/portal", new { consent = false }, father, HttpStatusCode.BadRequest);
        await PostAsync($"/my/children/{reem.Id}/portal", new { consent = true }, saraFather, HttpStatusCode.NotFound);
        await GetAsync($"/my/children/{reem.Id}/portal", saraFather, HttpStatusCode.NotFound);

        var (username, code) = await CodeAsync(reem, father);
        Assert.Equal($"{s.School.ShortCode}.{reem.Number}".ToLowerInvariant(), username);
        Assert.Equal("weak_password", await WhyAsync(FirstAsync(username, code, "1234567")));
        foreach (var weak in new[] { "aaaaaaaaaa", "20140719", "Password2026", $"ريم{reem.Number}" })
        {
            Assert.Equal("weak_password", await WhyAsync(FirstAsync(username, code, weak)));
        }

        var student = await SessionAsync(FirstAsync(username.ToUpperInvariant(), code.ToLowerInvariant().Replace("-", " ", StringComparison.Ordinal)));
        Assert.Equal("invalid_credentials", await WhyAsync(FirstAsync(username, code))); // مرة واحدة
        student = await SessionAsync(SignInAsync(username));
        Assert.Equal(["sis.self.read"], student.ClaimList("perm"));

        var me = await GetAsync("/student/me", student);
        Assert.Equal(("ريم عبدالله سعد القحطاني", "A"), (me.GetProperty("name").GetProperty("ar").GetString(), me.GetProperty("section").GetString()));
        var mine = await GetAsync("/student/results", student);
        var seen = await GetAsync($"/my/children/{reem.Id}/results", father);
        Assert.Equal(1, mine.GetProperty("results").GetArrayLength());
        Assert.Equal(seen.GetRawText(), mine.GetRawText()); // ما يراه ولي الأمر عنه بعينه
        await GetAsync("/student/attendance", student);
        await GetAsync("/student/announcements", student);

        // لا شيء غير ذلك: لا رسوم ولا غيره ولا إشعارات أبيه
        foreach (var url in new[] { "/students", $"/students/{sara.Id}", $"/students/{reem.Id}/results", $"/students/{reem.Id}/attendance", "/my/children", $"/my/children/{sara.Id}/results", $"/my/children/{reem.Id}/fees", "/my/fees", "/fees/invoices", "/my/announcements", "/messages", "/student-portal/settings" })
        {
            using var response = await Flows.GetAsync(Api.Sis, url, student);
            Assert.True(response.StatusCode is HttpStatusCode.Forbidden or HttpStatusCode.NotFound, $"{url}: {response.StatusCode}");
        }

        foreach (var url in new[] { "/student/me", "/student/results", "/student/attendance", "/student/announcements" })
        {
            await GetAsync(url, father, HttpStatusCode.Forbidden);
            await GetAsync(url, s.Principal, HttpStatusCode.Forbidden);
        }

        // والمنحة لبوابته وحدها
        Assert.False((await Api.TokenAsync(("grant_type", Grant), ("client_id", "guardian-app"), ("username", username), ("password", Password))).IsSuccessStatusCode);
        Assert.False((await Api.TokenAsync(("grant_type", Grant), ("client_id", "staff-portal"), ("username", username), ("password", Password))).IsSuccessStatusCode);

        // المدرسة رفعت صف البداية: يُغلق لمن دونه في اللحظة نفسها
        var grades = (await GetAsync("/academic/structure", s.Principal)).GetProperty("stages").EnumerateArray().SelectMany(x => x.GetProperty("grades").EnumerateArray()).ToDictionary(g => g.GetProperty("code").GetString()!, g => g.GetProperty("id").GetGuid());
        await OpenAsync(s, grades["G7"]);
        await GetAsync("/student/me", student, HttpStatusCode.Forbidden);
        await GetAsync("/student/results", student, HttpStatusCode.Forbidden);
        await OpenAsync(s, grades["G3"]);
        await GetAsync("/student/me", student);
        await OpenAsync(s, null);
        await GetAsync("/student/attendance", student, HttpStatusCode.Forbidden);
    }

    [Fact]
    public async Task The_guardian_or_the_school_stops_the_account_and_a_new_code_ends_the_old_password()
    {
        var s = await SetupAsync();
        var reem = await StudentAsync(s, "ريم عبدالله القحطاني");
        await OpenAsync(s, s.Grade);
        var father = await Api.GuardianSignInAsync(reem.Phone);
        await PostAsync($"/my/children/{reem.Id}/portal/stop", new { }, father, HttpStatusCode.NotFound);
        var (username, code) = await CodeAsync(reem, father);
        var student = await SessionAsync(FirstAsync(username, code));

        // نسي كلمة مروره: رمز جديد يلغي القديمة وجلستها
        var (again, second) = await CodeAsync(reem, father);
        Assert.Equal(username, again);
        Assert.Equal("invalid_credentials", await WhyAsync(SignInAsync(username)));
        Assert.False((await Api.TokenAsync(("grant_type", "refresh_token"), ("client_id", "student-portal"), ("refresh_token", student.RefreshToken!))).IsSuccessStatusCode);
        student = await SessionAsync(FirstAsync(username, second));

        // ولي الأمر يوقف: لا قراءة بالرمز القائم، ولا دخول
        Assert.Equal("stopped", (await PostAsync($"/my/children/{reem.Id}/portal/stop", new { }, father)).GetProperty("status").GetString());
        await GetAsync("/student/me", student, HttpStatusCode.Forbidden);
        Assert.Equal("invalid_credentials", await WhyAsync(SignInAsync(username)));
        student = await SessionAsync(FirstAsync(username, (await CodeAsync(reem, father)).Code));
        await GetAsync("/student/me", student);

        // المدرسة توقف: لا يعيده ولي الأمر حتى تسمح
        Assert.True((await PostAsync($"/students/{reem.Id}/portal/stop", new { }, s.Principal)).GetProperty("stopped_by_school").GetBoolean());
        await GetAsync("/student/me", student, HttpStatusCode.Forbidden);
        Assert.Equal("stopped_by_school", Code(await PostAsync($"/my/children/{reem.Id}/portal", new { consent = true }, father, HttpStatusCode.Conflict)));
        await PostAsync($"/my/children/{reem.Id}/portal/stop", new { }, father);
        Assert.Equal("stopped_by_school", Code(await PostAsync($"/my/children/{reem.Id}/portal", new { consent = true }, father, HttpStatusCode.Conflict)));
        await PostAsync($"/students/{reem.Id}/portal/allow", new { }, s.Principal);
        var (_, third) = await CodeAsync(reem, father);

        // رمز انقضت أيامه لا يعمل
        await Host.CoreDb.ExecuteAsync($"UPDATE identity.student_code SET expires_at = now() - interval '1 minute' WHERE person_id = (SELECT person_id FROM identity.person_identifier WHERE value_normalized = '{username}')");
        Assert.Equal("invalid_credentials", await WhyAsync(FirstAsync(username, third)));
    }

    [Fact]
    public async Task Guessing_is_blocked_and_the_portal_is_not_in_the_essentials_plan()
    {
        var s = await SetupAsync();
        var reem = await StudentAsync(s, "ريم عبدالله القحطاني");
        await OpenAsync(s, s.Grade);
        var father = await Api.GuardianSignInAsync(reem.Phone);
        var (username, code) = await CodeAsync(reem, father);
        for (var i = 0; i < 5; i++)
        {
            Assert.Equal("invalid_credentials", await WhyAsync(FirstAsync(username, "ABCD-2345")));
        }

        Assert.Equal("too_many_attempts", await WhyAsync(FirstAsync(username, code)));
        Assert.Equal("invalid_credentials", await WhyAsync(SignInAsync("nobody.2026-0001")));
        Assert.Equal("invalid_credentials", await WhyAsync(Api.TokenAsync(("grant_type", Grant), ("client_id", "student-portal"))));

        // من له ملف آخر لا تغيّر مدرسةٌ كلمة مروره: هي للشخص كله
        var other = await Api.CreateSchoolAsync("sis-complete");
        await Host.CoreDb.ExecuteAsync($"INSERT INTO identity.profile (person_id, tenant_id, kind, status) SELECT person_id, '{other.TenantId}', 'teacher', 'active' FROM identity.person_identifier WHERE value_normalized = '{username}'");
        Assert.Equal("portal_unavailable", Code(await PostAsync($"/my/children/{reem.Id}/portal", new { consent = true }, father, HttpStatusCode.Conflict)));
        await Host.CoreDb.ExecuteAsync($"DELETE FROM identity.profile WHERE tenant_id = '{other.TenantId}' AND kind = 'teacher'");

        // رمز جديد من ولي الأمر يرفع الحظر
        var student = await SessionAsync(FirstAsync(username, (await CodeAsync(reem, father)).Code));
        await GetAsync("/student/me", student);

        // المدرسة انتقلت إلى الأساسية: لا دخول ولا موافقة
        await Host.CoreDb.ExecuteAsync($"UPDATE commerce.entitlement SET enabled = false WHERE tenant_id = '{s.School.TenantId}' AND feature_code = 'sis.student_portal'");
        Assert.Equal("not_available", await WhyAsync(SignInAsync(username)));

        var basic = await Api.CreateSchoolAsync("sis-essentials");
        var (_, principal) = await Api.SchoolAdminAsync(basic);
        await GetAsync("/student-portal/settings", principal, HttpStatusCode.Forbidden);
        var (_, _, guardian) = await Api.GuardianAsync(basic);
        await GetAsync($"/my/children/{reem.Id}/portal", guardian, HttpStatusCode.Forbidden);
        await PostAsync($"/my/children/{reem.Id}/portal", new { consent = true }, guardian, HttpStatusCode.Forbidden);
    }
}
