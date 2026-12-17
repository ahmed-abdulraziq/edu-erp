using System.Net;
using System.Text;

namespace EduErp.Api.Tests;

/// <summary>عرض المرحلة 2: موظف التشغيل ينشئ مدرسة واشتراكًا ويدعو مسؤولها، والمسؤول وولي الأمر يدخلان.</summary>
public sealed class OnboardingTests(ApiHost host)
{
    private readonly Flows _api = new(host);

    [Fact]
    public async Task Operator_creates_a_school_with_two_campuses_a_trial_and_its_admin()
    {
        var op = await _api.OperatorAsync();
        Assert.Equal("1", op.Claim("op"));
        Assert.Null(op.Claim("tid"));

        var school = await _api.CreateSchoolAsync("sis-essentials");
        var (_, admin) = await _api.SchoolAdminAsync(school);

        Assert.Equal(school.TenantId.ToString(), admin.Claim("tid"));
        Assert.Equal("staff", admin.Claim("pkd"));
        Assert.Contains("core.users.invite", admin.ClaimList("perm"));
        Assert.Contains("sis.fees.collect", admin.ClaimList("perm"));
        Assert.Contains("sis.students", admin.ClaimList("feat"));
        Assert.DoesNotContain("sis.results", admin.ClaimList("feat")); // في الخطة المتكاملة وحدها
        Assert.NotNull(admin.RefreshToken);

        var schools = await Flows.ReadAsync(await Flows.GetAsync(_api.Core, "/ops/schools", op), HttpStatusCode.OK);
        Assert.Contains(schools.EnumerateArray(), s => s.GetProperty("tenant_id").GetGuid() == school.TenantId);
    }

    [Fact]
    public async Task Sis_accepts_the_core_token_and_takes_the_tenant_from_it()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);

        var me = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/me", admin), HttpStatusCode.OK);
        Assert.Equal(school.TenantId, me.GetProperty("tenant_id").GetGuid());
        await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/students", admin), HttpStatusCode.OK);
        var fees = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/fees/settings", admin), HttpStatusCode.OK);
        Assert.False(fees.GetProperty("configured").GetBoolean()); // تجهيزها بحدث في المرحلة 3
    }

    [Fact]
    public async Task Guardian_signs_in_with_phone_and_otp_and_sees_only_their_children()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, profileId, guardian) = await _api.GuardianAsync(school);

        Assert.Equal("guardian", guardian.Claim("pkd"));
        Assert.Equal(profileId.ToString(), guardian.Claim("pid"));
        Assert.Equal(["sis.child.read", "sis.fees.pay_own"], guardian.ClaimList("perm"));
        Assert.NotNull(guardian.RefreshToken);

        await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/my/children", guardian), HttpStatusCode.OK);
        await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/students", guardian), HttpStatusCode.Forbidden);
        await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/fees/settings", guardian), HttpStatusCode.Forbidden);
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/ops/schools", new { }, guardian), HttpStatusCode.Forbidden);
    }

    [Fact]
    public async Task Without_a_token_every_protected_endpoint_answers_401()
    {
        await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/students"), HttpStatusCode.Unauthorized);
        await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/me"), HttpStatusCode.Unauthorized);
        await Flows.ReadAsync(await Flows.GetAsync(_api.Core, "/ops/schools"), HttpStatusCode.Unauthorized);
        await Flows.ReadAsync(await Flows.GetAsync(_api.Core, "/auth/profiles"), HttpStatusCode.Unauthorized);
    }

    [Fact]
    public async Task A_token_edited_to_point_at_another_school_is_rejected()
    {
        var schoolA = await _api.CreateSchoolAsync();
        var schoolB = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(schoolA);

        // تغيير المستأجر في حمولة الرمز مع إبقاء التوقيع: التوقيع لا يطابق، فيُرفض
        var parts = admin.AccessToken.Split('.');
        var payload = Encoding.UTF8.GetString(Base64UrlDecode(parts[1])).Replace(schoolA.TenantId.ToString(), schoolB.TenantId.ToString(), StringComparison.Ordinal);
        var forged = new Session($"{parts[0]}.{Base64UrlEncode(Encoding.UTF8.GetBytes(payload))}.{parts[2]}", null);

        await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/students", forged), HttpStatusCode.Unauthorized);
        await Flows.ReadAsync(await Flows.GetAsync(_api.Core, "/auth/profiles", forged), HttpStatusCode.Unauthorized);
    }

    private static byte[] Base64UrlDecode(string s)
    {
        s = s.Replace('-', '+').Replace('_', '/');
        return Convert.FromBase64String(s.PadRight(s.Length + ((4 - (s.Length % 4)) % 4), '='));
    }

    private static string Base64UrlEncode(byte[] bytes) => Convert.ToBase64String(bytes).TrimEnd('=').Replace('+', '-').Replace('/', '_');

    [Fact]
    public async Task An_operator_token_is_not_accepted_by_sis()
    {
        // موجّه للنواة وحدها (الجمهور)، فإدارة الطلاب ترفضه قبل أي فحص صلاحية
        await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/me", await _api.OperatorAsync()), HttpStatusCode.Unauthorized);
    }
}
