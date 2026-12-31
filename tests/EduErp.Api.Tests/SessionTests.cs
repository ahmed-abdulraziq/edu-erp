using System.Net;
using Npgsql;

namespace EduErp.Api.Tests;

/// <summary>التجديد، وتبديل المدرسة، والإبطال، وعزل المستأجرين عبر الواجهات.</summary>
public sealed class SessionTests(ApiHost host)
{
    private readonly Flows _api = new(host);

    private Task<HttpResponseMessage> RefreshAsync(Session session, string clientId = "staff-portal", string? profileId = null) =>
        profileId is null
            ? _api.TokenAsync(("grant_type", "refresh_token"), ("client_id", clientId), ("refresh_token", session.RefreshToken!))
            : _api.TokenAsync(("grant_type", "refresh_token"), ("client_id", clientId), ("refresh_token", session.RefreshToken!), ("profile_id", profileId));

    [Fact]
    public async Task Refresh_keeps_the_profile_and_rotates_the_refresh_token()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);

        var json = await Flows.ReadAsync(await RefreshAsync(admin), HttpStatusCode.OK);
        var renewed = new Session(json.GetProperty("access_token").GetString()!, json.GetProperty("refresh_token").GetString());

        Assert.Equal(admin.Claim("pid"), renewed.Claim("pid"));
        Assert.NotEqual(admin.RefreshToken, renewed.RefreshToken);
    }

    [Fact]
    public async Task A_person_in_two_schools_switches_and_the_new_token_carries_the_new_school()
    {
        var schoolA = await _api.CreateSchoolAsync();
        var schoolB = await _api.CreateSchoolAsync();
        var (email, adminA) = await _api.SchoolAdminAsync(schoolA);

        // الشخص نفسه يُدعى للمدرسة الثانية، ويقبل بكلمة مروره القائمة
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, $"/ops/schools/{schoolB.TenantId}/admins",
            new { email, display_name = new { ar = "مسؤول" } }, await _api.OperatorAsync()), HttpStatusCode.Created);
        var invitation = _api.LastToken(email);
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/invitations/accept",
            new { token = invitation, password = "wrong-password-1" }), HttpStatusCode.BadRequest);
        await _api.AcceptAsync(invitation, "admin-password-1");

        var profiles = await Flows.ReadAsync(await Flows.GetAsync(_api.Core, "/auth/profiles", adminA), HttpStatusCode.OK);
        var profileB = profiles.EnumerateArray().Single(p => p.GetProperty("tenant_id").GetGuid() == schoolB.TenantId)
            .GetProperty("profile_id").GetString()!;

        var json = await Flows.ReadAsync(await RefreshAsync(adminA, profileId: profileB), HttpStatusCode.OK);
        var switched = new Session(json.GetProperty("access_token").GetString()!, null);
        Assert.Equal(schoolB.TenantId.ToString(), switched.Claim("tid"));
        Assert.Equal(profileB, switched.Claim("pid"));
        Assert.Equal(adminA.Claim("sub"), switched.Claim("sub"));

        var me = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/me", switched), HttpStatusCode.OK);
        Assert.Equal(schoolB.TenantId, me.GetProperty("tenant_id").GetGuid());
    }

    /// <summary>ردود فيها بيانات طلاب وأسر لا تبقى في متصفح جهاز مشترك بعد الخروج.</summary>
    [Fact]
    public async Task Answers_are_never_stored_on_the_way()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        foreach (var (client, path) in new[] { (_api.Core, "/auth/me"), (_api.Sis, "/me"), (_api.Sis, "/students"), (_api.Sis, "/no-such-page") })
        {
            using var response = await Flows.GetAsync(client, path, admin);
            Assert.True(response.Headers.CacheControl?.NoStore, path);
        }
    }

    [Fact]
    public async Task Switching_to_a_profile_of_someone_else_is_refused()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var (_, otherProfile, _) = await _api.GuardianAsync(school);

        await Flows.ReadAsync(await RefreshAsync(admin, profileId: otherProfile.ToString()), HttpStatusCode.BadRequest);
    }

    [Fact]
    public async Task A_password_reset_revokes_existing_sessions()
    {
        var school = await _api.CreateSchoolAsync();
        var (email, admin) = await _api.SchoolAdminAsync(school);

        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/password/forgot", new { login = email }), HttpStatusCode.Accepted);
        var resetToken = _api.LastToken(email);
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/password/reset",
            new { token = resetToken, password = "short" }), HttpStatusCode.BadRequest);
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/password/reset",
            new { token = resetToken, password = "a-brand-new-password" }), HttpStatusCode.NoContent);

        await Flows.ReadAsync(await RefreshAsync(admin), HttpStatusCode.BadRequest);
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/password/reset",
            new { token = resetToken, password = "another-password-1" }), HttpStatusCode.BadRequest); // الرابط لمرة واحدة
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/password",
            new { login = email, password = "admin-password-1" }), HttpStatusCode.BadRequest);
        await _api.PasswordLoginAsync(email, "a-brand-new-password");
    }

    [Fact]
    public async Task Logout_revokes_the_refresh_token()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);

        using var revoke = new FormUrlEncodedContent(new Dictionary<string, string>
        {
            ["client_id"] = "staff-portal",
            ["token"] = admin.RefreshToken!,
            ["token_type_hint"] = "refresh_token",
        });
        Assert.Equal(HttpStatusCode.OK, (await _api.Core.PostAsync("/connect/revoke", revoke)).StatusCode);
        await Flows.ReadAsync(await RefreshAsync(admin), HttpStatusCode.BadRequest);
    }

    [Fact]
    public async Task A_suspended_school_cannot_renew_tokens()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);

        await using (var conn = new NpgsqlConnection(host.CoreDb.AdminConnection))
        {
            await conn.OpenAsync();
            await using var cmd = new NpgsqlCommand($"UPDATE org.tenant SET status = 'suspended' WHERE id = '{school.TenantId}'", conn);
            await cmd.ExecuteNonQueryAsync();
        }

        var refused = await Flows.ReadAsync(await RefreshAsync(admin), HttpStatusCode.BadRequest);
        Assert.Equal("school_inactive", refused.GetProperty("error_description").GetString());
    }

    [Fact]
    public async Task A_guardian_session_lives_90_days_and_a_staff_session_30_minutes()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var (_, _, guardian) = await _api.GuardianAsync(school);

        var lifetimes = new List<double>();
        await using var conn = new NpgsqlConnection(host.CoreDb.AdminConnection);
        await conn.OpenAsync();
        foreach (var sub in new[] { admin.Claim("sub"), guardian.Claim("sub") })
        {
            await using var cmd = new NpgsqlCommand("""
                SELECT extract(epoch FROM "ExpirationDate" - "CreationDate") FROM identity.oidc_token
                WHERE "Subject" = $1 AND "Type" = 'urn:ietf:params:oauth:token-type:refresh_token' ORDER BY "CreationDate" DESC LIMIT 1
                """, conn);
            cmd.Parameters.AddWithValue(sub!);
            lifetimes.Add(Convert.ToDouble(await cmd.ExecuteScalarAsync(), System.Globalization.CultureInfo.InvariantCulture));
        }

        Assert.True(Math.Abs(lifetimes[0] - TimeSpan.FromMinutes(30).TotalSeconds) < 2, $"staff: {lifetimes[0]}");
        Assert.True(Math.Abs(lifetimes[1] - TimeSpan.FromDays(90).TotalSeconds) < 2, $"guardian: {lifetimes[1]}");
        Assert.Equal(600, long.Parse(admin.Claim("exp")!, System.Globalization.CultureInfo.InvariantCulture)
            - long.Parse(admin.Claim("iat")!, System.Globalization.CultureInfo.InvariantCulture));
    }

    [Fact]
    public async Task A_school_user_sees_no_row_of_another_school_through_the_api()
    {
        var schoolA = await _api.CreateSchoolAsync();
        var schoolB = await _api.CreateSchoolAsync();
        var (_, adminA) = await _api.SchoolAdminAsync(schoolA);
        var (_, adminB) = await _api.SchoolAdminAsync(schoolB);

        await using (var conn = new NpgsqlConnection(host.SisDb.AdminConnection))
        {
            await conn.OpenAsync();
            foreach (var (tenant, number) in new[] { (schoolA.TenantId, "A-1"), (schoolB.TenantId, "B-1"), (schoolB.TenantId, "B-2") })
            {
                await using var cmd = new NpgsqlCommand("""
                    INSERT INTO student.student (tenant_id, profile_id, person_id, student_number, legal_name, birth_date, gender,
                                                 nationality, id_type, id_number)
                    VALUES ($1, gen_random_uuid(), gen_random_uuid(), $2, '{"ar":"طالب"}', '2015-01-01', 'male', 'EG', 'passport', $2)
                    """, conn);
                cmd.Parameters.AddWithValue(tenant);
                cmd.Parameters.AddWithValue(number);
                await cmd.ExecuteNonQueryAsync();
            }
        }

        var seenByA = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/students", adminA), HttpStatusCode.OK);
        var seenByB = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/students", adminB), HttpStatusCode.OK);
        Assert.Equal(["A-1"], seenByA.GetProperty("items").EnumerateArray().Select(s => s.GetProperty("student_number").GetString()));
        Assert.Equal(["B-1", "B-2"], seenByB.GetProperty("items").EnumerateArray().Select(s => s.GetProperty("student_number").GetString()));
    }
}
