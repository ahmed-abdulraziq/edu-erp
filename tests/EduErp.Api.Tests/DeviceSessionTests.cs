using System.Net;
using System.Text.Json;
using EduErp.Core.Identity.Login;
using Microsoft.Extensions.DependencyInjection;
using Npgsql;

namespace EduErp.Api.Tests;

/// <summary>الأجهزة التي دخلت بالحساب: صاحبها يراها وينهيها، والتجديد يتوقف، والجهاز لا يبقى موثوقًا ولا تصله إشعارات.</summary>
public sealed class DeviceSessionTests(ApiHost host)
{
    private const string Password = "staff-password-1";
    private const string Mfa = "urn:edu-erp:grant-type:mfa";
    private readonly Flows _api = new(host);

    private Task<HttpResponseMessage> RefreshAsync(Session session, string client = "staff-portal") =>
        _api.TokenAsync(("grant_type", "refresh_token"), ("client_id", client), ("refresh_token", session.RefreshToken!));

    private async Task<List<JsonElement>> SessionsAsync(Session session) =>
        [.. (await Flows.ReadAsync(await Flows.GetAsync(_api.Core, "/me/sessions", session), HttpStatusCode.OK)).EnumerateArray()];

    private async Task<(Session Session, string Device)> StaffDeviceAsync(string email, string phone)
    {
        var step = await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/password", new { login = email, password = Password }), HttpStatusCode.OK);
        var tokens = await Flows.ReadAsync(await _api.TokenAsync(("grant_type", Mfa), ("client_id", "staff-portal"),
            ("mfa_token", step.GetProperty("mfa_token").GetString()!), ("code", _api.LastOtp(phone))), HttpStatusCode.OK);
        return (new Session(tokens.GetProperty("access_token").GetString()!, tokens.GetProperty("refresh_token").GetString()), tokens.GetProperty("device_token").GetString()!);
    }

    private async Task<(Session Admin, Guid Profile, string Email, string Phone)> StaffAsync()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var phone = Flows.UniquePhone();
        var email = Flows.UniqueEmail("registrar");
        var invited = await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/staff/invitations",
            new { email, display_name = new { ar = "موظف" }, role = "registrar", phone }, admin), HttpStatusCode.Created);
        await _api.AcceptAsync(_api.LastToken(email), Password);
        return (admin, invited.GetProperty("profile_id").GetGuid(), email, phone);
    }

    [Fact]
    public async Task Ending_another_device_stops_its_renewal_and_its_trust_and_leaves_this_one()
    {
        var (_, _, email, phone) = await StaffAsync();
        var (here, _) = await StaffDeviceAsync(email, phone);
        var (lost, lostDevice) = await StaffDeviceAsync(email, phone);

        var list = await SessionsAsync(here);
        Assert.Equal(2, list.Count);
        Assert.True(list[0].GetProperty("current").GetBoolean());
        Assert.Equal(here.Claim("sid"), list[0].GetProperty("id").GetString());
        Assert.Equal("staff-portal", list[1].GetProperty("app").GetString());
        Assert.NotEqual(JsonValueKind.Null, list[1].GetProperty("school").ValueKind);

        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, $"/me/sessions/{lost.Claim("sid")}/end", new { }, here), HttpStatusCode.NoContent);
        Assert.Equal("session_ended", (await Flows.ReadAsync(await RefreshAsync(lost), HttpStatusCode.BadRequest)).GetProperty("error_description").GetString());
        // والجهاز نفسه يُطلب منه رمز في الدخول التالي
        var again = await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/password", new { login = email, password = Password, device_token = lostDevice }), HttpStatusCode.OK);
        Assert.Equal("sms", again.GetProperty("mfa").GetString());
        await Flows.ReadAsync(await RefreshAsync(here), HttpStatusCode.OK);
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, $"/me/sessions/{lost.Claim("sid")}/end", new { }, here), HttpStatusCode.NotFound);
    }

    /// <summary>بدور الخدمة نفسه: تنظيف بلا صلاحية يفشل كل يوم، ولا يُرى إلا في السجل.</summary>
    [Fact]
    public async Task The_daily_cleaning_removes_what_ended_long_ago_and_nothing_else()
    {
        var (_, _, email, phone) = await StaffAsync();
        var (here, _) = await StaffDeviceAsync(email, phone);
        var (old, _) = await StaffDeviceAsync(email, phone);
        await using var conn = new NpgsqlConnection(host.CoreDb.AdminConnection);
        await conn.OpenAsync();
        await using (var age = new NpgsqlCommand("""
            WITH s AS (UPDATE identity.session SET ended_at = now() - interval '91 days', end_reason = 'by_owner' WHERE id = $1 RETURNING trusted_device_id)
            UPDATE identity.trusted_device d SET revoked_at = now() - interval '91 days' FROM s WHERE d.id = s.trusted_device_id
            """, conn) { Parameters = { new() { Value = Guid.Parse(old.Claim("sid")!) } } })
        {
            Assert.Equal(1, await age.ExecuteNonQueryAsync());
        }

        await using (var scope = host.Core.Services.CreateAsyncScope())
        {
            await scope.ServiceProvider.GetRequiredService<Sessions>().CleanAsync(TestContext.Current.CancellationToken);
        }

        await using var left = new NpgsqlCommand("""
            SELECT (SELECT count(*) FROM identity.session s WHERE s.person_id = c.person_id AND s.id = $2)::text || (SELECT count(*) FROM identity.session s WHERE s.id = $1)
                || (SELECT count(*) FROM identity.trusted_device d WHERE d.person_id = c.person_id)
            FROM identity.session c WHERE c.id = $2
            """, conn) { Parameters = { new() { Value = Guid.Parse(old.Claim("sid")!) }, new() { Value = Guid.Parse(here.Claim("sid")!) } } };
        Assert.Equal("101", await left.ExecuteScalarAsync());
        await Flows.ReadAsync(await RefreshAsync(here), HttpStatusCode.OK);
    }

    [Fact]
    public async Task A_renewed_session_is_the_same_session_and_ending_the_others_keeps_it()
    {
        var (_, _, email, phone) = await StaffAsync();
        var (here, _) = await StaffDeviceAsync(email, phone);
        var (other, _) = await StaffDeviceAsync(email, phone);
        var json = await Flows.ReadAsync(await RefreshAsync(here), HttpStatusCode.OK);
        var renewed = new Session(json.GetProperty("access_token").GetString()!, json.GetProperty("refresh_token").GetString());
        Assert.Equal(here.Claim("sid"), renewed.Claim("sid"));

        Assert.Equal(1, (await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/me/sessions/end-others", new { }, renewed), HttpStatusCode.OK)).GetProperty("ended").GetInt32());
        Assert.Single(await SessionsAsync(renewed));
        await Flows.ReadAsync(await RefreshAsync(other), HttpStatusCode.BadRequest);
        await Flows.ReadAsync(await RefreshAsync(renewed), HttpStatusCode.OK);
    }

    [Fact]
    public async Task Signing_out_ends_the_session_on_the_server_and_keeps_the_device_trusted()
    {
        var (_, _, email, phone) = await StaffAsync();
        var (here, device) = await StaffDeviceAsync(email, phone);
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/sign-out", new { }, here), HttpStatusCode.NoContent);
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/sign-out", new { }, here), HttpStatusCode.NoContent); // مرة ثانية بلا أثر
        await Flows.ReadAsync(await RefreshAsync(here), HttpStatusCode.BadRequest);
        var again = await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/password", new { login = email, password = Password, device_token = device }), HttpStatusCode.OK);
        Assert.Equal("device", again.GetProperty("mfa").GetString());
    }

    [Fact]
    public async Task Nobody_sees_or_ends_the_session_of_someone_else()
    {
        var (admin, _, email, phone) = await StaffAsync();
        var (staff, _) = await StaffDeviceAsync(email, phone);
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, $"/me/sessions/{staff.Claim("sid")}/end", new { }, admin), HttpStatusCode.NotFound);
        Assert.DoesNotContain(await SessionsAsync(admin), s => s.GetProperty("id").GetString() == staff.Claim("sid"));
        await Flows.ReadAsync(await RefreshAsync(staff), HttpStatusCode.OK);
    }

    [Fact]
    public async Task The_school_signs_an_employee_out_of_every_device_and_only_with_permission()
    {
        var (admin, profile, email, phone) = await StaffAsync();
        var (staff, _) = await StaffDeviceAsync(email, phone);
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, $"/staff/{admin.Claim("pid")}/sign-out", new { }, staff), HttpStatusCode.Forbidden);

        var (otherAdmin, _, _, _) = await StaffAsync();
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, $"/staff/{profile}/sign-out", new { }, otherAdmin), HttpStatusCode.NotFound);

        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, $"/staff/{profile}/sign-out", new { }, admin), HttpStatusCode.NoContent);
        await Flows.ReadAsync(await RefreshAsync(staff), HttpStatusCode.BadRequest);
    }

    [Fact]
    public async Task An_ended_guardian_session_gets_no_push_and_the_phone_is_named()
    {
        var school = await _api.CreateSchoolAsync();
        var (phone, _, session) = await _api.GuardianAsync(school);
        var token = $"device-{Guid.NewGuid():N}";
        await Flows.ReadAsync(await Flows.PutAsync(_api.Core, "/me/devices", new { token, platform = "android" }, session), HttpStatusCode.NoContent);
        Assert.Equal(1L, await CountAsync(token));

        _api.Core.DefaultRequestHeaders.TryAddWithoutValidation("X-Device", "ios");
        var second = await _api.GuardianSignInAsync(phone);
        _api.Core.DefaultRequestHeaders.Remove("X-Device");
        var list = await SessionsAsync(second);
        Assert.Equal("iOS", list[0].GetProperty("system").GetString());
        Assert.Equal("guardian-app", list[0].GetProperty("app").GetString());

        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, $"/me/sessions/{session.Claim("sid")}/end", new { }, second), HttpStatusCode.NoContent);
        Assert.Equal(0L, await CountAsync(token));
        await Flows.ReadAsync(await RefreshAsync(session, "guardian-app"), HttpStatusCode.BadRequest);
    }

    private async Task<long> CountAsync(string token)
    {
        await using var conn = new Npgsql.NpgsqlConnection(host.CoreDb.AdminConnection);
        await conn.OpenAsync();
        await using var cmd = new Npgsql.NpgsqlCommand("SELECT count(*) FROM notify.device WHERE token = $1", conn);
        cmd.Parameters.AddWithValue(token);
        return (long)(await cmd.ExecuteScalarAsync())!;
    }
}
