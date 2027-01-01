using System.Net;
using System.Text.Json;
using System.Text.RegularExpressions;
using ClosedXML.Excel;
using EduErp.Core.Audit;
using Npgsql;

namespace EduErp.Api.Tests;

/// <summary>البحث في سجل التدقيق: كل مدرسة ترى سجلها وحده، ومنه دخول فريقنا والمجموعة، والبحث نفسه سطر فيه.</summary>
public sealed partial class AuditSearchTests(ApiHost host)
{
    private const string Name = """{"ar":"طالب السجل"}""";
    private static readonly string[] Reviewer = ["core.audit.read", "core.users.read"];
    private static readonly string[] Services = ["core", "sis"];
    private readonly Flows _api = new(host);
    private static readonly string Period = $"from={DateTime.UtcNow.AddDays(-2):yyyy-MM-dd}&to={DateTime.UtcNow.AddDays(1):yyyy-MM-dd}";

    private Task<JsonElement> SearchAsync(Session who, string filter = "", string path = "/audit") => ReadAsync(who, $"{path}?{Period}{filter}");

    private async Task<JsonElement> ReadAsync(Session who, string url) => await Flows.ReadAsync(await Flows.GetAsync(_api.Core, url, who), HttpStatusCode.OK);

    private static List<string> Actions(JsonElement page) => [.. page.GetProperty("items").EnumerateArray().Select(i => i.GetProperty("action").GetString()!)];

    /// <summary>الجلسات تُكتب مع الدخول نفسه، وما جاء من إدارة الطلاب يصل بعد لحظة.</summary>
    private async Task<JsonElement> EventuallyAsync(Session who, string filter, int count)
    {
        for (var i = 0; ; i++)
        {
            var page = await SearchAsync(who, filter);
            if (page.GetProperty("items").GetArrayLength() >= count || i == 100)
            {
                return page;
            }

            await Task.Delay(100);
        }
    }

    [Fact]
    public async Task A_school_finds_who_opened_a_record_by_the_student_number_and_never_sees_another_school()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var nurse = await _api.StaffAsync(admin, "nurse");
        var number = "S-" + Random.Shared.Next(1_000_000, 9_999_999);
        var id = (await host.SisDb.QueryAsync($"""
            INSERT INTO student.student (tenant_id, profile_id, person_id, student_number, legal_name, birth_date, gender, nationality, id_type, id_number)
            VALUES ('{school.TenantId}', gen_random_uuid(), gen_random_uuid(), '{number}', '{Name}', '2018-01-01', 'male', 'EG', 'passport', '{number}') RETURNING id
            """, r => r.GetGuid(0))).Single();
        await Flows.ReadAsync(await Flows.PutAsync(_api.Sis, $"/students/{id}/health", new { allergies = "الفول السوداني" }, nurse), HttpStatusCode.OK);
        await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, $"/students/{id}/health", nurse), HttpStatusCode.OK);
        var file = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, $"/students/{id}", admin), HttpStatusCode.OK);
        await Flows.ReadAsync(await Flows.PutAsync(_api.Sis, $"/students/{id}", new
        {
            version = file.GetProperty("version").GetInt32(),
            legal_name = file.GetProperty("legal_name"),
            birth_date = "2018-01-02",
            gender = "male",
            nationality = "EG",
            id_type = "passport",
            id_number = number.Replace("-", "", StringComparison.Ordinal),
        }, admin), HttpStatusCode.OK);
        await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, $"/students/{Guid.NewGuid()}", admin), HttpStatusCode.NotFound);

        var changed = await EventuallyAsync(admin, $"&record={number}&category=admin", 1);
        Assert.Equal(["student.updated"], Actions(changed));
        Assert.Equal("تعديل بيانات طالب", changed.GetProperty("items")[0].GetProperty("action_name").GetProperty("ar").GetString());

        var page = await EventuallyAsync(admin, $"&record={number}&category=data_access", 3);
        Assert.Equal(["student.health.read", "student.health.write", "student.read"], Actions(page).Order());
        Assert.Equal(3, page.GetProperty("total").GetInt32());
        var line = page.GetProperty("items").EnumerateArray().Single(i => i.GetProperty("action").GetString() == "student.health.read");
        Assert.Equal("staff", line.GetProperty("actor").GetProperty("kind").GetString());
        Assert.NotEqual(JsonValueKind.Null, line.GetProperty("actor").GetProperty("name").ValueKind);
        Assert.Equal(number, line.GetProperty("resource").GetProperty("label").GetProperty("ar").GetString());
        Assert.Equal("الاطلاع على السجل الصحي", line.GetProperty("action_name").GetProperty("ar").GetString());

        var (_, other) = await _api.SchoolAdminAsync(await _api.CreateSchoolAsync());
        Assert.Empty(Actions(await SearchAsync(other, $"&record={id}")));
        Assert.DoesNotContain(await PeopleAsync(other), p => p == admin.Claim("pid") || p == nurse.Claim("pid"));

        // ومن الموظف: كل ما فعله، ومنه دخوله
        var person = nurse.Claim("sub");
        Assert.Contains("login.mfa_enrolled", Actions(await SearchAsync(admin, $"&person={person}")));
        Assert.All((await SearchAsync(admin, $"&person={person}&category=security")).GetProperty("items").EnumerateArray(), i => Assert.Equal("security", i.GetProperty("category").GetString()));
    }

    private async Task<List<string?>> PeopleAsync(Session who) =>
        [.. (await SearchAsync(who)).GetProperty("items").EnumerateArray().Select(i => i.GetProperty("actor").GetProperty("profile_id").GetString())];

    [Fact]
    public async Task Failed_sign_ins_of_its_staff_reach_the_school_and_our_team_is_named_as_the_platform()
    {
        var school = await _api.CreateSchoolAsync();
        var (email, admin) = await _api.SchoolAdminAsync(school);
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/password", new { login = email, password = "not-the-password" }), HttpStatusCode.BadRequest);
        var ops = await _api.OperatorAsync();
        await Flows.ReadAsync(await Flows.GetAsync(_api.Core, $"/ops/schools/{school.TenantId}/subscription", ops), HttpStatusCode.OK);

        var denied = await SearchAsync(admin, "&outcome=denied");
        Assert.Contains("login.password_failed", Actions(denied));
        var ours = (await SearchAsync(admin, "&by=platform")).GetProperty("items").EnumerateArray().ToList();
        var opened = Assert.Single(ours, i => i.GetProperty("action").GetString() == "ops.school_viewed");
        Assert.Equal("platform", opened.GetProperty("actor").GetProperty("kind").GetString());
        Assert.Equal(JsonValueKind.Null, opened.GetProperty("actor").GetProperty("name").ValueKind); // المدرسة تعرف أنه منا، لا اسمه

        // وفريقنا يبحث في سجلها باسم صاحبه، وبحثه يظهر للمدرسة
        var all = await SearchAsync(ops, $"&school={school.TenantId}&by=platform", "/ops/audit");
        Assert.NotEqual(JsonValueKind.Null, all.GetProperty("items")[0].GetProperty("actor").GetProperty("name").ValueKind);
        Assert.NotEqual(JsonValueKind.Null, all.GetProperty("items")[0].GetProperty("school").ValueKind);
        Assert.Contains("audit.searched", Actions(await SearchAsync(admin, "&by=platform")));
        await Flows.ReadAsync(await Flows.GetAsync(_api.Core, $"/ops/audit?{Period}", admin), HttpStatusCode.Forbidden);
    }

    [Fact]
    public async Task Only_a_whole_school_role_with_the_permission_reads_it_and_billing_lines_need_theirs()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        await Flows.ReadAsync(await Flows.GetAsync(_api.Core, $"/audit?{Period}", await _api.StaffAsync(admin, "registrar")), HttpStatusCode.Forbidden);

        var role = await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/roles",
            new { name = new { ar = "مراجع" }, permissions = Reviewer }, admin), HttpStatusCode.Created);
        var reviewer = await _api.StaffAsync(admin, role.GetProperty("code").GetString()!);
        Assert.Contains("subscription.contract_signed", Actions(await SearchAsync(admin, "&category=billing")));
        Assert.Empty(Actions(await SearchAsync(reviewer, "&category=billing")));
        Assert.Contains("user.invited", Actions(await SearchAsync(reviewer, "&category=admin")));
    }

    [Fact]
    public async Task Pages_follow_each_other_without_a_gap_and_the_export_has_the_same_rows()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        await using (var conn = new NpgsqlConnection(host.CoreDb.AdminConnection))
        {
            await conn.OpenAsync();
            // لحظة واحدة لأسطر كثيرة: الترتيب بالمعرّف معها
            await using var cmd = new NpgsqlCommand($"""
                INSERT INTO audit.event (product, category, action, outcome, acting_tenant_id, data_tenant_id, occurred_at, actor_person_id, actor_profile_id, resource_type, resource_label)
                SELECT 'sis', 'admin', 'results.approve', 'success', '{school.TenantId}', '{school.TenantId}', now() - (n / 40) * interval '1 minute', '{admin.Claim("sub")}', '{admin.Claim("pid")}',
                       'grade_sheet', CASE n WHEN 7 THEN '=HYPERLINK("http://x")' END FROM generate_series(1, 120) n
                """, conn);
            await cmd.ExecuteNonQueryAsync();
        }

        var ids = new List<string>();
        for (string? after = null; ;)
        {
            var page = await SearchAsync(admin, "&category=admin&record=" + (after is null ? "" : "&after=" + after));
            Assert.Equal(after is null, page.GetProperty("total").ValueKind != JsonValueKind.Null);
            ids.AddRange(page.GetProperty("items").EnumerateArray().Where(i => i.GetProperty("action").GetString() == "results.approve").Select(i => i.GetProperty("id").GetString()!));
            after = page.GetProperty("next").GetString();
            if (after is null)
            {
                break;
            }
        }

        Assert.Equal(120, ids.Count);
        Assert.Equal(120, ids.Distinct().Count());

        using var response = await Flows.GetAsync(_api.Core, $"/audit/export?{Period}&category=admin&locale=ar", admin);
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        using var book = new XLWorkbook(await response.Content.ReadAsStreamAsync());
        var sheet = book.Worksheets.Single();
        Assert.True(sheet.RightToLeft);
        var approved = sheet.RowsUsed().Where(r => r.Cell(4).GetString() == "اعتماد كشف درجات").ToList();
        Assert.Equal(120, approved.Count);
        var odd = Assert.Single(approved, r => r.Cell(6).GetString().Contains("HYPERLINK", StringComparison.Ordinal));
        Assert.False(odd.Cell(6).HasFormula);
        Assert.Contains("audit.exported", Actions(await SearchAsync(admin, "&category=data_access")));
    }

    [Fact]
    public async Task A_period_longer_than_a_year_or_an_unknown_cursor_is_refused()
    {
        var (_, admin) = await _api.SchoolAdminAsync(await _api.CreateSchoolAsync());
        await Flows.ReadAsync(await Flows.GetAsync(_api.Core, "/audit?from=2025-01-01&to=2026-12-31", admin), HttpStatusCode.BadRequest);
        await Flows.ReadAsync(await Flows.GetAsync(_api.Core, $"/audit?{Period}&after=x_y", admin), HttpStatusCode.BadRequest);
        await Flows.ReadAsync(await Flows.GetAsync(_api.Core, "/audit/export?from=2025-01-01&to=2026-12-31", admin), HttpStatusCode.BadRequest);
    }

    [Fact]
    public async Task The_table_itself_hides_other_schools_from_the_app_and_its_months_are_closed()
    {
        await using var conn = new NpgsqlConnection(host.CoreDb.AppConnection);
        await conn.OpenAsync();
        await using (var none = new NpgsqlCommand("SELECT count(*) FROM audit.event", conn))
        {
            Assert.Equal(0L, await none.ExecuteScalarAsync()); // بلا مدرسة: لا سطر
        }

        await using var month = new NpgsqlCommand("SELECT count(*) FROM audit.event_2027_01", conn);
        Assert.Equal("42501", (await Assert.ThrowsAsync<PostgresException>(() => month.ExecuteScalarAsync())).SqlState);
    }

    [Fact]
    public async Task Months_ahead_are_ready_and_a_month_older_than_three_years_goes_whole()
    {
        await using var conn = new NpgsqlConnection(host.CoreDb.AdminConnection);
        await conn.OpenAsync();
        await using var tx = await conn.BeginTransactionAsync(); // يُتراجع عنه: قاعدة الاختبارات مشتركة
        async Task<List<string>> RunAsync(string sql)
        {
            await using var cmd = new NpgsqlCommand(sql, conn, tx);
            await using var reader = await cmd.ExecuteReaderAsync();
            var list = new List<string>();
            while (await reader.ReadAsync())
            {
                list.Add(reader.GetString(0));
            }

            return list;
        }

        await RunAsync("""
            DO $$ DECLARE m date := date_trunc('month', now())::date; BEGIN
                EXECUTE format('CREATE TABLE audit.%I PARTITION OF audit.event FOR VALUES FROM (%L) TO (%L)', 'event_' || to_char(m - interval '37 months', 'YYYY_MM'), m - interval '37 months', m - interval '36 months');
                EXECUTE format('CREATE TABLE audit.%I PARTITION OF audit.event FOR VALUES FROM (%L) TO (%L)', 'event_' || to_char(m - interval '36 months', 'YYYY_MM'), m - interval '36 months', m - interval '35 months');
            END $$; SELECT 'x' WHERE false
            """);
        var changes = await RunAsync("SELECT change || ' ' || partition_name FROM audit.maintain((now() AT TIME ZONE 'UTC')::date)");
        var dropped = Assert.Single(changes, c => c.StartsWith("dropped", StringComparison.Ordinal));
        Assert.EndsWith(DateTime.UtcNow.AddMonths(-37).ToString("yyyy_MM", System.Globalization.CultureInfo.InvariantCulture), dropped, StringComparison.Ordinal);
        await tx.RollbackAsync();

        await using var early = new NpgsqlCommand("SELECT * FROM audit.maintain((now() + interval '3 days')::date)", conn);
        await Assert.ThrowsAsync<PostgresException>(() => early.ExecuteReaderAsync());
    }

    [GeneratedRegex("""(?:AuditTrail\.Record(?:System)?Async|new AuditEntry|AuditAsync|Audit)\((?<args>.*?)\);""", RegexOptions.Singleline)]
    private static partial Regex Calls();

    [GeneratedRegex("""\bstring action = [^;]*;|\bvar action = [^;]*;|, "(?:grant|[a-z_.]+)"\s*,\s*ct\)""")]
    private static partial Regex Assigned();

    [GeneratedRegex("\"(?<code>[a-z_]+(?:\\.[a-z_]+)+)\"")]
    private static partial Regex Codes();

    /// <summary>كل رمز فعل في كود الخدمتين له اسم يقرؤه الناس. فعل جديد بلا اسم يفشل هنا، لا يظهر رمزًا لمديرة مدرسة.</summary>
    [Fact]
    public void Every_audited_action_has_a_name_people_read()
    {
        var root = AppContext.BaseDirectory;
        while (!File.Exists(Path.Combine(root, "edu-erp.slnx")))
        {
            root = Path.GetDirectoryName(root)!;
        }

        var found = new HashSet<string>();
        foreach (var file in Services.SelectMany(s => Directory.EnumerateFiles(Path.Combine(root, "services", s, "src"), "*.cs", SearchOption.AllDirectories)).Where(f => !f.Contains("/obj/", StringComparison.Ordinal)))
        {
            var text = File.ReadAllText(file);
            if (!text.Contains("AuditTrail.Record", StringComparison.Ordinal) && !text.Contains("new AuditEntry(", StringComparison.Ordinal))
            {
                continue;
            }

            foreach (var part in Calls().Matches(text).Select(m => m.Groups["args"].Value).Concat(Assigned().Matches(text).Select(m => m.Value)))
            {
                found.UnionWith(Codes().Matches(part).Select(m => m.Groups["code"].Value));
            }
        }

        // إذن، وقوالب رسائل تُمرَّر بجوار اسم الفعل
        string[] notActions = ["core.billing.read", "privacy.corrected", "privacy.ready", "privacy.refused"];
        Assert.True(found.Count > 100, $"{found.Count}");
        Assert.Empty(found.Where(c => !AuditNames.Knows(c) && !AuditNames.KnowsResource(c)).Except(notActions).Order());
    }
}
