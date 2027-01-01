using System.Net;
using System.Text.Json;
using EduErp.Platform.Data;
using Npgsql;

namespace EduErp.Api.Tests;

/// <summary>أدوار تصنعها المدرسة، وتغيير أدوار الموظف وفروعه، وإنهاء عمله: لا أحد يعطي ما ليس عنده، ولا تبقى مدرسة بلا مسؤول.</summary>
public sealed class RoleTests(ApiHost host)
{
    private readonly Flows _api = new(host);

    private static async Task<JsonElement> ReadAsync(Task<HttpResponseMessage> response, HttpStatusCode status = HttpStatusCode.OK) => await Flows.ReadAsync(await response, status);

    private static async Task<string> RefusedAsync(Task<HttpResponseMessage> response, HttpStatusCode status = HttpStatusCode.Conflict) => (await ReadAsync(response, status)).GetProperty("code").GetString()!;

    private Task<Session> AgainAsync(Session s) => _api.TokenOkAsync(("grant_type", "refresh_token"), ("client_id", "staff-portal"), ("refresh_token", s.RefreshToken!));

    private async Task<JsonElement> RoleAsync(Session admin, string name, params string[] permissions) =>
        await ReadAsync(Flows.PostAsync(_api.Core, "/roles", Named(name, permissions), admin), HttpStatusCode.Created);

    private static object Named(string name, params string[] permissions) => new { name = new { ar = name }, permissions };

    private static Guid Id(JsonElement e) => e.GetProperty("id").GetGuid();

    private static string Pid(Session s) => s.Claim("pid")!;

    private static object Roles(params (Guid Role, Guid? Campus)[] roles) => new { roles = roles.Select(r => new { role_id = r.Role, campus_id = r.Campus }).ToArray() };

    private async Task<Dictionary<string, JsonElement>> AllAsync(Session who) => (await ReadAsync(Flows.GetAsync(_api.Core, "/roles", who))).EnumerateArray().ToDictionary(r => r.GetProperty("code").GetString()!);

    [Fact]
    public async Task A_school_makes_a_role_and_gives_it_in_one_campus()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);

        // الأذونات بأقسامها، وما ليس عند المسؤول لا يمنحه
        var permissions = (await ReadAsync(Flows.GetAsync(_api.Core, "/permissions", admin))).EnumerateArray().ToDictionary(p => p.GetProperty("code").GetString()!);
        Assert.False(permissions["sis.health.read"].GetProperty("grantable").GetBoolean());
        Assert.True(permissions["sis.fees.collect"].GetProperty("grantable").GetBoolean());
        Assert.False(permissions["sis.fees.issue"].GetProperty("campus_scoped").GetBoolean());
        Assert.DoesNotContain(permissions.Keys, c => c is "sis.child.read" or "sis.self.read");
        Assert.Equal("permission_not_yours", await RefusedAsync(Flows.PostAsync(_api.Core, "/roles", Named("طبيب", "sis.health.read"), admin), HttpStatusCode.Forbidden));

        // ما يقوم عليه الإذن يأتي معه، والاسم لا يتكرر ولو كان لدور أساسي
        var role = await RoleAsync(admin, "مديرة شؤون الفرع", "sis.fees.collect", "sis.fees.issue");
        Assert.Equal(["sis.fees.collect", "sis.fees.issue", "sis.fees.read", "sis.student.read"], role.GetProperty("permissions").EnumerateArray().Select(p => p.GetString()).Order(StringComparer.Ordinal));
        Assert.Equal(["sis.fees.collect", "sis.fees.read", "sis.student.read"], role.GetProperty("campus_permissions").EnumerateArray().Select(p => p.GetString()).Order(StringComparer.Ordinal)); // ما يبقى منه في فرع
        Assert.Equal(("school", 0, 1, true), (role.GetProperty("origin").GetString(), role.GetProperty("members").GetInt32(), role.GetProperty("version").GetInt32(), role.GetProperty("assignable").GetBoolean()));
        Assert.Equal("role_name_taken", await RefusedAsync(Flows.PostAsync(_api.Core, "/roles", Named("المحاسب", "sis.student.read"), admin)));
        await ReadAsync(Flows.PostAsync(_api.Core, "/roles", Named("x", "sis.child.read"), admin), HttpStatusCode.BadRequest);

        // تُسند على فرع: ما للمدرسة كلها لا يصل، ولو كان في الدور
        var staff = await _api.StaffAsync(admin, role.GetProperty("code").GetString()!, school.CampusA);
        Assert.Equal([$"sis.fees.collect@{school.CampusA}", $"sis.fees.read@{school.CampusA}", $"sis.student.read@{school.CampusA}"], staff.ClaimList("perm").Order(StringComparer.Ordinal));
        Assert.Equal(1, (await AllAsync(admin))[role.GetProperty("code").GetString()!].GetProperty("members").GetInt32());

        // تعديلها يسري عند تجديد الرمز، ونسخة قديمة تُرفض
        object Change(int version, params string[] list) => new { name = new { ar = "مديرة شؤون الفرع", en = "Campus affairs" }, permissions = list, version };
        var changed = await ReadAsync(Flows.PutAsync(_api.Core, $"/roles/{Id(role)}", Change(1, "sis.student.read", "sis.messages.send"), admin));
        Assert.Equal(2, changed.GetProperty("version").GetInt32());
        Assert.Equal("stale_version", await RefusedAsync(Flows.PutAsync(_api.Core, $"/roles/{Id(role)}", Change(1, "sis.student.read"), admin)));
        Assert.Equal([$"sis.messages.read@{school.CampusA}", $"sis.messages.send@{school.CampusA}", $"sis.student.read@{school.CampusA}"], (await AgainAsync(staff)).ClaimList("perm").Order(StringComparer.Ordinal));

        // لا يُحذف دور وعليه أحد، والأساسي لا يُعدّل ولا يُحذف
        Assert.Equal("role_in_use", await RefusedAsync(Flows.DeleteAsync(_api.Core, $"/roles/{Id(role)}", admin)));
        var registrar = Id((await AllAsync(admin))["registrar"]);
        Assert.Equal("role_unknown", await RefusedAsync(Flows.PutAsync(_api.Core, $"/roles/{registrar}", Change(1, "sis.student.read"), admin), HttpStatusCode.NotFound));
        await ReadAsync(Flows.PutAsync(_api.Core, $"/staff/{Pid(staff)}/roles", Roles((registrar, null)), admin));
        Assert.Equal(HttpStatusCode.NoContent, (await Flows.DeleteAsync(_api.Core, $"/roles/{Id(role)}", admin)).StatusCode);
        Assert.DoesNotContain(role.GetProperty("code").GetString()!, (await AllAsync(admin)).Keys);

        // مدرسة أخرى لا تراه ولا تسنده، ومن لا إذن له لا يصنع أدوارًا
        var other = await RoleAsync(admin, "منسق", "sis.student.read");
        var (_, stranger) = await _api.SchoolAdminAsync(await _api.CreateSchoolAsync());
        Assert.DoesNotContain(other.GetProperty("code").GetString()!, (await AllAsync(stranger)).Keys);
        Assert.Equal("role_unknown", await RefusedAsync(Flows.PutAsync(_api.Core, $"/roles/{Id(other)}", Change(1, "sis.student.read"), stranger), HttpStatusCode.NotFound));
        await ReadAsync(Flows.GetAsync(_api.Core, "/permissions", await AgainAsync(staff)), HttpStatusCode.Forbidden);
    }

    [Fact]
    public async Task Nobody_gives_more_than_they_have()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var (a, b) = (school.CampusA, school.CampusB);
        var system = await AllAsync(admin);
        var people = await RoleAsync(admin, "شؤون الموظفين", "core.users.invite", "sis.student.read", "sis.messages.read");
        var reader = await RoleAsync(admin, "قارئ", "sis.student.read");
        var hr = await _api.StaffAsync(admin, people.GetProperty("code").GetString()!);
        var target = await _api.StaffAsync(admin, reader.GetProperty("code").GetString()!);

        // شؤون الموظفين: يسند القارئ، ولا يسند محاسبًا ولا مسؤولًا، ولا يسحب دور من فوقه
        object Invite(string role) => new { email = $"x-{Guid.NewGuid():N}@example.test", display_name = new { ar = "موظف" }, role, kind = "staff" };
        await ReadAsync(Flows.PostAsync(_api.Core, "/staff/invitations", Invite(reader.GetProperty("code").GetString()!), hr), HttpStatusCode.Created);
        foreach (var role in new[] { "accountant", "school_admin", "nurse" })
        {
            Assert.Equal("permission_not_yours", await RefusedAsync(Flows.PostAsync(_api.Core, "/staff/invitations", Invite(role), hr), HttpStatusCode.Forbidden));
            Assert.Equal("permission_not_yours", await RefusedAsync(Flows.PutAsync(_api.Core, $"/staff/{Pid(target)}/roles", Roles((Id(system[role]), null)), hr), HttpStatusCode.Forbidden));
        }

        Assert.Equal("permission_not_yours", await RefusedAsync(Flows.PutAsync(_api.Core, $"/staff/{Pid(admin)}/roles", Roles((Id(reader), null)), hr), HttpStatusCode.Forbidden));
        Assert.Equal("permission_not_yours", await RefusedAsync(Flows.PostAsync(_api.Core, $"/staff/{Pid(admin)}/end", new { }, hr), HttpStatusCode.Forbidden));
        var seen = await AllAsync(hr);
        Assert.Equal((true, false), (seen[reader.GetProperty("code").GetString()!].GetProperty("assignable").GetBoolean(), seen["accountant"].GetProperty("assignable").GetBoolean()));

        // لا أحد يغيّر أدواره، ولا تبقى المدرسة بلا مسؤول
        Assert.Equal("own_roles", await RefusedAsync(Flows.PutAsync(_api.Core, $"/staff/{Pid(admin)}/roles", Roles((Id(reader), null)), admin)));
        var second = await _api.StaffAsync(admin, "school_admin");
        var both = await Task.WhenAll(Flows.PutAsync(_api.Core, $"/staff/{Pid(second)}/roles", Roles((Id(reader), null)), admin), Flows.PutAsync(_api.Core, $"/staff/{Pid(admin)}/roles", Roles((Id(reader), null)), second));
        Assert.Equal([HttpStatusCode.OK, HttpStatusCode.Forbidden], both.Select(r => r.StatusCode).Order()); // الثاني لم يعد مسؤولًا حين جاء دوره
        var left = both[0].StatusCode == HttpStatusCode.OK ? admin : second;
        Assert.Equal(1L, await host.CoreDb.ScalarAsync($"""
            SELECT count(*) FROM identity.role_assignment a JOIN identity.role r ON r.id = a.role_id WHERE a.tenant_id = '{school.TenantId}' AND r.code = 'school_admin' AND (a.valid_to IS NULL OR a.valid_to > now())
            """));

        // مسؤول فرع: موظفو فرعه وحدهم، ويغيّر ما في فرعه دون غيره
        var campus = await _api.StaffAsync(left, "school_admin", a);
        var shared = await _api.StaffAsync(left, "registrar", a);
        await ReadAsync(Flows.PutAsync(_api.Core, $"/staff/{Pid(shared)}/roles", Roles((Id(system["registrar"]), a), (Id(system["cashier"]), b)), left));
        var elsewhere = await _api.StaffAsync(left, "registrar", b);
        var mine = (await ReadAsync(Flows.GetAsync(_api.Core, "/staff", campus))).EnumerateArray().ToDictionary(m => m.GetProperty("profile_id").GetString()!);
        Assert.Equal(new[] { Pid(campus), Pid(shared) }.Order(StringComparer.Ordinal), mine.Keys.Order(StringComparer.Ordinal));
        Assert.Equal("registrar", Assert.Single(mine[Pid(shared)].GetProperty("roles").EnumerateArray()).GetProperty("code").GetString()); // وفرعه الآخر ليس شأنه
        Assert.True(mine[Pid(campus)].GetProperty("self").GetBoolean());
        Assert.Equal("staff_unknown", await RefusedAsync(Flows.PutAsync(_api.Core, $"/staff/{Pid(elsewhere)}/roles", Roles((Id(system["nurse"]), a)), campus), HttpStatusCode.NotFound));
        Assert.Equal("scope_denied", await RefusedAsync(Flows.PutAsync(_api.Core, $"/staff/{Pid(shared)}/roles", Roles((Id(system["nurse"]), b)), campus), HttpStatusCode.Forbidden));
        Assert.Equal("scope_denied", await RefusedAsync(Flows.PutAsync(_api.Core, $"/staff/{Pid(shared)}/roles", Roles((Id(system["nurse"]), null)), campus), HttpStatusCode.Forbidden));
        Assert.Equal("works_elsewhere", await RefusedAsync(Flows.PostAsync(_api.Core, $"/staff/{Pid(shared)}/end", new { }, campus)));
        await ReadAsync(Flows.PutAsync(_api.Core, $"/staff/{Pid(shared)}/roles", Roles((Id(system["nurse"]), a)), campus));
        Assert.Equal([$"cashier@{b}", $"nurse@{a}"], (await ReadAsync(Flows.GetAsync(_api.Core, "/staff", left))).EnumerateArray().Single(m => m.GetProperty("profile_id").GetString() == Pid(shared))
            .GetProperty("roles").EnumerateArray().Select(r => $"{r.GetProperty("code").GetString()}@{r.GetProperty("campus_id").GetString()}").Order(StringComparer.Ordinal));
        Assert.Equal(HttpStatusCode.NoContent, (await Flows.PutAsync(_api.Core, $"/staff/{Pid(shared)}/roles", Roles(), campus)).StatusCode); // لم يبق له دور في هذا الفرع، وهو باقٍ في الآخر
        Assert.Equal("no_role_left", await RefusedAsync(Flows.PutAsync(_api.Core, $"/staff/{Pid(shared)}/roles", Roles(), left)));
        await ReadAsync(Flows.GetAsync(_api.Core, "/permissions", campus), HttpStatusCode.Forbidden); // الأدوار للمدرسة كلها
    }

    /// <summary>طلب بدأ ثم انتظر دوره، وفي انتظاره سُحب دور صاحبه: يُحكم عليه بما هو عليه الآن، لا بما كان حين بدأ.</summary>
    [Fact]
    public async Task Whoever_waited_while_their_role_was_taken_away_is_no_longer_an_administrator()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var second = await _api.StaffAsync(admin, "school_admin");
        var reader = await RoleAsync(admin, "قارئ", "sis.student.read");

        await using var other = new NpgsqlConnection(host.CoreDb.AdminConnection);
        await other.OpenAsync();
        await using var taking = await other.BeginTransactionAsync();
        async Task RunAsync(string sql)
        {
            await using var cmd = new NpgsqlCommand(sql, other, taking);
            await cmd.ExecuteNonQueryAsync();
        }

        await RunAsync($"SELECT pg_advisory_xact_lock(hashtextextended('roles:{school.TenantId}', 0))");
        var waiting = Flows.PutAsync(_api.Core, $"/staff/{Pid(second)}/roles", Roles((Id(reader), null)), admin);
        await RegistrationTests.EventuallyAsync(() => host.CoreDb.ScalarAsync($"SELECT count(*) FROM pg_locks l WHERE l.locktype = 'advisory' AND NOT l.granted AND ((l.classid::bigint << 32) | l.objid::bigint) = hashtextextended('roles:{school.TenantId}', 0)"), n => n == 1);
        await RunAsync($"UPDATE identity.role_assignment SET valid_to = clock_timestamp() WHERE profile_id = '{Pid(admin)}'");
        await taking.CommitAsync();

        Assert.Equal("permission_not_yours", await RefusedAsync(waiting, HttpStatusCode.Forbidden));
        Assert.Equal(1L, await host.CoreDb.ScalarAsync($"""
            SELECT count(*) FROM identity.role_assignment a JOIN identity.role r ON r.id = a.role_id WHERE a.tenant_id = '{school.TenantId}' AND r.code = 'school_admin' AND (a.valid_to IS NULL OR a.valid_to > now())
            """));
    }

    [Fact]
    public async Task Whoever_leaves_loses_access_and_their_sections_and_may_come_back()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        await Academy.OpenYearAsync(_api, admin, "2026-2027");
        var (email, teacher) = await _api.InvitedStaffAsync(admin, "teacher", null, "teacher");
        await RegistrationTests.EventuallyAsync(() => ReadAsync(Flows.GetAsync(_api.Sis, "/academic/teachers", admin)), t => t.GetArrayLength() == 1);
        var years = await ReadAsync(Flows.GetAsync(_api.Sis, "/academic/years", admin));
        var section = Guid.Parse((await host.SisDb.QueryAsync($"SELECT id::text FROM academic.section WHERE tenant_id = '{school.TenantId}' ORDER BY code LIMIT 1", r => r.GetString(0)))[0]);
        Assert.Equal(1, years.GetArrayLength());
        await ReadAsync(Flows.PutAsync(_api.Sis, $"/academic/sections/{section}/assignments", new { assignments = new[] { new { subject_id = (Guid?)null, teacher_profile_id = Pid(teacher), is_homeroom = true } } }, admin));

        Assert.Equal(HttpStatusCode.NoContent, (await Flows.PostAsync(_api.Core, $"/staff/{Pid(teacher)}/end", new { }, admin)).StatusCode);
        Assert.Equal("staff_unknown", await RefusedAsync(Flows.PostAsync(_api.Core, $"/staff/{Pid(teacher)}/end", new { }, admin), HttpStatusCode.NotFound));
        await ReadAsync(_api.TokenAsync(("grant_type", "refresh_token"), ("client_id", "staff-portal"), ("refresh_token", teacher.RefreshToken!)), HttpStatusCode.BadRequest);
        await RegistrationTests.EventuallyAsync(() => ReadAsync(Flows.GetAsync(_api.Sis, "/academic/teachers", admin)), t => t.GetArrayLength() == 0);
        await RegistrationTests.EventuallyAsync(() => host.SisDb.ScalarAsync($"SELECT count(*) FROM academic.teaching_assignment WHERE tenant_id = '{school.TenantId}'"), n => n == 0);
        Assert.DoesNotContain((await ReadAsync(Flows.GetAsync(_api.Core, "/staff", admin))).EnumerateArray(), m => m.GetProperty("profile_id").GetString() == Pid(teacher));

        // يعود بدعوة جديدة: ملفه نفسه، وكلمة مروره، وبالدور الجديد وحده
        await ReadAsync(Flows.PostAsync(_api.Core, "/staff/invitations", new { email, display_name = new { ar = "المعلم" }, role = "teacher", kind = "teacher", campus_id = school.CampusA }, admin), HttpStatusCode.Created);
        await _api.AcceptAsync(_api.LastToken(email), "staff-password-1");
        var again = await _api.PasswordLoginAsync(email, "staff-password-1");
        Assert.Equal(Pid(teacher), Pid(again));
        Assert.All(again.ClaimList("perm"), p => Assert.EndsWith($"@{school.CampusA}", p, StringComparison.Ordinal));
        await RegistrationTests.EventuallyAsync(() => ReadAsync(Flows.GetAsync(_api.Sis, "/academic/teachers", admin)), t => t.GetArrayLength() == 1);
    }

    /// <summary>القاعدة نفسها: كود مدرسة لا يغيّر دورًا أساسيًا ولا دور غيرها ولو أخطأ.</summary>
    [Fact]
    public async Task The_database_refuses_changes_to_roles_of_others()
    {
        var (one, two) = (await _api.CreateSchoolAsync(), await _api.CreateSchoolAsync());
        var role = Id(await RoleAsync((await _api.SchoolAdminAsync(two)).Session, "دور", "sis.student.read"));
        const string system = "7a000000-0000-7000-8000-000000000002";
        await using var source = TenantDataSource.Create(host.CoreDb.AppConnection);
        foreach (var (sql, refused) in new[]
        {
            ($"INSERT INTO identity.role_permission (role_id, permission_code) VALUES ('{system}', 'sis.fees.manage')", true),
            ($"INSERT INTO identity.role_permission (role_id, permission_code) VALUES ('{role}', 'sis.fees.manage')", true),
            ($"DELETE FROM identity.role_permission WHERE role_id IN ('{system}', '{role}')", false),
            ("UPDATE identity.permission SET campus_scoped = true", true),
        })
        {
            await using var tx = await source.BeginAsync(new Platform.TenantId(one.TenantId));
            if (refused)
            {
                Assert.Equal("42501", (await Assert.ThrowsAsync<PostgresException>(() => tx.Command(sql).RunAsync(TestContext.Current.CancellationToken))).SqlState);
            }
            else
            {
                Assert.Equal(0, await tx.Command(sql).RunAsync(TestContext.Current.CancellationToken));
            }
        }
    }
}
