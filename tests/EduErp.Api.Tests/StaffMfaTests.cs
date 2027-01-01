using System.Net;
using System.Text.Json;

namespace EduErp.Api.Tests;

/// <summary>
/// التحقق المتعدد للموظفين كما في أهداف الجودة: رمز برسالة عند الجهاز الجديد، والجهاز بعده موثوق.
/// ومسؤول المدرسة بتطبيق المصادقة دائمًا.
/// </summary>
public sealed class StaffMfaTests(ApiHost host)
{
    private const string Password = "staff-password-1";
    private const string MfaGrant = "urn:edu-erp:grant-type:mfa";
    private readonly Flows _api = new(host);

    private async Task<JsonElement> PasswordStepAsync(string login, string? deviceToken = null) =>
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/password",
            new { login, password = Password, device_token = deviceToken }), HttpStatusCode.OK);

    private async Task<(string Email, string Phone)> StaffWithPhoneAsync()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var phone = Flows.UniquePhone();
        var (email, _) = await _api.InvitedStaffAsync(admin, "registrar", phone: phone);
        return (email, phone);
    }

    [Fact]
    public async Task A_new_device_gets_an_sms_code_and_is_trusted_afterwards()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var phone = Flows.UniquePhone();
        var email = Flows.UniqueEmail("registrar");
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/staff/invitations",
            new { email, display_name = new { ar = "موظف" }, role = "registrar", phone }, admin), HttpStatusCode.Created);
        await _api.AcceptAsync(_api.LastToken(email), Password);

        // الجهاز الجديد: رمز برسالة إلى الرقم، والرقم يُعرض مقنّعًا
        var step = await PasswordStepAsync(email);
        Assert.Equal("sms", step.GetProperty("mfa").GetString());
        var hint = step.GetProperty("phone_hint").GetString()!;
        Assert.EndsWith(phone[^2..], hint, StringComparison.Ordinal);
        Assert.DoesNotContain(phone[5..^2], hint, StringComparison.Ordinal);

        var tokens = await Flows.ReadAsync(await _api.TokenAsync(("grant_type", MfaGrant), ("client_id", "staff-portal"),
            ("mfa_token", step.GetProperty("mfa_token").GetString()!), ("code", _api.LastOtp(phone))), HttpStatusCode.OK);
        var device = tokens.GetProperty("device_token").GetString()!;
        var session = new Session(tokens.GetProperty("access_token").GetString()!, null);
        Assert.Equal(school.TenantId.ToString(), session.Claim("tid"));

        // الجهاز نفسه: لا رمز، والمنحة بالتذكرة وحدها
        var again = await PasswordStepAsync(email, device);
        Assert.Equal("device", again.GetProperty("mfa").GetString());
        await _api.TokenOkAsync(("grant_type", MfaGrant), ("client_id", "staff-portal"),
            ("mfa_token", again.GetProperty("mfa_token").GetString()!));

        // جهاز آخر (بلا رمز الجهاز): رسالة من جديد
        Assert.Equal("sms", (await PasswordStepAsync(email)).GetProperty("mfa").GetString());

        // الرقم صار موثّقًا بالرمز، فيصلح للدخول بكلمة المرور
        Assert.Equal("device", (await PasswordStepAsync(phone, device)).GetProperty("mfa").GetString());
    }

    [Fact]
    public async Task School_admins_use_the_authenticator_even_with_a_phone()
    {
        var school = await _api.CreateSchoolAsync();
        var email = Flows.UniqueEmail("admin");
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, $"/ops/schools/{school.TenantId}/admins",
            new { email, display_name = new { ar = "مسؤول" }, phone = Flows.UniquePhone() }, await _api.OperatorAsync()), HttpStatusCode.Created);
        await _api.AcceptAsync(_api.LastToken(email), Password);

        Assert.Equal("enroll", (await PasswordStepAsync(email)).GetProperty("mfa").GetString());
    }

    [Fact]
    public async Task Staff_without_a_phone_enroll_an_authenticator_instead()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var email = Flows.UniqueEmail("teacher");
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/staff/invitations",
            new { email, display_name = new { ar = "معلم" }, role = "teacher", kind = "teacher" }, admin), HttpStatusCode.Created);
        await _api.AcceptAsync(_api.LastToken(email), Password);

        Assert.Equal("enroll", (await PasswordStepAsync(email)).GetProperty("mfa").GetString());
    }

    [Fact]
    public async Task An_sms_code_dies_after_five_wrong_attempts()
    {
        var (email, phone) = await StaffWithPhoneAsync();
        Flows.ForgetDevice(email);
        var step = await PasswordStepAsync(email);
        var ticket = step.GetProperty("mfa_token").GetString()!;
        var code = _api.LastOtp(phone);
        var wrong = code == "000000" ? "111111" : "000000";

        for (var i = 0; i < 5; i++)
        {
            await Flows.ReadAsync(await _api.TokenAsync(("grant_type", MfaGrant), ("client_id", "staff-portal"),
                ("mfa_token", ticket), ("code", wrong)), HttpStatusCode.BadRequest);
        }

        await Flows.ReadAsync(await _api.TokenAsync(("grant_type", MfaGrant), ("client_id", "staff-portal"),
            ("mfa_token", ticket), ("code", code)), HttpStatusCode.BadRequest);
    }

    [Fact]
    public async Task An_sms_code_is_accepted_once_and_a_resend_replaces_it()
    {
        var (email, phone) = await StaffWithPhoneAsync();
        var step = await PasswordStepAsync(email);
        var ticket = step.GetProperty("mfa_token").GetString()!;
        var first = _api.LastOtp(phone);

        var resent = await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/mfa/sms/resend", new { mfa_token = ticket }), HttpStatusCode.OK);
        var newTicket = resent.GetProperty("mfa_token").GetString()!;
        var second = _api.LastOtp(phone);

        // الرمز الأول بطل بإعادة الإرسال
        await Flows.ReadAsync(await _api.TokenAsync(("grant_type", MfaGrant), ("client_id", "staff-portal"),
            ("mfa_token", ticket), ("code", first)), HttpStatusCode.BadRequest);
        await _api.TokenOkAsync(("grant_type", MfaGrant), ("client_id", "staff-portal"), ("mfa_token", newTicket), ("code", second));
        await Flows.ReadAsync(await _api.TokenAsync(("grant_type", MfaGrant), ("client_id", "staff-portal"),
            ("mfa_token", newTicket), ("code", second)), HttpStatusCode.BadRequest);
    }

    [Fact]
    public async Task A_device_token_belongs_to_one_person_and_dies_with_a_password_reset()
    {
        var (email, _) = await StaffWithPhoneAsync();
        var (other, _) = await StaffWithPhoneAsync();
        var device = Flows.DeviceOf(email)!;

        // رمز جهاز شخص لا يعفي غيره
        Assert.Equal("sms", (await PasswordStepAsync(other, device)).GetProperty("mfa").GetString());

        // استعادة كلمة المرور تُبطل الأجهزة الموثوقة
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/password/forgot", new { login = email }), HttpStatusCode.Accepted);
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/password/reset",
            new { token = _api.LastToken(email), password = Password }), HttpStatusCode.NoContent);
        Assert.Equal("sms", (await PasswordStepAsync(email, device)).GetProperty("mfa").GetString());
    }

    [Fact]
    public async Task A_staff_login_code_does_not_work_as_a_guardian_login()
    {
        var (email, phone) = await StaffWithPhoneAsync();
        Flows.ForgetDevice(email);
        await PasswordStepAsync(email);

        await Flows.ReadAsync(await _api.TokenAsync(("grant_type", "urn:edu-erp:grant-type:otp"), ("client_id", "guardian-app"),
            ("phone", phone), ("code", _api.LastOtp(phone))), HttpStatusCode.BadRequest);
    }
}
