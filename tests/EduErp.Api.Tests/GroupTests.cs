using System.Net;
using System.Text.Json;
using System.Text.RegularExpressions;
using EduErp.Platform.Data;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.DependencyInjection;
using Npgsql;

namespace EduErp.Api.Tests;

/// <summary>
/// المجموعة: مدارسها تُربط وتُفك من لوحتنا، وترى مجاميعها، ولا تفتح تفاصيل مدرسة إلا بموافقتها، وكل ما فتحته مكتوب للمدرسة.
/// </summary>
public sealed partial class GroupTests(ApiHost host)
{
    private readonly Flows _api = new(host);

    [GeneratedRegex(@"\{([a-zA-Z]+)(:[a-z]+)?\}")]
    private static partial Regex Placeholder();

    private static async Task<JsonElement> ReadAsync(Task<HttpResponseMessage> response, HttpStatusCode status = HttpStatusCode.OK) => await Flows.ReadAsync(await response, status);

    private static async Task<string> RefusedAsync(Task<HttpResponseMessage> response, HttpStatusCode status = HttpStatusCode.Conflict) => (await ReadAsync(response, status)).GetProperty("code").GetString()!;

    private static object Named(string name, params string[] permissions) => new { name = new { ar = name }, permissions };

    private static object Changed(int version, string name, params string[] permissions) => new { name = new { ar = name }, permissions, version };

    private Task<HttpResponseMessage> InSchoolAsync(string path, Guid school, Session who, HttpMethod? method = null)
    {
        var request = new HttpRequestMessage(method ?? HttpMethod.Get, path);
        request.Headers.Authorization = new("Bearer", who.AccessToken);
        request.Headers.Add("X-School", school.ToString());
        return _api.Sis.SendAsync(request, TestContext.Current.CancellationToken);
    }

    private async Task<JsonElement> SharingAsync(Session admin, bool details, bool family = false)
    {
        var version = (await ReadAsync(Flows.GetAsync(_api.Core, "/school-group", admin))).GetProperty("group").GetProperty("version").GetInt32();
        return await ReadAsync(Flows.PutAsync(_api.Core, "/school-group/sharing", new { details, family_index = family, version }, admin));
    }

    private async Task<Guid> StudentAsync(Session admin, Guid grade, string name)
    {
        var created = await ReadAsync(Flows.PostAsync(_api.Sis, "/students", new
        {
            legal_name = new { ar = name },
            birth_date = "2016-03-14",
            gender = "female",
            nationality = "SA",
            id_type = "national_id",
            id_number = RegistrationTests.ValidId(),
            grade_id = grade,
            guardians = new[] { new { name = new { ar = "ولي الأمر" }, phone = Flows.UniquePhone(), relationship = "father", is_financially_responsible = true, is_authorized_pickup = true, is_primary_contact = true } },
        }, admin), HttpStatusCode.Created);
        return created.GetProperty("id").GetGuid();
    }

    [Fact]
    public async Task A_school_joins_decides_what_the_group_sees_and_leaves()
    {
        var op = await _api.OperatorAsync();
        var (school, other) = (await _api.CreateSchoolAsync(), await _api.CreateSchoolAsync());
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var (_, grades) = await Academy.OpenYearAsync(_api, admin, "2026-2027");
        var student = await StudentAsync(admin, grades["G5"], "ليان صالح");
        var group = await _api.CreateGroupAsync();
        var (_, manager) = await _api.GroupAdminAsync(group);

        // الربط: بوثيقة، ومدرسة واحدة لمجموعة واحدة
        await ReadAsync(Flows.PostAsync(_api.Core, $"/ops/groups/{group}/schools", new { school_tenant_id = school.TenantId, link_type = "owned" }, op), HttpStatusCode.BadRequest);
        Assert.Equal("school_unknown", await RefusedAsync(Flows.PostAsync(_api.Core, $"/ops/groups/{group}/schools", new { school_tenant_id = group, link_type = "owned", document_ref = "x" }, op), HttpStatusCode.NotFound));
        Assert.Equal("group_unknown", await RefusedAsync(Flows.PostAsync(_api.Core, $"/ops/groups/{school.TenantId}/schools", new { school_tenant_id = other.TenantId, link_type = "owned", document_ref = "x" }, op), HttpStatusCode.NotFound));
        await _api.LinkAsync(group, school);
        await _api.LinkAsync(group, other);
        Assert.Equal("school_in_group", await RefusedAsync(Flows.PostAsync(_api.Core, $"/ops/groups/{await _api.CreateGroupAsync()}/schools", new { school_tenant_id = school.TenantId, link_type = "owned", document_ref = "x" }, op)));
        await ReadAsync(Flows.PostAsync(_api.Core, "/ops/groups", new { name = new { ar = "x" }, short_code = "abc" }, admin), HttpStatusCode.Forbidden);

        var mine = await ReadAsync(Flows.GetAsync(_api.Core, "/group", manager));
        Assert.Equal(2, mine.GetProperty("schools").GetArrayLength());
        Assert.All(mine.GetProperty("schools").EnumerateArray(), s => Assert.False(s.GetProperty("detailed").GetBoolean()));
        Assert.All(mine.GetProperty("schools").EnumerateArray(), s => Assert.Equal(0, s.GetProperty("features").GetArrayLength()));

        // الأصل: لا تفاصيل. والمدرسة وحدها تفتحها
        await RegistrationTests.EventuallyAsync(() => host.SisDb.ScalarAsync($"SELECT count(*) FROM ref.group_link WHERE group_tenant_id = '{group}'"), n => n == 2);
        Assert.Equal("details_not_shared", await RefusedAsync(InSchoolAsync("/students", school.TenantId, manager), HttpStatusCode.Forbidden));
        await ReadAsync(Flows.PutAsync(_api.Core, "/school-group/sharing", new { details = true, family_index = false, version = 1 }, manager), HttpStatusCode.Forbidden);
        await ReadAsync(Flows.PutAsync(_api.Core, "/school-group/sharing", new { details = true, family_index = false, version = 1 }, await _api.StaffAsync(admin, "registrar")), HttpStatusCode.Forbidden);
        Assert.Equal("stale_version", await RefusedAsync(Flows.PutAsync(_api.Core, "/school-group/sharing", new { details = true, family_index = false, version = 9 }, admin)));
        var shared = await SharingAsync(admin, true);
        Assert.True(shared.GetProperty("group").GetProperty("details").GetBoolean());
        var seen = (await ReadAsync(Flows.GetAsync(_api.Core, "/group", manager))).GetProperty("schools").EnumerateArray().Single(s => s.GetProperty("detailed").GetBoolean());
        Assert.Contains(seen.GetProperty("features").EnumerateArray(), f => f.GetString() == "sis.students");
        Assert.Equal(JsonValueKind.String, shared.GetProperty("group").GetProperty("details_approved_at").ValueKind);

        using (var opened = await RegistrationTests.EventuallyAsync(() => InSchoolAsync($"/students/{student}", school.TenantId, manager), r => r.StatusCode != HttpStatusCode.Forbidden))
        {
            Assert.Contains("ليان", JsonDocument.Parse(await opened.Content.ReadAsStringAsync(TestContext.Current.CancellationToken)).RootElement.GetProperty("legal_name").GetProperty("ar").GetString(), StringComparison.Ordinal);
        }

        // القراءة وحدها، ومن المدارس الموافقة وحدها، ولمن له الإذن وحده
        Assert.Equal("group_reads_only", await RefusedAsync(InSchoolAsync("/students", school.TenantId, manager, HttpMethod.Post), HttpStatusCode.Forbidden));
        Assert.Equal("details_not_shared", await RefusedAsync(InSchoolAsync("/students", other.TenantId, manager), HttpStatusCode.Forbidden));
        Assert.Equal("school_unknown", await RefusedAsync(InSchoolAsync("/students", (await _api.CreateSchoolAsync(null)).TenantId, manager), HttpStatusCode.NotFound));
        Assert.Equal("permission_denied", await RefusedAsync(InSchoolAsync("/students", school.TenantId, admin), HttpStatusCode.Forbidden));
        Assert.Equal("permission_denied", await RefusedAsync(InSchoolAsync("/students", school.TenantId, await _api.StaffAsync(manager, "group_viewer", kind: "group_staff")), HttpStatusCode.Forbidden));
        await ReadAsync(Flows.GetAsync(_api.Sis, "/students", manager), HttpStatusCode.Forbidden); // بلا ترويسة: مستأجر المجموعة لا طلاب فيه ولا إذن

        // سجل المدرسة: من فتح، وماذا، ومتى، وما رُفض. ومن خارج المدرسة وحده
        var log = await RegistrationTests.EventuallyAsync(() => ReadAsync(Flows.GetAsync(_api.Core, "/school-group/access", admin)), l => l.EnumerateArray().Any(a => a.GetProperty("outcome").GetString() == "success"));
        var entry = log.EnumerateArray().First(a => a.GetProperty("outcome").GetString() == "success");
        Assert.Equal(("students", student.ToString(), "مدير المجموعة"), (entry.GetProperty("area").GetString(), entry.GetProperty("resource_id").GetString(), entry.GetProperty("employee").GetProperty("ar").GetString()));
        Assert.Contains(log.EnumerateArray(), a => a.GetProperty("outcome").GetString() == "denied");

        // سحب الموافقة، ثم المغادرة: ما عند المدرسة لا يتغير، والمجموعة لا ترى شيئًا
        await SharingAsync(admin, false);
        await RegistrationTests.EventuallyAsync(() => InSchoolAsync("/students", school.TenantId, manager), r => r.StatusCode == HttpStatusCode.Forbidden);
        await SharingAsync(admin, true);
        await ReadAsync(Flows.PostAsync(_api.Core, $"/ops/groups/{group}/schools/{school.TenantId}/end", new { document_ref = "خطاب 7", short_code = "wrong" }, op), HttpStatusCode.BadRequest);
        var after = await ReadAsync(Flows.PostAsync(_api.Core, $"/ops/groups/{group}/schools/{school.TenantId}/end", new { document_ref = "خطاب 7", short_code = school.ShortCode }, op));
        Assert.Equal([null, "خطاب 7"], after.GetProperty("schools").EnumerateArray().Select(s => s.GetProperty("end_document_ref").GetString()));
        Assert.Equal("school_unknown", (await RegistrationTests.EventuallyAsync(async () => JsonDocument.Parse(await (await InSchoolAsync("/students", school.TenantId, manager)).Content.ReadAsStringAsync(TestContext.Current.CancellationToken)).RootElement.TryGetProperty("code", out var code) ? code.GetString() : null, c => c == "school_unknown")));
        Assert.Equal(1, (await ReadAsync(Flows.GetAsync(_api.Core, "/group", manager))).GetProperty("schools").GetArrayLength());
        Assert.Equal(JsonValueKind.Null, (await ReadAsync(Flows.GetAsync(_api.Core, "/school-group", admin))).GetProperty("group").ValueKind);
        Assert.Equal(1, (await ReadAsync(Flows.GetAsync(_api.Sis, "/students", admin))).GetProperty("items").GetArrayLength());
        Assert.NotEqual(0, (await ReadAsync(Flows.GetAsync(_api.Core, "/school-group/access", admin))).GetArrayLength()); // وسجل ما فُتح باقٍ لها
        await _api.LinkAsync(group, school); // وتعود في يومها، وبلا ما كانت تشاركه
        Assert.False((await ReadAsync(Flows.GetAsync(_api.Core, "/school-group", admin))).GetProperty("group").GetProperty("details").GetBoolean());
    }

    /// <summary>كل نقطة قراءة في الخدمة، ومنها ما سيُكتب بعد: ما ليس للمجموعة مغلق، وكل ما طُلب مكتوب.</summary>
    [Fact]
    public async Task Every_read_endpoint_is_closed_or_written_down()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        await Academy.OpenYearAsync(_api, admin, "2026-2027");
        var group = await _api.CreateGroupAsync();
        var (_, manager) = await _api.GroupAdminAsync(group);
        await _api.LinkAsync(group, school);
        await SharingAsync(admin, true);
        await RegistrationTests.EventuallyAsync(() => InSchoolAsync("/students", school.TenantId, manager), r => r.IsSuccessStatusCode);

        var closed = new List<string>();
        var open = new List<string>();
        foreach (var endpoint in host.Sis.Services.GetRequiredService<EndpointDataSource>().Endpoints.OfType<RouteEndpoint>().Where(e => e.Metadata.GetMetadata<IHttpMethodMetadata>()?.HttpMethods.Contains("GET") == true))
        {
            var path = "/" + endpoint.RoutePattern.RawText!.TrimStart('/');
            using var response = await InSchoolAsync(Placeholder().Replace(path, _ => Guid.NewGuid().ToString()), school.TenantId, manager);
            Assert.True((int)response.StatusCode < 500, $"{path}: {(int)response.StatusCode}");
            var text = await response.Content.ReadAsStringAsync(TestContext.Current.CancellationToken);
            (response.StatusCode == HttpStatusCode.Forbidden && text.Contains("not_for_group", StringComparison.Ordinal) ? closed : open).Add(path);
        }

        Assert.Contains("/students", open);
        Assert.Contains("/students/{studentId:guid}/health", closed);
        Assert.All(open, p => Assert.DoesNotMatch("/health|^/(messages|admissions|documents|export|start|my|student|pay|public|files)(/|$)", p));
        await RegistrationTests.EventuallyAsync(() => host.CoreDb.ScalarAsync($"SELECT count(*) FROM audit.event WHERE data_tenant_id = '{school.TenantId}' AND acting_tenant_id = '{group}' AND action = 'group.viewed'"), n => n >= open.Count + closed.Count);
        // السجل يصل بحدث، فآخر رفض قد يتأخر عن آخر قراءة. ولا ينقص منه واحد
        var refused = await RegistrationTests.EventuallyAsync(() => host.CoreDb.ScalarAsync($"SELECT count(*) FROM audit.event WHERE data_tenant_id = '{school.TenantId}' AND acting_tenant_id = '{group}' AND outcome = 'denied'"), n => n >= closed.Count);
        Assert.InRange(refused, closed.Count, closed.Count + 20);
    }

    [Fact]
    public async Task Role_templates_follow_the_group_until_the_school_changes_them()
    {
        var (one, two) = (await _api.CreateSchoolAsync(), await _api.CreateSchoolAsync());
        var (_, first) = await _api.SchoolAdminAsync(one);
        var (_, second) = await _api.SchoolAdminAsync(two);
        var group = await _api.CreateGroupAsync();
        var (_, manager) = await _api.GroupAdminAsync(group);
        await _api.LinkAsync(group, one);

        async Task<JsonElement?> CopyAsync(Session admin, string name) =>
            (await ReadAsync(Flows.GetAsync(_api.Core, "/roles", admin))).EnumerateArray().Cast<JsonElement?>().FirstOrDefault(r => r!.Value.GetProperty("name").GetProperty("ar").GetString() == name);

        // في القالب عمل المدرسة وحده، والصحة منه: يسنده مسؤول المدرسة لمن تختاره
        await ReadAsync(Flows.PostAsync(_api.Core, "/group/role-templates", Named("مدير", "core.users.read"), manager), HttpStatusCode.BadRequest);
        var made = await ReadAsync(Flows.PostAsync(_api.Core, "/group/role-templates", Named("منسقة صحية", "sis.health.write"), manager), HttpStatusCode.Created);
        var template = made.GetProperty("templates")[0].GetProperty("id").GetGuid();
        var copy = (await CopyAsync(first, "منسقة صحية"))!.Value;
        Assert.Equal(("group", true, 3), (copy.GetProperty("origin").GetString(), copy.GetProperty("assignable").GetBoolean(), copy.GetProperty("permissions").GetArrayLength()));
        Assert.Null(await CopyAsync(second, "منسقة صحية"));
        await _api.LinkAsync(group, two); // المنضمة تصلها القوالب القائمة
        Assert.NotNull(await CopyAsync(second, "منسقة صحية"));
        var nurse = await _api.StaffAsync(first, copy.GetProperty("code").GetString()!, one.CampusA);
        Assert.Contains($"sis.health.write@{one.CampusA}", nurse.ClaimList("perm"));

        // المدرسة الثانية تعدّل نسختها فلا تتبع، والأولى تتبع
        var own = (await CopyAsync(second, "منسقة صحية"))!.Value;
        await ReadAsync(Flows.PutAsync(_api.Core, $"/roles/{own.GetProperty("id").GetGuid()}", Changed(own.GetProperty("version").GetInt32(), "ممرضتنا", "sis.health.read"), second));
        var changed = await ReadAsync(Flows.PutAsync(_api.Core, $"/group/role-templates/{template}", Changed(1, "منسقة الصحة", "sis.health.read"), manager));
        Assert.Equal((1, 1), (changed.GetProperty("templates")[0].GetProperty("following").GetInt32(), changed.GetProperty("templates")[0].GetProperty("detached").GetInt32()));
        Assert.Equal(2, (await CopyAsync(first, "منسقة الصحة"))!.Value.GetProperty("permissions").GetArrayLength());
        Assert.True((await CopyAsync(second, "ممرضتنا"))!.Value.GetProperty("detached").GetBoolean());

        // تغادر الأولى: دورها لها، ولا يتغير بعدها
        await _api.UnlinkAsync(group, one);
        await ReadAsync(Flows.PutAsync(_api.Core, $"/group/role-templates/{template}", Changed(2, "دور جديد", "sis.student.read"), manager));
        Assert.Equal((true, 1), ((await CopyAsync(first, "منسقة الصحة"))!.Value.GetProperty("detached").GetBoolean(), (await CopyAsync(first, "منسقة الصحة"))!.Value.GetProperty("members").GetInt32()));

        // حذف القالب: من لا يحمله أحد يذهب، ولا تفتح مدرسة قوالب
        await _api.LinkAsync(group, await _api.CreateSchoolAsync(null));
        Assert.Equal(0, (await ReadAsync(DeleteAsync($"/group/role-templates/{template}", manager))).GetProperty("templates").GetArrayLength());
        Assert.NotNull(await CopyAsync(second, "ممرضتنا"));
        await ReadAsync(Flows.GetAsync(_api.Core, "/group/role-templates", first), HttpStatusCode.Forbidden);
        Assert.Equal(0L, await host.CoreDb.ScalarAsync($"SELECT count(*) FROM identity.role_permission rp JOIN identity.role r ON r.id = rp.role_id JOIN identity.permission p ON p.code = rp.permission_code WHERE (r.is_template OR r.template_role_id IS NOT NULL) AND p.product <> 'sis'"));
    }

    private Task<HttpResponseMessage> DeleteAsync(string path, Session who) => Flows.DeleteAsync(_api.Core, path, who);

    [Fact]
    public async Task Group_staff_work_in_the_group_alone()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var group = await _api.CreateGroupAsync();
        var (_, manager) = await _api.GroupAdminAsync(group);
        Assert.Equal("group_staff", manager.Claim("pkd"));

        object Invite(string role, string? kind = null) => new { email = $"x-{Guid.NewGuid():N}@example.test", display_name = new { ar = "موظف" }, role, kind };
        await ReadAsync(Flows.PostAsync(_api.Core, "/staff/invitations", Invite("group_supervisor"), manager), HttpStatusCode.Created);
        await ReadAsync(Flows.PostAsync(_api.Core, "/staff/invitations", Invite("registrar"), manager), HttpStatusCode.BadRequest);
        await ReadAsync(Flows.PostAsync(_api.Core, "/staff/invitations", Invite("registrar", "staff"), manager), HttpStatusCode.BadRequest);
        await ReadAsync(Flows.PostAsync(_api.Core, "/staff/invitations", Invite("group_admin", "group_staff"), admin), HttpStatusCode.BadRequest);
        Assert.Equal(["group_accountant", "group_admin", "group_supervisor", "group_viewer"], (await ReadAsync(Flows.GetAsync(_api.Core, "/roles", manager))).EnumerateArray().Select(r => r.GetProperty("code").GetString()).Order(StringComparer.Ordinal));
        Assert.Equal(2, (await ReadAsync(Flows.GetAsync(_api.Core, "/staff", manager))).GetArrayLength());

        // مدير المجموعة الوحيد باقٍ، ومن انتهى عمله لا يجدد دخوله
        var second = await _api.StaffAsync(manager, "group_admin", kind: "group_staff");
        Assert.Equal(HttpStatusCode.NoContent, (await Flows.PostAsync(_api.Core, $"/staff/{manager.Claim("pid")}/end", new { }, second)).StatusCode);
        await ReadAsync(_api.TokenAsync(("grant_type", "refresh_token"), ("client_id", "staff-portal"), ("refresh_token", manager.RefreshToken!)), HttpStatusCode.BadRequest);
        await ReadAsync(Flows.GetAsync(_api.Core, "/ops/groups", second), HttpStatusCode.Forbidden);
        await ReadAsync(Flows.PostAsync(_api.Core, $"/ops/groups/{school.TenantId}/admins", Invite("group_admin"), await _api.OperatorAsync()), HttpStatusCode.NotFound);
        await ReadAsync(Flows.PostAsync(_api.Core, $"/ops/schools/{group}/admins", Invite("school_admin"), await _api.OperatorAsync()), HttpStatusCode.NotFound);
    }

    /// <summary>القاعدة نفسها: رابط لا يراه غير طرفيه، ولا تصنعه المدرسة ولا المجموعة، والمجموعة لا تفتح لنفسها.</summary>
    [Fact]
    public async Task The_database_keeps_links_to_their_two_sides()
    {
        var (school, stranger, group) = (await _api.CreateSchoolAsync(null), await _api.CreateSchoolAsync(null), await _api.CreateGroupAsync());
        await _api.LinkAsync(group, school);
        await RegistrationTests.EventuallyAsync(() => host.SisDb.ScalarAsync($"SELECT count(*) FROM ref.group_link WHERE group_tenant_id = '{group}'"), n => n == 1);
        foreach (var (database, link) in new[] { (host.CoreDb, "org.v_group_school"), (host.SisDb, "ref.group_link") })
        {
            await using var source = TenantDataSource.Create(database.AppConnection);
            foreach (var (tenant, seen) in new[] { (school.TenantId, 1), (group, 1), (stranger.TenantId, 0) })
            {
                await using var tx = await source.BeginAsync(new Platform.TenantId(tenant));
                Assert.Equal(seen, (await tx.Command($"SELECT 1 FROM {link} WHERE group_tenant_id = $1", group).ListAsync(_ => true, TestContext.Current.CancellationToken)).Count);
                var open = database == host.CoreDb ? "UPDATE org.group_school_link SET student_data_visibility = 'detailed', approved_by_school_at = now()" : "UPDATE ref.group_link SET student_data_visibility = 'detailed'";
                if (tenant == group && database == host.SisDb)
                {
                    Assert.Equal("42501", (await Assert.ThrowsAsync<PostgresException>(() => tx.Command(open).RunAsync(TestContext.Current.CancellationToken))).SqlState);
                }
                else
                {
                    Assert.Equal(tenant == school.TenantId ? 1 : 0, await tx.Command(open).RunAsync(TestContext.Current.CancellationToken));
                }
            }
        }

        await using var core = TenantDataSource.Create(host.CoreDb.AppConnection);
        await using var mine = await core.BeginAsync(new Platform.TenantId(group));
        Assert.Equal("42501", (await Assert.ThrowsAsync<PostgresException>(() => mine.Command("DELETE FROM org.group_school_link").RunAsync(TestContext.Current.CancellationToken))).SqlState);
    }

    [Fact]
    public async Task An_operator_invites_another_and_the_team_is_never_empty()
    {
        var op = await _api.OperatorAsync();
        var email = Flows.UniqueEmail("ops");
        await ReadAsync(Flows.PostAsync(_api.Core, "/ops/operators", new { email = "not an email", name = new { ar = "س" } }, op), HttpStatusCode.BadRequest);
        var invited = await ReadAsync(Flows.PostAsync(_api.Core, "/ops/operators", new { email, name = new { ar = "زميلة", en = "Colleague" } }, op), HttpStatusCode.Created);
        var row = invited.EnumerateArray().Single(o => o.GetProperty("email").GetString() == email);
        Assert.Equal("invited", row.GetProperty("status").GetString());

        // إعادة الدعوة تلغي الرابط الأول، والصلاحية بالقبول وبتطبيق المصادقة
        var old = _api.LastToken(email);
        await ReadAsync(Flows.PostAsync(_api.Core, "/ops/operators", new { email, name = new { ar = "زميلة" } }, op), HttpStatusCode.Created);
        await ReadAsync(Flows.PostAsync(_api.Core, "/auth/invitations/accept", new { token = old, password = "operator-password-2" }), HttpStatusCode.BadRequest);
        await _api.AcceptAsync(_api.LastToken(email), "operator-password-2");
        var second = await _api.PasswordLoginAsync(email, "operator-password-2", "ops-console");
        var team = await ReadAsync(Flows.GetAsync(_api.Core, "/ops/operators", second));
        Assert.Equal("active", team.EnumerateArray().Single(o => o.GetProperty("email").GetString() == email).GetProperty("status").GetString());
        Assert.Equal("already_member", await RefusedAsync(Flows.PostAsync(_api.Core, "/ops/operators", new { email, name = new { ar = "زميلة" } }, op)));

        // لا يوقف أحد نفسه، ومن أُوقف لا يجدد دخوله
        Assert.Equal("own_roles", await RefusedAsync(Flows.PostAsync(_api.Core, $"/ops/operators/{second.Claim("sub")}/revoke", new { }, second)));
        await ReadAsync(Flows.PostAsync(_api.Core, $"/ops/operators/{second.Claim("sub")}/revoke", new { }, op));
        await ReadAsync(_api.TokenAsync(("grant_type", "refresh_token"), ("client_id", "ops-console"), ("refresh_token", second.RefreshToken!)), HttpStatusCode.BadRequest);
        Assert.Equal(HttpStatusCode.Forbidden, (await Flows.PostAsync(_api.Core, $"/ops/operators/{op.Claim("sub")}/revoke", new { }, second)).StatusCode); // رمزه الجاري لا يوقف من أوقفه
        await ReadAsync(Flows.GetAsync(_api.Core, "/ops/operators", (await _api.SchoolAdminAsync(await _api.CreateSchoolAsync(null))).Session), HttpStatusCode.Forbidden);
    }
}
