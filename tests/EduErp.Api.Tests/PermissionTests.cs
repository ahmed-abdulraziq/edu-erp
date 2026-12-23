using System.Net;

namespace EduErp.Api.Tests;

/// <summary>الصلاحيات: القبول والرفض لكل دور، والنطاق بالفرع، والميزة خارج الاشتراك.</summary>
public sealed class PermissionTests(ApiHost host)
{
    private readonly Flows _api = new(host);

    public static TheoryData<string, string, bool, bool, bool> Matrix => new()
    {
        // الدور، نوع الملف، /students، /fees/settings، دعوة موظف
        { "registrar", "staff", true, false, false },
        { "accountant", "staff", true, true, false },
        { "teacher", "teacher", false, false, false },
    };

    [Theory]
    [MemberData(nameof(Matrix))]
    public async Task Each_role_gets_exactly_its_endpoints(string role, string kind, bool students, bool fees, bool invite)
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var user = await _api.StaffAsync(admin, role, kind: kind);

        Assert.Equal(kind, user.Claim("pkd"));
        await Expect(await Flows.GetAsync(_api.Sis, "/students", user), students);
        await Expect(await Flows.GetAsync(_api.Sis, "/fees/settings", user), fees);
        await Expect(await Flows.PostAsync(_api.Core, "/staff/invitations",
            new { email = Flows.UniqueEmail("x"), display_name = new { ar = "س" }, role = "registrar" }, user), invite, HttpStatusCode.Created);
        await Expect(await Flows.GetAsync(_api.Sis, "/my/children", user), false);
    }

    [Fact]
    public async Task The_school_admin_gets_every_staff_endpoint()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);

        await Expect(await Flows.GetAsync(_api.Sis, "/students", admin), true);
        await Expect(await Flows.GetAsync(_api.Sis, "/fees/settings", admin), true);
        await Expect(await Flows.GetAsync(_api.Sis, "/my/children", admin), false);
        await Expect(await Flows.GetAsync(_api.Core, "/ops/schools", admin), false);
    }

    [Fact]
    public async Task A_campus_scoped_admin_invites_only_into_their_campus()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var campusAdmin = await _api.StaffAsync(admin, "school_admin", school.CampusA);

        Assert.Contains($"core.users.invite@{school.CampusA}", campusAdmin.ClaimList("perm"));
        Assert.DoesNotContain("core.users.invite", campusAdmin.ClaimList("perm"));

        object Invite(Guid? campus) => new { email = Flows.UniqueEmail("t"), display_name = new { ar = "م" }, role = "registrar", campus_id = campus };
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/staff/invitations", Invite(school.CampusA), campusAdmin), HttpStatusCode.Created);
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/staff/invitations", Invite(school.CampusB), campusAdmin), HttpStatusCode.Forbidden);
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/staff/invitations", Invite(null), campusAdmin), HttpStatusCode.Forbidden);
    }

    [Fact]
    public async Task A_school_without_a_subscription_is_refused_every_sis_module()
    {
        var school = await _api.CreateSchoolAsync(plan: null);
        var (_, admin) = await _api.SchoolAdminAsync(school);

        Assert.Empty(admin.ClaimList("feat"));
        var refused = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/students", admin), HttpStatusCode.Forbidden);
        Assert.Equal("feature_not_entitled", refused.GetProperty("code").GetString());
        await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/fees/settings", admin), HttpStatusCode.Forbidden);
    }

    [Fact]
    public async Task A_second_trial_for_the_same_school_is_refused()
    {
        var school = await _api.CreateSchoolAsync();
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, $"/ops/schools/{school.TenantId}/trial",
            new { plan = "sis-complete", committed_quantity = 100 }, await _api.OperatorAsync()), HttpStatusCode.Conflict);
    }

    [Fact]
    public async Task Ops_endpoints_refuse_school_users_and_school_endpoints_refuse_the_operator()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);

        await Expect(await Flows.PostAsync(_api.Core, $"/ops/schools/{school.TenantId}/admins",
            new { email = Flows.UniqueEmail("x"), display_name = new { ar = "س" } }, admin), false);
        await Expect(await Flows.PostAsync(_api.Core, "/staff/invitations",
            new { email = Flows.UniqueEmail("x"), display_name = new { ar = "س" }, role = "registrar" }, await _api.OperatorAsync()), false);
    }

    private static async Task Expect(HttpResponseMessage response, bool allowed, HttpStatusCode ok = HttpStatusCode.OK) =>
        await Flows.ReadAsync(response, allowed ? ok : HttpStatusCode.Forbidden);
}
