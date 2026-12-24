using System.Net;
using EduErp.Core.Identity.Crypto;

namespace EduErp.Api.Tests;

/// <summary>حدود المحاولات، وعدم كشف وجود الحساب، وعدم إعادة استخدام الرموز.</summary>
public sealed class LoginSecurityTests(ApiHost host)
{
    private readonly Flows _api = new(host);

    [Fact]
    public async Task Unknown_account_and_wrong_password_get_the_same_answer()
    {
        var school = await _api.CreateSchoolAsync();
        var (email, _) = await _api.SchoolAdminAsync(school);

        var wrong = await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/password",
            new { login = email, password = "not-the-password" }), HttpStatusCode.BadRequest);
        var unknown = await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/password",
            new { login = Flows.UniqueEmail("nobody"), password = "not-the-password" }), HttpStatusCode.BadRequest);

        Assert.Equal(wrong.GetProperty("code").GetString(), unknown.GetProperty("code").GetString());
    }

    [Fact]
    public async Task Five_wrong_passwords_lock_the_account_for_a_while()
    {
        var school = await _api.CreateSchoolAsync();
        var (email, _) = await _api.SchoolAdminAsync(school);

        for (var i = 0; i < 5; i++)
        {
            await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/password",
                new { login = email, password = $"wrong-password-{i}" }), HttpStatusCode.BadRequest);
        }

        // حتى كلمة المرور الصحيحة تُرفض أثناء الحظر
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/password",
            new { login = email, password = "admin-password-1" }), HttpStatusCode.TooManyRequests);
    }

    [Fact]
    public async Task A_totp_code_is_accepted_once()
    {
        var school = await _api.CreateSchoolAsync();
        var (email, _) = await _api.SchoolAdminAsync(school);

        async Task<string> TicketAsync() => (await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/password",
            new { login = email, password = "admin-password-1" }), HttpStatusCode.OK)).GetProperty("mfa_token").GetString()!;

        var code = Flows.AuthenticatorOf(email).Next();
        await _api.TokenOkAsync(("grant_type", "urn:edu-erp:grant-type:mfa"), ("client_id", "staff-portal"),
            ("mfa_token", await TicketAsync()), ("code", code));
        await Flows.ReadAsync(await _api.TokenAsync(("grant_type", "urn:edu-erp:grant-type:mfa"), ("client_id", "staff-portal"),
            ("mfa_token", await TicketAsync()), ("code", code)), HttpStatusCode.BadRequest);
    }

    [Fact]
    public async Task A_forged_mfa_ticket_is_refused()
    {
        await Flows.ReadAsync(await _api.TokenAsync(("grant_type", "urn:edu-erp:grant-type:mfa"), ("client_id", "staff-portal"),
            ("mfa_token", "CfDJ8-not-a-real-ticket"), ("code", "123456")), HttpStatusCode.BadRequest);
    }

    [Fact]
    public async Task A_staff_member_cannot_use_the_guardian_app_and_a_guardian_has_no_staff_profile()
    {
        var school = await _api.CreateSchoolAsync();
        var (email, _) = await _api.SchoolAdminAsync(school);
        var ticket = (await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/password",
            new { login = email, password = "admin-password-1" }), HttpStatusCode.OK)).GetProperty("mfa_token").GetString()!;

        // تطبيق ولي الأمر لا يقبل منحة كلمة المرور أصلًا (صلاحيات العميل في OpenIddict)
        await Flows.ReadAsync(await _api.TokenAsync(("grant_type", "urn:edu-erp:grant-type:mfa"), ("client_id", "guardian-app"),
            ("mfa_token", ticket), ("code", Flows.AuthenticatorOf(email).Next())), HttpStatusCode.BadRequest);

        // ولي الأمر برمز OTP لا يدخل بوابة الموظفين
        var (phone, _, _) = await _api.GuardianAsync(school);
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/otp", new { phone }), HttpStatusCode.Accepted);
        await Flows.ReadAsync(await _api.TokenAsync(("grant_type", "urn:edu-erp:grant-type:otp"), ("client_id", "staff-portal"),
            ("phone", phone), ("code", _api.LastOtp(phone))), HttpStatusCode.BadRequest);
    }

    [Fact]
    public async Task An_otp_dies_after_five_wrong_attempts_and_cannot_be_reused()
    {
        var school = await _api.CreateSchoolAsync();
        var (phone, _, _) = await _api.GuardianAsync(school);

        Task<HttpResponseMessage> TryAsync(string code) => _api.TokenAsync(("grant_type", "urn:edu-erp:grant-type:otp"),
            ("client_id", "guardian-app"), ("phone", phone), ("code", code));

        // الرمز الذي دخل به لا يُستخدم مرة ثانية
        await Flows.ReadAsync(await TryAsync(_api.LastOtp(phone)), HttpStatusCode.BadRequest);

        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/otp", new { phone }), HttpStatusCode.Accepted);
        var code = _api.LastOtp(phone);
        var wrong = code == "000000" ? "111111" : "000000";
        for (var i = 0; i < 5; i++)
        {
            await Flows.ReadAsync(await TryAsync(wrong), HttpStatusCode.BadRequest);
        }

        await Flows.ReadAsync(await TryAsync(code), HttpStatusCode.BadRequest);
    }

    [Fact]
    public async Task Otp_messages_are_limited_per_phone_and_never_sent_to_unknown_numbers()
    {
        var school = await _api.CreateSchoolAsync();
        var (phone, _, _) = await _api.GuardianAsync(school); // أول رسالة

        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/otp", new { phone }), HttpStatusCode.Accepted);
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/otp", new { phone }), HttpStatusCode.Accepted);
        var third = _api.LastOtp(phone);
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/otp", new { phone }), HttpStatusCode.Accepted);
        Assert.Equal(third, _api.LastOtp(phone)); // الرابعة خلال 10 دقائق لا تُرسل

        var unknown = Flows.UniquePhone();
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/otp", new { phone = unknown }), HttpStatusCode.Accepted);
        Assert.Throws<InvalidOperationException>(() => _api.LastOtp(unknown));
    }

    /// <summary>أولياء أمور كثيرون من عنوان واحد (شبكة المدرسة، أو شركة الجوال): كلهم يصلهم الرمز. وجده اختبار الأحمال.</summary>
    [Fact]
    public async Task Guardians_behind_one_shared_address_all_get_their_code()
    {
        var school = await _api.CreateSchoolAsync();
        var phones = new List<string>();
        for (var i = 0; i < 25; i++)
        {
            phones.Add(Flows.UniquePhone());
            await _api.ResolveGuardianAsync(school.TenantId, phones[i], Guid.NewGuid().ToString());
            await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/otp", new { phone = phones[i] }), HttpStatusCode.Accepted); // عميل واحد: عنوان واحد
        }

        Assert.All(phones, phone => Assert.Equal(6, _api.LastOtp(phone).Length));
    }

    [Fact]
    public async Task Resolve_profile_is_idempotent_and_matches_only_on_verified_identifiers()
    {
        var school = await _api.CreateSchoolAsync();
        var phone = Flows.UniquePhone();
        var key = Guid.NewGuid().ToString();

        var first = await _api.ResolveGuardianAsync(school.TenantId, phone, key);
        var replay = await _api.ResolveGuardianAsync(school.TenantId, phone, key);
        Assert.Equal("created", first.GetProperty("outcome").GetString());
        foreach (var field in new[] { "person_id", "profile_id", "outcome", "invitation_sent" })
        {
            Assert.Equal(first.GetProperty(field).ToString(), replay.GetProperty(field).ToString());
        }

        // مفتاح جديد للرقم نفسه في المدرسة نفسها: الشخص نفسه، لا نسخة ثانية
        var again = await _api.ResolveGuardianAsync(school.TenantId, phone, Guid.NewGuid().ToString());
        Assert.Equal("matched_in_tenant", again.GetProperty("outcome").GetString());
        Assert.Equal(first.GetProperty("person_id").GetGuid(), again.GetProperty("person_id").GetGuid());

        // بعد الدخول برمز OTP يصبح الرقم موثّقًا، فتطابقه مدرسة أخرى
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/otp", new { phone }), HttpStatusCode.Accepted);
        await _api.TokenOkAsync(("grant_type", "urn:edu-erp:grant-type:otp"), ("client_id", "guardian-app"),
            ("phone", phone), ("code", _api.LastOtp(phone)));
        var otherSchool = await _api.CreateSchoolAsync();
        var matched = await _api.ResolveGuardianAsync(otherSchool.TenantId, phone, Guid.NewGuid().ToString());
        Assert.Equal("matched_verified", matched.GetProperty("outcome").GetString());
        Assert.Equal(first.GetProperty("person_id").GetGuid(), matched.GetProperty("person_id").GetGuid());

        // المفتاح نفسه بطلب مختلف يُرفض
        var reused = await Assert.ThrowsAsync<Xunit.Sdk.TrueException>(() =>
            _api.ResolveGuardianAsync(school.TenantId, phone, key, name: "اسم آخر"));
        Assert.Contains("422", reused.Message, StringComparison.Ordinal);
    }

    [Fact]
    public async Task Service_endpoints_refuse_user_tokens()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        using var request = new HttpRequestMessage(HttpMethod.Post, $"/tenants/{school.TenantId}/profiles/resolve")
        {
            Content = System.Net.Http.Json.JsonContent.Create(new { kind = "guardian" }),
        };
        request.Headers.Authorization = new("Bearer", admin.AccessToken);
        request.Headers.Add("Idempotency-Key", Guid.NewGuid().ToString());
        await Flows.ReadAsync(await _api.Core.SendAsync(request), HttpStatusCode.Forbidden);
    }

    [Fact]
    public void Totp_codes_are_six_digits()
    {
        var code = Totp.Code(Totp.NewSecret(), Totp.StepAt(DateTimeOffset.UtcNow));
        Assert.Matches("^[0-9]{6}$", code);
    }
}
