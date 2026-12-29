using System.Globalization;
using System.Net;
using System.Text.Json;

namespace EduErp.Api.Tests;

/// <summary>نقل طالب بين مدرستين من مجموعة: يخرج من الأولى ويُسجَّل في الثانية معًا، بالأشخاص أنفسهم، وبلا شيء من درجاته ولا حسابه.</summary>
public sealed class StudentMoveTests(ApiHost host) : FeeTestBase(host)
{
    private static string Day(DateOnly d) => d.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);

    private Task<HttpResponseMessage> PostAsync(string url, object body, Session who) => Flows.PostAsync(Api.Sis, url, body, who);

    private async Task<JsonElement> OkAsync(string url, object body, Session who, HttpStatusCode status = HttpStatusCode.OK) => await Flows.ReadAsync(await PostAsync(url, body, who), status);

    private async Task<Setup> SchoolAsync() => await SetupAsync(startsOn: Day(RiyadhToday.AddDays(-100)), endsOn: Day(RiyadhToday.AddDays(200)));

    private async Task<Guid> GroupAsync(params Setup[] schools)
    {
        var group = await Api.CreateGroupAsync();
        foreach (var s in schools)
        {
            await Api.LinkAsync(group, s.School);
        }

        await RegistrationTests.EventuallyAsync(() => Host.SisDb.ScalarAsync($"SELECT count(*) FROM ref.group_link WHERE group_tenant_id = '{group}' AND valid_to IS NULL"), n => n == schools.Length);
        return group;
    }

    private async Task<Guid> GuardianOfAsync(Setup s, Guid student) =>
        (await GetAsync($"/students/{student}", s.Admin)).GetProperty("guardians").EnumerateArray().First(g => g.GetProperty("is_primary_contact").GetBoolean()).GetProperty("profile_id").GetGuid();

    private async Task<Guid> RequestAsync(Setup from, Guid student, Setup to, string? policy = null) =>
        (await OkAsync($"/students/{student}/move", new { school_id = to.School.TenantId, guardian_profile_id = await GuardianOfAsync(from, student), fee_policy = policy, note = "انتقلت الأسرة إلى جدة" }, from.Admin, HttpStatusCode.Created)).GetProperty("id").GetGuid();

    private Task<JsonElement> MovesAsync(Setup s) => GetAsync("/student-moves", s.Admin);

    private Task<long> CountAsync(string sql) => Host.SisDb.ScalarAsync($"SELECT count(*) FROM {sql}");

    [Fact]
    public async Task A_student_moves_between_two_schools_of_a_group_in_one_step()
    {
        var (a, b, c) = (await SchoolAsync(), await SchoolAsync(), await SchoolAsync());
        var outsider = await SchoolAsync();
        var phone = Flows.UniquePhone();
        var student = await StudentAsync(a, "سارة القحطاني", "G5", Father(phone), enrolledOn: Day(RiyadhToday.AddDays(-80)));
        var stays = await StudentAsync(a, "ريم القحطاني", "G7", Father(phone));
        await IssueAsync(a, First);
        var session = await Api.GuardianSignInAsync(phone);
        await GroupAsync(a, b, c);
        var guardian = await GuardianOfAsync(a, student);

        // إلى مدرسة من المجموعة وحدها، وبطلب من ولي أمره، ولا طلبان معًا
        var moves = await MovesAsync(a);
        Assert.Equal(new[] { b.School.TenantId, c.School.TenantId }.Order(), moves.GetProperty("schools").EnumerateArray().Select(s => s.GetProperty("id").GetGuid()).Order());
        Assert.Equal("not_in_group", await RefusedAsync(await PostAsync($"/students/{student}/move", new { school_id = outsider.School.TenantId, guardian_profile_id = guardian }, a.Admin)));
        await OkAsync($"/students/{student}/move", new { school_id = b.School.TenantId, guardian_profile_id = Guid.NewGuid() }, a.Admin, HttpStatusCode.BadRequest);
        await OkAsync($"/students/{student}/move", new { school_id = b.School.TenantId }, a.Admin, HttpStatusCode.BadRequest);
        Assert.Equal("policy_needs_finance", await RefusedAsync(await PostAsync($"/students/{student}/move", new { school_id = b.School.TenantId, guardian_profile_id = guardian, fee_policy = "prorate_credit" }, await Api.StaffAsync(a.Admin, "registrar"))));
        await OkAsync($"/students/{student}/move", new { school_id = b.School.TenantId, guardian_profile_id = guardian }, await Api.StaffAsync(a.Admin, "teacher", kind: "teacher"), HttpStatusCode.Forbidden);
        var move = await RequestAsync(a, student, b, "prorate_credit");
        Assert.Equal("move_waiting", await RefusedAsync(await PostAsync($"/students/{student}/move", new { school_id = c.School.TenantId, guardian_profile_id = guardian }, a.Admin)));
        Assert.Equal("enrolled", (await GetAsync($"/students/{student}", a.Admin)).GetProperty("status").GetString()); // الطلب وحده لا يغيّر شيئًا
        Assert.Equal(0, await CountAsync($"fees.credit_note WHERE tenant_id = '{a.School.TenantId}'"));

        // المدرسة المقصودة وحدها ترى الطلب، وفتحه مكتوب
        var waiting = Assert.Single((await MovesAsync(b)).GetProperty("incoming").EnumerateArray());
        Assert.Equal((move, "سارة القحطاني", "G5"), (waiting.GetProperty("id").GetGuid(), waiting.GetProperty("student").GetProperty("ar").GetString(), waiting.GetProperty("grade_code").GetString()));
        Assert.Equal(0, (await MovesAsync(c)).GetProperty("incoming").GetArrayLength());
        await Flows.ReadAsync(await Flows.GetAsync(Api.Sis, $"/student-moves/{move}", c.Admin), HttpStatusCode.NotFound);
        await Flows.ReadAsync(await Flows.GetAsync(Api.Sis, $"/students/{student}", b.Admin), HttpStatusCode.NotFound);
        var detail = await GetAsync($"/student-moves/{move}", b.Admin);
        Assert.Equal(("عبدالله القحطاني", "father"), (detail.GetProperty("student").GetProperty("guardians")[0].GetProperty("name").GetProperty("ar").GetString(), detail.GetProperty("student").GetProperty("guardians")[0].GetProperty("relationship").GetString()));
        Assert.Equal(1, await CountAsync($"platform.outbox WHERE tenant_id = '{b.School.TenantId}' AND event_type = 'DataAccessed' AND payload::text LIKE '%student_move.viewed%'"));

        // القبول بصف وشعبة وأول يوم
        async Task<Guid> SectionAsync(string code) => (await Host.SisDb.QueryAsync($"SELECT id FROM academic.section WHERE tenant_id = '{b.School.TenantId}' AND code = '{code}'", r => r.GetGuid(0))).Single();
        var (section, boys) = (await SectionAsync("5A"), await SectionAsync("5B"));
        object Accept(Guid? to = null, int version = 1, int days = 3) => new { version, grade_id = b.Grades["G5"], section_id = to ?? section, first_day = Day(RiyadhToday.AddDays(days)) };
        await OkAsync($"/student-moves/{move}/accept", Accept(days: -1), b.Admin, HttpStatusCode.BadRequest);
        Assert.Equal("stale_version", await RefusedAsync(await PostAsync($"/student-moves/{move}/accept", Accept(version: 2), b.Admin)));
        Assert.NotEqual(HttpStatusCode.OK, (await PostAsync($"/student-moves/{move}/accept", Accept(boys), b.Admin)).StatusCode);
        await OkAsync($"/student-moves/{move}/accept", Accept(), c.Admin, HttpStatusCode.NotFound);

        // خطأ في آخر خطوة: لا خروج ولا إشعار دائن ولا طالب في الثانية
        await Host.SisDb.ExecuteAsync($"""
            CREATE FUNCTION public.fail_move() RETURNS trigger LANGUAGE plpgsql AS $f$ BEGIN IF NEW.id = '{move}' AND NEW.status = 'accepted' THEN RAISE EXCEPTION 'power cut'; END IF; RETURN NEW; END $f$;
            CREATE TRIGGER fail_move BEFORE UPDATE ON student.move FOR EACH ROW EXECUTE FUNCTION public.fail_move();
            """);
        await Assert.ThrowsAsync<Npgsql.PostgresException>(() => PostAsync($"/student-moves/{move}/accept", Accept(), b.Admin)); // خادم الاختبار يرمي الخطأ كما هو بدل 500
        await Host.SisDb.ExecuteAsync("DROP TRIGGER fail_move ON student.move; DROP FUNCTION public.fail_move();");
        Assert.Equal("enrolled", (await GetAsync($"/students/{student}", a.Admin)).GetProperty("status").GetString());
        Assert.Equal((0, 0), (await CountAsync($"fees.credit_note WHERE tenant_id = '{a.School.TenantId}'"), await CountAsync($"student.student WHERE tenant_id = '{b.School.TenantId}'")));

        // والإعادة تتم، ومن حاول معها يجدها تمت
        var both = await Task.WhenAll(PostAsync($"/student-moves/{move}/accept", Accept(), b.Admin), PostAsync($"/student-moves/{move}/accept", Accept(), b.Admin));
        var done = await Flows.ReadAsync(Assert.Single(both, r => r.StatusCode == HttpStatusCode.OK), HttpStatusCode.OK);
        var moved = done.GetProperty("student_id").GetGuid();
        Assert.Equal(1, await CountAsync($"student.student WHERE tenant_id = '{b.School.TenantId}'"));

        var before = await GetAsync($"/students/{student}", a.Admin);
        var after = await GetAsync($"/students/{moved}", b.Admin);
        Assert.Equal(("transferred_out", "enrolled"), (before.GetProperty("status").GetString(), after.GetProperty("status").GetString()));
        Assert.Equal(before.GetProperty("id_number").GetString(), after.GetProperty("id_number").GetString());
        Assert.Equal((Day(RiyadhToday.AddDays(3)), "5A"), (after.GetProperty("enrollment").GetProperty("enrolled_on").GetString(), after.GetProperty("enrollment").GetProperty("section_code").GetString()));
        Assert.Equal([$"group_school|{b.School.TenantId}"], await Host.SisDb.QueryAsync($"SELECT destination || '|' || destination_tenant_id FROM student.status_history WHERE student_id = '{student}' AND to_status = 'transferred_out'", r => r.GetString(0)));
        Assert.Equal("moved_in", after.GetProperty("history").EnumerateArray().Last().GetProperty("reason_code").GetString());

        // رسوم الأولى سُوّيت عندها باسم من طلب، ولا فاتورة في الثانية بعد
        var admin = Guid.Parse(a.Admin.Claim("pid")!);
        Assert.Equal([admin], await Host.SisDb.QueryAsync($"SELECT DISTINCT issued_by FROM fees.credit_note WHERE tenant_id = '{a.School.TenantId}'", r => r.GetGuid(0)));
        Assert.Equal(0, await CountAsync($"fees.invoice WHERE tenant_id = '{b.School.TenantId}'"));

        // الأشخاص أنفسهم: الأب يرى ابنتيه في مدرستين بحسابه الواحد
        Assert.Equal(1, await CountAsync($"(SELECT DISTINCT person_id FROM student.student WHERE id IN ('{student}', '{moved}')) x"));
        Assert.Equal(1, await CountAsync($"(SELECT DISTINCT guardian_person_id FROM student.guardian_link WHERE student_id IN ('{stays}', '{moved}')) x"));
        var profiles = await Flows.ReadAsync(await Flows.GetAsync(Api.Core, "/auth/profiles", await Api.GuardianSignInAsync(phone)), HttpStatusCode.OK);
        Assert.Equal(new[] { a.School.TenantId, b.School.TenantId }.Order(), profiles.EnumerateArray().Select(p => p.GetProperty("tenant_id").GetGuid()).Order());
        Assert.NotNull(session);

        // وعند كل مدرسة خبره
        Assert.Equal(("accepted", moved), (Assert.Single((await MovesAsync(b)).GetProperty("incoming").EnumerateArray()).GetProperty("status").GetString(),
            (await MovesAsync(b)).GetProperty("incoming")[0].GetProperty("new_student_id").GetGuid()));
        Assert.Equal("accepted", Assert.Single((await MovesAsync(a)).GetProperty("outgoing").EnumerateArray()).GetProperty("status").GetString());
        Assert.Equal(JsonValueKind.Null, (await GetAsync($"/student-moves/{move}", b.Admin)).GetProperty("student").ValueKind);
    }

    [Fact]
    public async Task A_move_is_declined_with_a_reason_or_canceled_and_ends_when_a_school_leaves()
    {
        var (a, b) = (await SchoolAsync(), await SchoolAsync());
        var one = await StudentAsync(a, "منى صالح", "G5", Father(Flows.UniquePhone()));
        var two = await StudentAsync(a, "هند صالح", "G5", Father(Flows.UniquePhone()));
        var group = await GroupAsync(a, b);

        var declined = await RequestAsync(a, one, b);
        await OkAsync($"/student-moves/{declined}/decline", new { version = 1, reason = "" }, b.Admin, HttpStatusCode.BadRequest);
        Assert.Equal("stale_version", await RefusedAsync(await PostAsync($"/student-moves/{declined}/decline", new { version = 7, reason = "لا مقاعد" }, b.Admin)));
        Assert.Equal(0, (await OkAsync($"/student-moves/{declined}/decline", new { version = 1, reason = "لا مقاعد في الصف هذا العام" }, b.Admin)).GetProperty("incoming").GetArrayLength());
        await Flows.ReadAsync(await Flows.GetAsync(Api.Sis, $"/student-moves/{declined}", b.Admin), HttpStatusCode.NotFound); // ولا يبقى عندها منه شيء
        Assert.Equal("لا مقاعد في الصف هذا العام", Assert.Single((await MovesAsync(a)).GetProperty("outgoing").EnumerateArray()).GetProperty("decline_reason").GetString());

        // وبعده طلب جديد، يُلغى
        var canceled = await RequestAsync(a, one, b);
        Assert.Equal("stale_version", await RefusedAsync(await PostAsync($"/student-moves/{canceled}/cancel", new { version = 3 }, a.Admin)));
        await OkAsync($"/student-moves/{canceled}/cancel", new { version = 1 }, b.Admin, HttpStatusCode.NotFound);
        Assert.Equal("canceled", (await OkAsync($"/student-moves/{canceled}/cancel", new { version = 1 }, a.Admin)).GetProperty("status").GetString());
        await OkAsync($"/student-moves/{canceled}/accept", new { version = 1, grade_id = b.Grades["G5"], first_day = Day(RiyadhToday) }, b.Admin, HttpStatusCode.NotFound);

        // المدرسة غادرت المجموعة: الطلب المنتظر لا يُرى ولا يُقبل، ومدرسته تلغيه
        var waiting = await RequestAsync(a, two, b);
        await Api.UnlinkAsync(group, b.School);
        await RegistrationTests.EventuallyAsync(() => MovesAsync(b), m => m.GetProperty("incoming").GetArrayLength() == 0);
        await OkAsync($"/student-moves/{waiting}/accept", new { version = 1, grade_id = b.Grades["G5"], first_day = Day(RiyadhToday) }, b.Admin, HttpStatusCode.NotFound);
        Assert.Equal(0, (await MovesAsync(a)).GetProperty("schools").GetArrayLength());
        await OkAsync($"/student-moves/{waiting}/cancel", new { version = 1 }, a.Admin);
        Assert.Equal(2, await CountAsync($"student.student WHERE tenant_id = '{a.School.TenantId}' AND status = 'enrolled'"));
        Assert.Equal(0, await Host.CoreDb.ScalarAsync($"SELECT count(*) FROM identity.profile WHERE tenant_id = '{b.School.TenantId}' AND kind IN ('student', 'guardian')"));
    }

    /// <summary>مدرستان في فهرس العائلات: من انتقل يبقى ترتيبه بين إخوته، فيبقى خصمه في مدرسته الجديدة.</summary>
    [Fact]
    public async Task A_moved_student_keeps_the_place_among_siblings()
    {
        var (a, b) = (await SchoolAsync(), await SchoolAsync());
        var phone = Flows.UniquePhone();
        var younger = await StudentAsync(a, "ريم الصغرى", "G5", Father(phone));
        await StudentAsync(a, "سارة الكبرى", "G7", Father(phone));
        await GroupAsync(a, b);
        foreach (var s in new[] { a, b })
        {
            var link = (await Flows.ReadAsync(await Flows.GetAsync(Api.Core, "/school-group", s.Admin), HttpStatusCode.OK)).GetProperty("group");
            await Flows.ReadAsync(await Flows.PutAsync(Api.Core, "/school-group/sharing", new { details = false, family_index = true, version = link.GetProperty("version").GetInt32() }, s.Admin), HttpStatusCode.OK);
            await RegistrationTests.EventuallyAsync(() => CountAsync($"ref.group_link WHERE school_tenant_id = '{s.School.TenantId}' AND valid_to IS NULL AND family_index_opt_in"), n => n == 1);
        }

        var move = await RequestAsync(a, younger, b);
        var moved = (await OkAsync($"/student-moves/{move}/accept", new { version = 1, grade_id = b.Grades["G5"], first_day = Day(RiyadhToday) }, b.Admin)).GetProperty("student_id").GetGuid();

        var profile = await GetAsync($"/students/{moved}", b.Admin);
        Assert.True(profile.GetProperty("rank_across_group").GetBoolean());
        Assert.Equal((moved, 2), (Assert.Single(profile.GetProperty("siblings").EnumerateArray()).GetProperty("student_id").GetGuid(), profile.GetProperty("siblings")[0].GetProperty("rank").GetInt32()));
        Assert.DoesNotContain("سارة", profile.GetRawText(), StringComparison.Ordinal);
        Assert.Equal(0, await CountAsync($"family.member WHERE student_id = '{younger}'"));

        // وخصمه في فاتورتها كما لو كانا في مدرسة واحدة: 10٪ للثاني على رسوم الخامس
        var preview = await PreviewAsync(b, First);
        Assert.Equal((4800 * 0.90m) + 575, Num(preview, "total"));
    }
}
