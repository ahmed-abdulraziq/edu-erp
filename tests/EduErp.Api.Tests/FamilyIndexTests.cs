using System.Net;
using System.Text.Json;
using EduErp.Platform;
using EduErp.Platform.Data;
using Npgsql;

namespace EduErp.Api.Tests;

/// <summary>فهرس العائلات: ترتيب إخوة في مدرستين من المجموعة، وخصمهم في فواتير كل مدرسة، بلا اسم ولا مبلغ ولا سؤال بلا سطر تدقيق.</summary>
public sealed class FamilyIndexTests(ApiHost host) : FeeTestBase(host)
{
    private async Task ShareAsync(Setup s, bool index)
    {
        var group = (await Flows.ReadAsync(await Flows.GetAsync(Api.Core, "/school-group", s.Admin), HttpStatusCode.OK)).GetProperty("group");
        await Flows.ReadAsync(await Flows.PutAsync(Api.Core, "/school-group/sharing", new { details = false, family_index = index, version = group.GetProperty("version").GetInt32() }, s.Admin), HttpStatusCode.OK);
    }

    /// <summary>الموافقة تصل إدارة الطلاب بحدث. ثم يُقرأ الفهرس كما هو.</summary>
    private Task<long> SharedAsync(Setup s, bool index) => RegistrationTests.EventuallyAsync(
        () => Host.SisDb.ScalarAsync($"SELECT count(*) FROM ref.group_link WHERE school_tenant_id = '{s.School.TenantId}' AND valid_to IS NULL AND family_index_opt_in = {index}"), n => n == 1);

    private Task<List<(Guid School, Guid Student, int Grade, DateOnly Month)>> IndexAsync(Guid group) => Host.SisDb.QueryAsync(
        $"SELECT school_tenant_id, student_id, grade_order, birth_month FROM family.member WHERE tenant_id = '{group}' ORDER BY grade_order DESC, birth_month", r => (r.GetGuid(0), r.GetGuid(1), (int)r.GetInt16(2), r.GetFieldValue<DateOnly>(3)));

    private async Task<int> RankAsync(Setup s, Guid student)
    {
        var profile = await GetAsync($"/students/{student}", s.Admin);
        var shown = profile.GetProperty("siblings").EnumerateArray().Single(x => x.GetProperty("student_id").GetGuid() == student).GetProperty("rank").GetInt32();
        Assert.Equal(shown, (await GetAsync($"/students/{student}/fees", s.Admin)).GetProperty("sibling_rank").GetInt32());
        return shown;
    }

    private Task<long> AskedAsync(Setup s) => Host.SisDb.ScalarAsync($"SELECT count(*) FROM platform.outbox WHERE tenant_id = '{s.School.TenantId}' AND event_type = 'DataAccessed' AND payload::text LIKE '%family_index.asked%'");

    [Fact]
    public async Task Siblings_in_two_schools_of_a_group_are_ranked_together_and_only_by_consent()
    {
        var (a, b) = (await SetupAsync(), await SetupAsync());
        var group = await Api.CreateGroupAsync();
        var phone = Flows.UniquePhone();
        var small = await StudentAsync(a, "ريم الصغرى", "G5", Father(phone));
        var middle = await StudentAsync(a, "سارة الوسطى", "G7", Father(phone));
        var eldest = await StudentAsync(b, "محمد الكبير", "G12", Father(phone));
        await StudentAsync(b, "طالب آخر", "G5", Father(Flows.UniquePhone(), "سالم الدوسري"));
        await Api.LinkAsync(group, a.School);
        await Api.LinkAsync(group, b.School);
        await SharedAsync(a, false);
        await SharedAsync(b, false);

        // قبل الموافقة: كل مدرسة وحدها، ولا فهرس، ولا سؤال
        Assert.Equal((2, 1, 1), (await RankAsync(a, small), await RankAsync(a, middle), await RankAsync(b, eldest)));
        Assert.Empty(await IndexAsync(group));
        Assert.Equal(0, await AskedAsync(a));
        var alone = Num(await PreviewAsync(a, First), "total");
        Assert.Equal(6000 + (4800 * 0.90m) + (2 * 575), alone);

        // واحدة وافقت: لا ترى من لم يوافق
        await ShareAsync(a, true);
        await SharedAsync(a, true);
        Assert.Equal((2, 1), (await RankAsync(a, small), await RankAsync(a, middle)));

        // والاثنتان: الثالث، والثاني، والأول. بترتيب الصف من الأكبر، وفي كل مدرسة على طلابها وحدهم
        // والأب سجّلته المدرستان بجواله قبل أن يدخل التطبيق: بموافقتهما يصير شخصًا واحدًا
        await ShareAsync(b, true);
        await SharedAsync(b, true);
        await RegistrationTests.EventuallyAsync(() => RankAsync(a, middle), r => r == 2);
        Assert.Equal((3, 2, 1), (await RankAsync(a, small), await RankAsync(a, middle), await RankAsync(b, eldest)));
        var profile = await GetAsync($"/students/{middle}", a.Admin);
        Assert.True(profile.GetProperty("rank_across_group").GetBoolean());
        Assert.Equal([middle, small], profile.GetProperty("siblings").EnumerateArray().Select(x => x.GetProperty("student_id").GetGuid())); // ولا يُذكر أخ في مدرسة أخرى
        Assert.DoesNotContain("محمد", profile.GetRawText(), StringComparison.Ordinal);
        var preview = await PreviewAsync(a, First);
        Assert.Equal((6000 * 0.90m) + (4800 * 0.85m) + (2 * 575), Num(preview, "total"));

        // كل سؤال مكتوب باسم من سأل، ولو تكرر في الطلب نفسه مرة واحدة
        var before = await AskedAsync(a);
        await GetAsync($"/students/{small}", a.Admin);
        await GetAsync($"/students/{small}/fees", a.Admin);
        await GetAsync($"/students/{small}/leaving-fees?effective_date=2026-10-01&policy=prorate_credit", a.Admin);
        await PreviewAsync(a, First);
        Assert.Equal(before + 4, await AskedAsync(a));
        await IssueAsync(a, First);
        Assert.Equal(before + 6, await AskedAsync(a)); // المعاينة ثم الإصدار
        var audit = await RegistrationTests.EventuallyAsync(() => Host.CoreDb.QueryAsync($"SELECT resource_id, actor_person_id IS NOT NULL FROM audit.event WHERE data_tenant_id = '{a.School.TenantId}' AND action = 'family_index.asked'", r => (r.GetString(0), r.GetBoolean(1))), l => l.Contains(("all", true)));
        Assert.Contains((small.ToString(), true), audit);

        // ومن يُسجَّل بعد الموافقة يُعرف من لحظته، وواحد في مدرسة لم توافق لا يُعرف
        var third = await StudentAsync(b, "نورة", "G1", Father(phone));
        Assert.Equal(4, await RankAsync(b, third));

        // يخرج الأكبر من المدرسة الثانية: يتغير ما لم يصدر وحده
        var issued = Num(await OnlyInvoiceAsync(a), "total");
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/students/{eldest}/withdrawal", new { effective_date = DateOnly.FromDateTime(DateTime.UtcNow.AddHours(3)), reason_code = "relocation", fee_policy = "prorate_credit" }, b.Admin), HttpStatusCode.OK);
        Assert.Equal((2, 1), (await RankAsync(a, small), await RankAsync(a, middle)));
        Assert.Equal(issued, Num(await OnlyInvoiceAsync(a), "total"));

        // تتراجع إحداهما: لا سطر لها، ولا ترى غيرها
        await ShareAsync(a, false);
        await SharedAsync(a, false);
        Assert.DoesNotContain(await IndexAsync(group), m => m.School == a.School.TenantId);
        Assert.Equal((2, 1), (await RankAsync(a, small), await RankAsync(a, middle)));
    }

    /// <summary>الفهرس يساوي ما يُحسب من بيانات المدرسة بعد كل كتابة، ولا يحمل إلا ما وُعد به.</summary>
    [Fact]
    public async Task The_index_follows_every_change_and_holds_no_name_and_no_amount()
    {
        Assert.Equal(["birth_month", "grade_order", "guardian_person_id", "school_tenant_id", "student_id", "tenant_id", "updated_at"],
            await Host.SisDb.QueryAsync("SELECT column_name::text FROM information_schema.columns WHERE table_schema = 'family' AND table_name = 'member' ORDER BY 1", r => r.GetString(0)));

        var s = await SetupAsync();
        var group = await Api.CreateGroupAsync();
        await Api.LinkAsync(group, s.School);
        await SharedAsync(s, false);
        await ShareAsync(s, true);
        await SharedAsync(s, true);
        var phone = Flows.UniquePhone();
        var student = await StudentAsync(s, "ريم", "G5", Father(phone));
        Assert.Equal([(s.School.TenantId, student, 5, new DateOnly(2014, 3, 1))], await IndexAsync(group)); // في معاملة التسجيل نفسها

        async Task<JsonElement> ProfileAsync() => await GetAsync($"/students/{student}", s.Admin);
        async Task<int> VersionAsync() => (await ProfileAsync()).GetProperty("version").GetInt32();

        // تاريخ الميلاد
        var p = await ProfileAsync();
        await Flows.ReadAsync(await Flows.PutAsync(Api.Sis, $"/students/{student}", new
        {
            version = await VersionAsync(),
            legal_name = new { ar = "ريم" },
            birth_date = "2015-11-30",
            gender = "female",
            nationality = "SA",
            id_type = "national_id",
            id_number = p.GetProperty("id_number").GetString(),
        }, s.Admin), HttpStatusCode.OK);
        Assert.Equal(new DateOnly(2015, 11, 1), Assert.Single(await IndexAsync(group)).Month);

        // ولي أمر ثانٍ مسؤول ماليًا، ثم لا
        var linked = await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/students/{student}/guardians", new { name = new { ar = "الأم" }, phone = Flows.UniquePhone(), relationship = "mother", is_financially_responsible = true, is_authorized_pickup = true, is_primary_contact = false }, s.Admin), HttpStatusCode.Created);
        Assert.Equal(2, (await IndexAsync(group)).Count);
        var mother = linked.GetProperty("guardians").EnumerateArray().Single(g => g.GetProperty("relationship").GetString() == "mother").GetProperty("link_id").GetGuid();
        await Flows.ReadAsync(await Flows.DeleteAsync(Api.Sis, $"/students/{student}/guardians/{mother}", s.Admin), HttpStatusCode.OK);
        Assert.Single(await IndexAsync(group));

        // تسجيلان ومغادرة موافقة في اللحظة نفسها: لا يفوت الفهرس أحد ولا يبقى فيه أحد
        await Task.WhenAll(Enumerable.Range(0, 6).Select(i => i == 3 ? ShareAsync(s, false).ContinueWith(_ => Guid.Empty, TaskScheduler.Default) : StudentAsync(s, $"طالب {i}", "G7", Father(Flows.UniquePhone()))));
        await SharedAsync(s, false);
        Assert.Empty(await IndexAsync(group));
        await Task.WhenAll(Enumerable.Range(6, 6).Select(i => i == 8 ? ShareAsync(s, true).ContinueWith(_ => Guid.Empty, TaskScheduler.Default) : StudentAsync(s, $"طالب {i}", "G7", Father(Flows.UniquePhone()))));
        await SharedAsync(s, true);
        Assert.Equal(11, (await IndexAsync(group)).Count);

        // المغادرة من المجموعة تمحوه كله
        await Api.UnlinkAsync(group, s.School);
        await RegistrationTests.EventuallyAsync(() => IndexAsync(group), i => i.Count == 0);
    }

    /// <summary>القاعدة نفسها ترفض السؤال بلا سطره، ولا تفتح الفهرس للتطبيق.</summary>
    [Fact]
    public async Task The_index_answers_nobody_who_did_not_write_the_question()
    {
        var s = await SetupAsync();
        var group = await Api.CreateGroupAsync();
        var student = await StudentAsync(s, "ريم", "G5", Father(Flows.UniquePhone()));
        await Api.LinkAsync(group, s.School);
        await SharedAsync(s, false);
        await ShareAsync(s, true);
        await SharedAsync(s, true);
        var ct = TestContext.Current.CancellationToken;
        await using var db = TenantDataSource.Create(Host.SisDb.AppConnection);
        foreach (var sql in new[] { "SELECT count(*) FROM student.sibling_ranks()", "SELECT count(*) FROM family.member", $"SELECT family.sync('{s.School.TenantId}', NULL)" })
        {
            await using var tx = await db.BeginAsync(new TenantId(s.School.TenantId), ct);
            await Assert.ThrowsAsync<PostgresException>(() => tx.Command(sql).RunAsync(ct));
        }

        await using var asked = await db.BeginAsync(new TenantId(s.School.TenantId), ct);
        await asked.Command("SELECT family.ask()").RunAsync(ct);
        Assert.Equal([(student, 1)], await asked.Command("SELECT student_id, sibling_rank FROM student.sibling_ranks()").ListAsync(r => (r.GetGuid(0), r.GetInt32(1)), ct));
    }

    /// <summary>مدرستان لا تجمعهما مجموعة سجّلتا الأب نفسه قبل أن يدخل: رمز جواله يفتح له الاثنتين بحساب واحد.</summary>
    [Fact]
    public async Task A_father_two_schools_registered_before_he_ever_signed_in_opens_both_with_one_account()
    {
        var (a, b) = (await SetupAsync(), await SetupAsync());
        var phone = Flows.UniquePhone();
        var one = await StudentAsync(a, "ريم", "G5", Father(phone));
        var two = await StudentAsync(b, "محمد", "G12", Father(phone, "عبد الله بن سعد"));
        Assert.Equal(2, await Host.CoreDb.ScalarAsync($"SELECT count(DISTINCT person_id) FROM identity.person_identifier WHERE value_normalized = '{phone}'"));

        // موظفة في مدرسة ثالثة كُتب الرقم نفسه في ملفها كولية أمر، ولها حسابها: لا تُدمج في أحد
        var third = await Api.CreateSchoolAsync();
        var (email, _) = await Api.SchoolAdminAsync(third);
        var staff = (await Host.CoreDb.QueryAsync($"SELECT person_id FROM identity.person_identifier WHERE value_normalized = '{email}'", r => r.GetGuid(0))).Single();

        var session = await Api.GuardianSignInAsync(phone);
        var me = await Flows.ReadAsync(await Flows.GetAsync(Api.Core, "/auth/me", session), HttpStatusCode.OK);
        var profiles = await Flows.ReadAsync(await Flows.GetAsync(Api.Core, "/auth/profiles", session), HttpStatusCode.OK);
        Assert.Equal([a.School.TenantId, b.School.TenantId], profiles.EnumerateArray().Select(p => p.GetProperty("tenant_id").GetGuid()).OrderBy(t => t == b.School.TenantId));
        var person = me.GetProperty("person_id").GetGuid();
        Assert.Equal([(person, "active")], await Host.CoreDb.QueryAsync($"SELECT p.id, p.status::text FROM identity.person_identifier i JOIN identity.person p ON p.id = i.person_id WHERE i.value_normalized = '{phone}'", r => (r.GetGuid(0), r.GetString(1))));
        Assert.Equal(1, await Host.CoreDb.ScalarAsync($"SELECT count(*) FROM audit.event WHERE action = 'person.merged' AND actor_person_id = '{person}'"));
        await RegistrationTests.EventuallyAsync(() => Host.SisDb.QueryAsync($"SELECT DISTINCT guardian_person_id FROM student.guardian_link WHERE student_id IN ('{one}', '{two}')", r => r.GetGuid(0)), p => p.Count == 1 && p[0] == person);
        Assert.Equal("active", (await Host.CoreDb.QueryAsync($"SELECT status::text FROM identity.person WHERE id = '{staff}'", r => r.GetString(0))).Single());

        // ثم يدخل ثانية كما دخل
        Assert.Equal(person, (await Flows.ReadAsync(await Flows.GetAsync(Api.Core, "/auth/me", await Api.GuardianSignInAsync(phone)), HttpStatusCode.OK)).GetProperty("person_id").GetGuid());
    }

    /// <summary>المدرستان تسجّلان الآباء أنفسهم في اللحظة نفسها، كاستيرادين معًا: كل أب شخص واحد، وترتيب ابنيه صحيح من أول فاتورة.</summary>
    [Fact]
    public async Task Two_schools_registering_the_same_father_at_the_same_moment_make_one_person()
    {
        var (a, b) = (await SetupAsync(), await SetupAsync());
        var group = await Api.CreateGroupAsync();
        foreach (var s in (Setup[])[a, b])
        {
            await Api.LinkAsync(group, s.School);
            await SharedAsync(s, false);
            await ShareAsync(s, true);
            await SharedAsync(s, true);
        }

        for (var i = 0; i < 4; i++)
        {
            var phone = Flows.UniquePhone();
            var pair = await Task.WhenAll(StudentAsync(a, "ريم", "G5", Father(phone)), StudentAsync(b, "محمد", "G12", Father(phone)));
            Assert.Equal(1, await Host.CoreDb.ScalarAsync($"SELECT count(DISTINCT person_id) FROM identity.person_identifier WHERE value_normalized = '{phone}'"));
            Assert.Equal((2, 1), (await RankAsync(a, pair[0]), await RankAsync(b, pair[1])));
        }

        // وموظفان في مدرسة واحدة ليست في مجموعة
        var c = await SetupAsync();
        for (var i = 0; i < 4; i++)
        {
            var phone = Flows.UniquePhone();
            var pair = await Task.WhenAll(StudentAsync(c, "ريم", "G5", Father(phone)), StudentAsync(c, "محمد", "G12", Father(phone)));
            Assert.Equal(1, await Host.CoreDb.ScalarAsync($"SELECT count(DISTINCT person_id) FROM identity.person_identifier WHERE value_normalized = '{phone}'"));
            Assert.Equal((2, 1), (await RankAsync(c, pair[0]), await RankAsync(c, pair[1])));
        }
    }

    /// <summary>من دخل به أحد لا يُدمج بلا إنسان يقرر: موظفان بحسابين، والرقم نفسه في ملفيهما كولي أمر.</summary>
    [Fact]
    public async Task Two_people_who_have_accounts_are_never_merged_by_a_phone()
    {
        var phone = Flows.UniquePhone();
        var people = new List<Guid>();
        for (var i = 0; i < 2; i++)
        {
            var school = await Api.CreateSchoolAsync();
            var (email, _) = await Api.SchoolAdminAsync(school);
            var person = (await Host.CoreDb.QueryAsync($"SELECT person_id FROM identity.person_identifier WHERE value_normalized = '{email}'", r => r.GetGuid(0))).Single();
            await Host.CoreDb.ExecuteAsync($"""
                INSERT INTO identity.person_identifier (person_id, kind, value_normalized, usable_for_login) VALUES ('{person}', 'phone', '{phone}', false);
                INSERT INTO identity.profile (person_id, tenant_id, kind, status) VALUES ('{person}', '{school.TenantId}', 'guardian', 'invited');
                """);
            people.Add(person);
        }

        await Flows.ReadAsync(await Flows.PostAsync(Api.Core, "/auth/otp", new { phone }), HttpStatusCode.Accepted);
        await Flows.ReadAsync(await Api.TokenAsync(("grant_type", "urn:edu-erp:grant-type:otp"), ("client_id", "guardian-app"), ("phone", phone), ("code", Api.LastOtp(phone))), HttpStatusCode.BadRequest);
        Assert.Equal(["active", "active"], await Host.CoreDb.QueryAsync($"SELECT status::text FROM identity.person WHERE id IN ('{people[0]}', '{people[1]}')", r => r.GetString(0)));
    }
}
