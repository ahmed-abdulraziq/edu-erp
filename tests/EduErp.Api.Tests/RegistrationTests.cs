using System.Net;
using System.Net.Http.Json;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;
using RabbitMQ.Client;

namespace EduErp.Api.Tests;

/// <summary>
/// الشريحة 1أ، المرحلة 1: الهيكل الأكاديمي، والموظفون بأدوارهم، والطلاب وأولياء الأمور والإخوة، والتسكين،
/// والأحداث على عقدها. كل اختبار ينشئ مدرسته.
/// </summary>
public sealed class RegistrationTests(ApiHost host)
{
    private readonly Flows _api = new(host);

    // ------------------------------------------------------------- مساعدات

    private sealed record Setup(School School, Session Admin, Guid YearId, string YearCode, Guid Grade5, Guid Grade7, Guid Section5A, Guid Section5B);

    /// <summary>مدرسة بهيكل سعودي، وعام مفتوح بفصلين، وشعبتان في الخامس (بنات وبنين) وشعبة في الأول المتوسط.</summary>
    private async Task<Setup> SetupAsync(int capacity5A = 28)
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var structure = await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/academic/structure/template", new { }, admin), HttpStatusCode.OK);
        var grades = structure.GetProperty("stages").EnumerateArray().SelectMany(s => s.GetProperty("grades").EnumerateArray())
            .ToDictionary(g => g.GetProperty("code").GetString()!, g => g.GetProperty("id").GetGuid());
        Assert.Equal(13, grades.Count);

        var year = await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/academic/years", new
        {
            code = "2026-2027",
            starts_on = "2026-08-23",
            ends_on = "2027-06-10",
            terms = new[]
            {
                new { code = "T1", starts_on = "2026-08-23", ends_on = "2027-01-07" },
                new { code = "T2", starts_on = "2027-01-17", ends_on = "2027-06-10" },
            },
        }, admin), HttpStatusCode.Created);
        var yearId = year.GetProperty("id").GetGuid();
        await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, $"/academic/years/{yearId}/status", new { status = "open" }, admin), HttpStatusCode.OK);

        var a = await SectionAsync(admin, grades["G5"], "5A", capacity5A, "girls");
        var b = await SectionAsync(admin, grades["G5"], "5B", 28, "boys");
        await SectionAsync(admin, grades["G7"], "7A", 30, "mixed");
        return new Setup(school, admin, yearId, "2026-2027", grades["G5"], grades["G7"], a, b);
    }

    private async Task<Guid> SectionAsync(Session admin, Guid grade, string code, int capacity, string gender) =>
        (await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/academic/sections",
            new { grade_id = grade, code, capacity, gender }, admin), HttpStatusCode.Created)).GetProperty("id").GetGuid();

    private static object Student(string name, string id, string gender = "female", Guid? grade = null, Guid? section = null, object[]? guardians = null) => new
    {
        legal_name = new { ar = name, en = "Student" },
        birth_date = "2016-03-14",
        gender,
        nationality = id.StartsWith('1') ? "SA" : "EG",
        id_type = id.StartsWith('1') ? "national_id" : "iqama",
        id_number = id,
        grade_id = grade,
        section_id = section,
        guardians = guardians ?? [Father(Flows.UniquePhone())],
    };

    private static object Father(string phone, bool financial = true) => new
    {
        name = new { ar = "عبدالله القحطاني" },
        phone,
        relationship = "father",
        is_financially_responsible = financial,
        is_authorized_pickup = true,
        is_primary_contact = false,
    };

    /// <summary>رقم هوية وطنية صالح (يبدأ بـ 1، ورقم تحقق Luhn صحيح) أو إقامة (يبدأ بـ 2).</summary>
    internal static string ValidId(char first = '1')
    {
        var digits = first + Random.Shared.NextInt64(10_000_000, 99_999_999).ToString(System.Globalization.CultureInfo.InvariantCulture);
        for (var check = 0; check <= 9; check++)
        {
            var candidate = digits + check.ToString(System.Globalization.CultureInfo.InvariantCulture);
            if (Sis.Students.StudentIdentity.Luhn(candidate))
            {
                return candidate;
            }
        }

        throw new InvalidOperationException("Unreachable.");
    }

    internal static async Task<JsonElement> EventuallyAsync(Func<Task<JsonElement>> read, Func<JsonElement, bool> done)
    {
        var deadline = DateTime.UtcNow.AddSeconds(20);
        while (true)
        {
            var value = await read();
            if (done(value) || DateTime.UtcNow > deadline)
            {
                return value;
            }

            await Task.Delay(200);
        }
    }

    internal static string Code(JsonElement problem) => problem.GetProperty("code").GetString()!;

    // ------------------------------------------------------------- الهيكل

    [Fact]
    public async Task The_academic_structure_refuses_what_the_school_cannot_mean()
    {
        var s = await SetupAsync();

        // عام مفتوح واحد، وفصول لا تتداخل، ورمز عام صحيح
        var next = await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/academic/years",
            new { code = "2027-2028", starts_on = "2027-08-22", ends_on = "2028-06-08" }, s.Admin), HttpStatusCode.Created);
        Assert.Equal("another_year_open", Code(await Flows.ReadAsync(await Flows.PostAsync(_api.Sis,
            $"/academic/years/{next.GetProperty("id").GetGuid()}/status", new { status = "open" }, s.Admin), HttpStatusCode.Conflict)));
        Assert.Equal("terms_overlap", Code(await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/academic/years", new
        {
            code = "2028-2029",
            starts_on = "2028-08-20",
            ends_on = "2029-06-07",
            terms = new[] { new { code = "T1", starts_on = "2028-08-20", ends_on = "2029-01-10" }, new { code = "T2", starts_on = "2029-01-05", ends_on = "2029-06-07" } },
        }, s.Admin), HttpStatusCode.Conflict)));
        await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/academic/years",
            new { code = "2028-2030", starts_on = "2028-08-20", ends_on = "2029-06-07" }, s.Admin), HttpStatusCode.BadRequest);
        Assert.Equal("section_exists", Code(await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/academic/sections",
            new { grade_id = s.Grade5, code = "5A", capacity = 20 }, s.Admin), HttpStatusCode.Conflict)));

        var structure = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/academic/structure", s.Admin), HttpStatusCode.OK);
        Assert.Equal("open", structure.GetProperty("year").GetProperty("status").GetString());
        Assert.Equal(2, structure.GetProperty("year").GetProperty("terms").GetArrayLength());
        Assert.Equal(86, structure.GetProperty("capacity").GetInt32());
        Assert.Equal(["KG", "PRI", "INT", "SEC"], structure.GetProperty("stages").EnumerateArray().Select(x => x.GetProperty("code").GetString()));
    }

    [Fact]
    public async Task A_teacher_invited_in_the_core_is_assigned_to_a_section_and_sees_it()
    {
        var s = await SetupAsync();
        var (email, teacher) = await _api.InvitedStaffAsync(s.Admin, "teacher", kind: "teacher");

        // المعلم يصل إدارة الطلاب بحدث ProfileActivated من النواة
        var teachers = await EventuallyAsync(
            async () => await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/academic/teachers", s.Admin), HttpStatusCode.OK),
            t => t.GetArrayLength() == 1);
        var teacherProfile = Assert.Single(teachers.EnumerateArray()).GetProperty("profile_id").GetGuid();
        var subjects = (await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/academic/subjects", s.Admin), HttpStatusCode.OK))
            .EnumerateArray().ToDictionary(x => x.GetProperty("code").GetString()!, x => x.GetProperty("id").GetGuid());

        var detail = await Flows.ReadAsync(await Flows.PutAsync(_api.Sis, $"/academic/sections/{s.Section5A}/assignments", new
        {
            assignments = new object[]
            {
                new { teacher_profile_id = teacherProfile, is_homeroom = true },
                new { subject_id = subjects["MAT"], teacher_profile_id = teacherProfile, is_homeroom = false },
            },
        }, s.Admin), HttpStatusCode.OK);
        Assert.Equal(2, detail.GetProperty("assignments").GetArrayLength());
        Assert.Equal("موظف", detail.GetProperty("assignments")[0].GetProperty("teacher").GetProperty("name").GetProperty("ar").GetString());

        // معلم واحد لكل مادة، ورائد واحد، والمعلم ملف «معلم» في المدرسة
        Assert.Equal("one_teacher_per_subject", Code(await Flows.ReadAsync(await Flows.PutAsync(_api.Sis, $"/academic/sections/{s.Section5A}/assignments", new
        {
            assignments = new object[]
            {
                new { subject_id = subjects["MAT"], teacher_profile_id = teacherProfile, is_homeroom = false },
                new { subject_id = subjects["MAT"], teacher_profile_id = teacherProfile, is_homeroom = false },
            },
        }, s.Admin), HttpStatusCode.Conflict)));
        await Flows.ReadAsync(await Flows.PutAsync(_api.Sis, $"/academic/sections/{s.Section5A}/assignments",
            new { assignments = new[] { new { teacher_profile_id = Guid.NewGuid(), is_homeroom = true } } }, s.Admin), HttpStatusCode.BadRequest);

        var structure = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/academic/structure", s.Admin), HttpStatusCode.OK);
        var section = structure.GetProperty("stages").EnumerateArray().SelectMany(x => x.GetProperty("grades").EnumerateArray())
            .SelectMany(g => g.GetProperty("sections").EnumerateArray()).Single(x => x.GetProperty("id").GetGuid() == s.Section5A);
        Assert.Equal(teacherProfile, section.GetProperty("homeroom").GetProperty("profile_id").GetGuid());

        // المعلم يرى شعبته في مساحته لا هيكل المدرسة، ويظهر في قائمة موظفي المدرسة
        var mine = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/attendance/sections", teacher), HttpStatusCode.OK);
        Assert.Equal(s.Section5A, Assert.Single(mine.GetProperty("sections").EnumerateArray()).GetProperty("section_id").GetGuid());
        await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/academic/structure", teacher), HttpStatusCode.Forbidden);
        await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/academic/sections", new { grade_id = s.Grade5, code = "5C" }, teacher), HttpStatusCode.Forbidden);
        var staff = await Flows.ReadAsync(await Flows.GetAsync(_api.Core, "/staff", s.Admin), HttpStatusCode.OK);
        var member = staff.EnumerateArray().Single(m => m.GetProperty("email").GetString() == email);
        Assert.Equal("teacher", member.GetProperty("kind").GetString());
        Assert.Equal("teacher", Assert.Single(member.GetProperty("roles").EnumerateArray()).GetProperty("code").GetString());
        await Flows.ReadAsync(await Flows.GetAsync(_api.Core, "/staff", teacher), HttpStatusCode.Forbidden);
    }

    [Fact]
    public async Task Each_school_role_reaches_only_its_own_work()
    {
        var s = await SetupAsync();
        var registrar = await _api.StaffAsync(s.Admin, "registrar");
        var cashier = await _api.StaffAsync(s.Admin, "cashier");
        var accountant = await _api.StaffAsync(s.Admin, "accountant");

        var created = await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/students",
            Student("ريم القحطاني", ValidId(), grade: s.Grade5, section: s.Section5A), registrar), HttpStatusCode.Created);
        var studentId = created.GetProperty("id").GetGuid();

        foreach (var reader in new[] { cashier, accountant })
        {
            var seen = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, $"/students/{studentId}", reader), HttpStatusCode.OK);
            Assert.Contains('•', seen.GetProperty("id_number").GetString()!); // يرى الهوية مقنّعة
            await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/students", Student("طالبة", ValidId(), grade: s.Grade5), reader), HttpStatusCode.Forbidden);
            await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/fees/settings", reader), HttpStatusCode.OK);
        }

        Assert.DoesNotContain('•', created.GetProperty("id_number").GetString()!);
        await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/fees/settings", registrar), HttpStatusCode.Forbidden);
        await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/academic/sections", new { grade_id = s.Grade5, code = "5C" }, registrar), HttpStatusCode.Forbidden);
        await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/academic/structure", registrar), HttpStatusCode.OK);
    }

    // ------------------------------------------------------------- الطلاب وأولياء الأمور

    [Fact]
    public async Task Two_siblings_registered_with_their_father_appear_together_in_his_app()
    {
        var s = await SetupAsync();
        var fatherPhone = Flows.UniquePhone();
        var motherPhone = Flows.UniquePhone();
        var reem = await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/students", Student("ريم عبدالله القحطاني", ValidId(), grade: s.Grade5, section: s.Section5A,
            guardians:
            [
                Father(fatherPhone),
                new { name = new { ar = "نورة الشهراني" }, phone = motherPhone, relationship = "mother", is_financially_responsible = false, is_authorized_pickup = true, is_primary_contact = true },
            ]), s.Admin), HttpStatusCode.Created);

        Assert.Equal($"{s.YearCode[..4]}-0001", reem.GetProperty("student_number").GetString());
        Assert.Equal("5A", reem.GetProperty("enrollment").GetProperty("section_code").GetString());
        var links = reem.GetProperty("guardians").EnumerateArray().ToList();
        Assert.Equal(2, links.Count);
        Assert.Equal("mother", links[0].GetProperty("relationship").GetString()); // جهة الاتصال الأولى أولًا
        var father = links.Single(l => l.GetProperty("relationship").GetString() == "father");
        Assert.True(father.GetProperty("is_financially_responsible").GetBoolean());
        Assert.Equal("عبدالله القحطاني", father.GetProperty("name").GetProperty("ar").GetString());

        // الأخ يُربط بملف الأب نفسه دون إعادة إدخاله
        var found = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/guardians?q=" + Uri.EscapeDataString("القحطاني"), s.Admin), HttpStatusCode.OK);
        var fatherProfile = found.EnumerateArray().Single(g => g.GetProperty("profile_id").GetGuid() == father.GetProperty("profile_id").GetGuid());
        var saad = await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/students", Student("سعد عبدالله القحطاني", ValidId(), gender: "male", grade: s.Grade7,
            guardians:
            [
                new { profile_id = fatherProfile.GetProperty("profile_id").GetGuid(), relationship = "father", is_financially_responsible = true, is_authorized_pickup = true, is_primary_contact = true },
            ]), s.Admin), HttpStatusCode.Created);
        Assert.Equal($"{s.YearCode[..4]}-0002", saad.GetProperty("student_number").GetString());

        // الإخوة بترتيب الصف من الأكبر: الأول المتوسط قبل الخامس
        var profile = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, $"/students/{reem.GetProperty("id").GetGuid()}", s.Admin), HttpStatusCode.OK);
        var siblings = profile.GetProperty("siblings").EnumerateArray().ToList();
        Assert.Equal([saad.GetProperty("id").GetGuid(), reem.GetProperty("id").GetGuid()], siblings.Select(x => x.GetProperty("student_id").GetGuid()));
        Assert.Equal([1, 2], siblings.Select(x => x.GetProperty("rank").GetInt32()));
        Assert.Equal("registered", Assert.Single(profile.GetProperty("history").EnumerateArray()).GetProperty("reason_code").GetString());

        // الأب يدخل التطبيق برقمه فيرى ابنيه، والأم ترى ابنتها وحدها
        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/otp", new { phone = fatherPhone }), HttpStatusCode.Accepted);
        var fatherSession = await _api.TokenOkAsync(("grant_type", "urn:edu-erp:grant-type:otp"), ("client_id", "guardian-app"),
            ("phone", fatherPhone), ("code", _api.LastOtp(fatherPhone)));
        var children = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/my/children", fatherSession), HttpStatusCode.OK);
        Assert.Equal(["سعد عبدالله القحطاني", "ريم عبدالله القحطاني"], children.EnumerateArray().Select(c => c.GetProperty("legal_name").GetProperty("ar").GetString()));
        Assert.Equal("5A", children[1].GetProperty("section_code").GetString());

        await Flows.ReadAsync(await Flows.PostAsync(_api.Core, "/auth/otp", new { phone = motherPhone }), HttpStatusCode.Accepted);
        var motherSession = await _api.TokenOkAsync(("grant_type", "urn:edu-erp:grant-type:otp"), ("client_id", "guardian-app"),
            ("phone", motherPhone), ("code", _api.LastOtp(motherPhone)));
        Assert.Equal(1, (await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/my/children", motherSession), HttpStatusCode.OK)).GetArrayLength());
    }

    [Fact]
    public async Task Simultaneous_registrations_take_consecutive_numbers()
    {
        var s = await SetupAsync();
        var created = await Task.WhenAll(Enumerable.Range(1, 8).Select(async i =>
            await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/students", Student($"طالبة {i}", ValidId(), grade: s.Grade5,
                guardians: [Father(Flows.UniquePhone())]), s.Admin), HttpStatusCode.Created)));

        Assert.Equal(Enumerable.Range(1, 8).Select(i => $"{s.YearCode[..4]}-{i:D4}"),
            created.Select(c => c.GetProperty("student_number").GetString()).Order(StringComparer.Ordinal));
    }

    [Fact]
    public async Task Registration_renews_its_service_token_when_the_core_rejects_it()
    {
        var s = await SetupAsync();
        host.RejectNextCoreCall();
        await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/students", Student("هند الدوسري", ValidId(), grade: s.Grade5,
            guardians: [Father(Flows.UniquePhone())]), s.Admin), HttpStatusCode.Created);
        Assert.True(host.CoreCallRejected);
    }

    [Fact]
    public async Task Registration_refuses_wrong_ids_duplicates_and_sections_that_cannot_take_the_student()
    {
        var s = await SetupAsync(capacity5A: 1);
        var id = ValidId();
        var wrongCheckDigit = id[..9] + ((id[9] - '0' + 1) % 10).ToString(System.Globalization.CultureInfo.InvariantCulture);

        var invalid = await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/students", Student("طالبة", wrongCheckDigit, grade: s.Grade5), s.Admin), HttpStatusCode.BadRequest);
        Assert.Contains("check digit", invalid.GetProperty("errors").GetProperty("id_number")[0].GetString(), StringComparison.Ordinal);
        var saudiWithIqama = new JsonObject
        {
            ["legal_name"] = new JsonObject { ["ar"] = "طالبة" },
            ["birth_date"] = "2016-03-14",
            ["gender"] = "female",
            ["nationality"] = "SA",
            ["id_type"] = "iqama",
            ["id_number"] = ValidId('2'),
            ["grade_id"] = s.Grade5.ToString(),
            ["guardians"] = new JsonArray(JsonSerializer.SerializeToNode(Father(Flows.UniquePhone()), Flows.Json)),
        };
        Assert.True((await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/students", saudiWithIqama, s.Admin), HttpStatusCode.BadRequest))
            .GetProperty("errors").TryGetProperty("id_type", out _));
        await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/students", Student("بلا ولي أمر", ValidId(), grade: s.Grade5, guardians: []), s.Admin), HttpStatusCode.BadRequest);

        await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/students", Student("الأولى", id, grade: s.Grade5, section: s.Section5A), s.Admin), HttpStatusCode.Created);
        Assert.Equal("student_exists", Code(await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/students",
            Student("مكررة", id, grade: s.Grade5), s.Admin), HttpStatusCode.Conflict)));
        Assert.Equal("section_full", Code(await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/students",
            Student("الثانية", ValidId(), grade: s.Grade5, section: s.Section5A), s.Admin), HttpStatusCode.Conflict)));
        Assert.Equal("section_gender_mismatch", Code(await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/students",
            Student("طالبة", ValidId(), grade: s.Grade5, section: s.Section5B), s.Admin), HttpStatusCode.Conflict)));
        Assert.Equal("section_not_in_grade", Code(await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/students",
            Student("طالب", ValidId(), gender: "male", grade: s.Grade7, section: s.Section5B), s.Admin), HttpStatusCode.Conflict)));

        // غير السعودي بالإقامة يُقبل
        await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/students", Student("يوسف أحمد", ValidId('2'), gender: "male", grade: s.Grade5, section: s.Section5B), s.Admin), HttpStatusCode.Created);
    }

    [Fact]
    public async Task The_list_searches_filters_and_counts_and_the_profile_edits_with_its_version()
    {
        var s = await SetupAsync();
        var id = ValidId();
        var reem = await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/students", Student("ريم القحطاني", id, grade: s.Grade5, section: s.Section5A), s.Admin), HttpStatusCode.Created);
        await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/students", Student("هتان المحمدي", ValidId(), gender: "male", grade: s.Grade5), s.Admin), HttpStatusCode.Created);
        await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/students", Student("آدم إقبال", ValidId('2'), gender: "male", grade: s.Grade7,
            guardians: [Father(Flows.UniquePhone(), financial: false)]), s.Admin), HttpStatusCode.Created);

        async Task<JsonElement> List(string query) => await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/students" + query, s.Admin), HttpStatusCode.OK);
        var all = await List("");
        Assert.Equal(3, all.GetProperty("total").GetInt32());
        var counts = all.GetProperty("counts");
        Assert.Equal((3, 2, 1), (counts.GetProperty("enrolled").GetInt32(), counts.GetProperty("unplaced").GetInt32(),
            counts.GetProperty("no_financial_guardian").GetInt32()));
        var first = all.GetProperty("items")[0];
        Assert.Equal("ريم القحطاني", first.GetProperty("legal_name").GetProperty("ar").GetString());
        Assert.Equal(id[0] + "•••••" + id[^4..], first.GetProperty("id_masked").GetString());
        Assert.Equal("عبدالله القحطاني", first.GetProperty("financial_guardian").GetProperty("name").GetProperty("ar").GetString());

        Assert.Equal(1, (await List("?q=" + Uri.EscapeDataString("هتان"))).GetProperty("total").GetInt32());
        Assert.Equal(1, (await List("?q=" + id[..6])).GetProperty("total").GetInt32());
        Assert.Equal(1, (await List("?nationality=other")).GetProperty("total").GetInt32());
        Assert.Equal(2, (await List($"?grade_id={s.Grade5}")).GetProperty("total").GetInt32());
        Assert.Equal(["آدم إقبال", "هتان المحمدي"], (await List("?filter=unplaced")).GetProperty("items").EnumerateArray()
            .Select(x => x.GetProperty("legal_name").GetProperty("ar").GetString()).Order(StringComparer.Ordinal));
        Assert.Equal("آدم إقبال", (await List("?filter=no_financial_guardian")).GetProperty("items")[0].GetProperty("legal_name").GetProperty("ar").GetString());
        var paged = await List("?page=2&page_size=2");
        Assert.Equal((3, 1), (paged.GetProperty("total").GetInt32(), paged.GetProperty("items").GetArrayLength()));

        var studentId = reem.GetProperty("id").GetGuid();
        object Update(int version) => new
        {
            version,
            legal_name = new { ar = "ريم عبدالله سعد القحطاني", en = "Reem Alqahtani" },
            birth_date = "2016-03-14",
            gender = "female",
            nationality = "SA",
            id_type = "national_id",
            id_number = id,
            address = "الملقا، الرياض",
        };
        var version = reem.GetProperty("version").GetInt32();
        var updated = await Flows.ReadAsync(await Flows.PutAsync(_api.Sis, $"/students/{studentId}", Update(version), s.Admin), HttpStatusCode.OK);
        Assert.Equal("الملقا، الرياض", updated.GetProperty("address").GetString());
        Assert.Equal("stale_version", Code(await Flows.ReadAsync(await Flows.PutAsync(_api.Sis, $"/students/{studentId}", Update(version), s.Admin), HttpStatusCode.Conflict)));
    }

    [Fact]
    public async Task Guardian_links_change_and_end_and_one_contact_stays_primary()
    {
        var s = await SetupAsync();
        var student = await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/students", Student("ليان الدوسري", ValidId(), grade: s.Grade5), s.Admin), HttpStatusCode.Created);
        var studentId = student.GetProperty("id").GetGuid();
        var fatherLink = student.GetProperty("guardians")[0];
        Assert.True(fatherLink.GetProperty("is_primary_contact").GetBoolean()); // الأول جهة الاتصال إن لم تُختر

        var withMother = await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, $"/students/{studentId}/guardians", new
        {
            name = new { ar = "هيا الدوسري" },
            phone = Flows.UniquePhone(),
            relationship = "mother",
            is_financially_responsible = true,
            is_authorized_pickup = true,
            is_primary_contact = true,
        }, s.Admin), HttpStatusCode.Created);
        var links = withMother.GetProperty("guardians").EnumerateArray().ToList();
        Assert.Equal(["mother", "father"], links.Select(l => l.GetProperty("relationship").GetString()));
        Assert.Equal([true, false], links.Select(l => l.GetProperty("is_primary_contact").GetBoolean()));

        Assert.Equal("already_linked", Code(await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, $"/students/{studentId}/guardians", new
        {
            profile_id = fatherLink.GetProperty("profile_id").GetGuid(),
            relationship = "father",
            is_financially_responsible = true,
            is_authorized_pickup = true,
            is_primary_contact = false,
        }, s.Admin), HttpStatusCode.Conflict)));

        var linkId = fatherLink.GetProperty("link_id").GetGuid();
        var changed = await Flows.ReadAsync(await Flows.PutAsync(_api.Sis, $"/students/{studentId}/guardians/{linkId}", new
        {
            relationship = "father",
            is_financially_responsible = false,
            is_authorized_pickup = false,
            is_primary_contact = false,
        }, s.Admin), HttpStatusCode.OK);
        Assert.False(changed.GetProperty("guardians").EnumerateArray().Single(l => l.GetProperty("link_id").GetGuid() == linkId)
            .GetProperty("is_authorized_pickup").GetBoolean());

        using var request = new HttpRequestMessage(HttpMethod.Delete, $"/students/{studentId}/guardians/{linkId}");
        request.Headers.Authorization = new("Bearer", s.Admin.AccessToken);
        var after = await Flows.ReadAsync(await _api.Sis.SendAsync(request), HttpStatusCode.OK);
        Assert.Equal("mother", Assert.Single(after.GetProperty("guardians").EnumerateArray()).GetProperty("relationship").GetString());
    }

    [Fact]
    public async Task Students_without_a_section_are_placed_by_capacity_and_can_move_between_sections()
    {
        var s = await SetupAsync();
        var g5C = await SectionAsync(s.Admin, s.Grade5, "5C", 2, "girls");
        var ids = new List<Guid>();
        for (var i = 0; i < 3; i++)
        {
            ids.Add((await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/students", Student($"طالبة {i}", ValidId(), grade: s.Grade5), s.Admin),
                HttpStatusCode.Created)).GetProperty("id").GetGuid());
        }

        var boy = (await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/students", Student("طالب", ValidId(), gender: "male", grade: s.Grade5), s.Admin),
            HttpStatusCode.Created)).GetProperty("id").GetGuid();
        Assert.Equal(4, (await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/academic/structure", s.Admin), HttpStatusCode.OK)).GetProperty("unplaced").GetInt32());

        var auto = await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/placements/auto", new { grade_id = s.Grade5 }, s.Admin), HttpStatusCode.OK);
        Assert.Equal((4, 0), (auto.GetProperty("placed").GetInt32(), auto.GetProperty("remaining").GetInt32()));
        var boyProfile = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, $"/students/{boy}", s.Admin), HttpStatusCode.OK);
        Assert.Equal(s.Section5B, boyProfile.GetProperty("enrollment").GetProperty("section_id").GetGuid()); // البنين للبنين

        // نقل طالبة إلى شعبة أخرى في صفها، وشعبة البنين ترفضها
        var moved = await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, $"/students/{ids[0]}/placement", new { section_id = g5C }, s.Admin), HttpStatusCode.OK);
        Assert.Equal("5C", moved.GetProperty("enrollment").GetProperty("section_code").GetString());
        Assert.Equal("section_gender_mismatch", Code(await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, $"/students/{ids[1]}/placement",
            new { section_id = s.Section5B }, s.Admin), HttpStatusCode.Conflict)));

        await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, $"/students/{ids[2]}/placement", new { section_id = g5C }, s.Admin), HttpStatusCode.OK);
        Assert.Equal("section_full", Code(await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, $"/students/{ids[1]}/placement",
            new { section_id = g5C }, s.Admin), HttpStatusCode.Conflict)));
        var section = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, $"/academic/sections/{g5C}", s.Admin), HttpStatusCode.OK);
        Assert.Contains(ids[0], section.GetProperty("students").EnumerateArray().Select(x => x.GetProperty("id").GetGuid()));
        Assert.Equal("capacity_below_enrolled", Code(await Flows.ReadAsync(await Flows.PutAsync(_api.Sis, $"/academic/sections/{g5C}",
            new { code = "5C", capacity = 1, gender = "girls" }, s.Admin), HttpStatusCode.Conflict)));
    }

    // ------------------------------------------------------------- الأحداث

    [Fact]
    public async Task Student_events_match_the_contract()
    {
        await using var connection = await new ConnectionFactory { Uri = new Uri(host.BrokerUri) }.CreateConnectionAsync();
        await using var channel = await connection.CreateChannelAsync();
        await channel.ExchangeDeclarePassiveAsync("sis.events");
        var capture = (await channel.QueueDeclareAsync($"contract.{Guid.NewGuid():N}", durable: false, exclusive: true, autoDelete: true)).QueueName;
        await channel.QueueBindAsync(capture, "sis.events", "student.#");

        var s = await SetupAsync();
        var created = await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/students", Student("طالبة", ValidId(), grade: s.Grade5,
            guardians:
            [
                Father(Flows.UniquePhone()),
                new { name = new { ar = "الأم" }, phone = Flows.UniquePhone(), relationship = "mother", is_financially_responsible = false, is_authorized_pickup = true, is_primary_contact = false },
            ]), s.Admin), HttpStatusCode.Created);
        var studentId = created.GetProperty("id").GetGuid();
        var link = created.GetProperty("guardians")[1].GetProperty("link_id").GetGuid();
        await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, $"/students/{studentId}/placement", new { section_id = s.Section5A }, s.Admin), HttpStatusCode.OK);
        await Flows.ReadAsync(await Flows.PutAsync(_api.Sis, $"/students/{studentId}/guardians/{link}",
            new { relationship = "mother", is_financially_responsible = true, is_authorized_pickup = true, is_primary_contact = false }, s.Admin), HttpStatusCode.OK);
        using (var request = new HttpRequestMessage(HttpMethod.Delete, $"/students/{studentId}/guardians/{link}"))
        {
            request.Headers.Authorization = new("Bearer", s.Admin.AccessToken);
            await Flows.ReadAsync(await _api.Sis.SendAsync(request), HttpStatusCode.OK);
        }

        var expected = new[] { "StudentRegistered", "GuardianLinked", "GuardianLinked", "StudentPlacementChanged", "GuardianLinkUpdated", "GuardianUnlinked" };
        var seen = new List<(string Type, int Version)>();
        var deadline = DateTime.UtcNow.AddSeconds(20);
        while (seen.Count < expected.Length && DateTime.UtcNow < deadline)
        {
            if (await channel.BasicGetAsync(capture, autoAck: true) is not { } delivery)
            {
                await Task.Delay(100);
                continue;
            }

            var json = JsonNode.Parse(Encoding.UTF8.GetString(delivery.Body.Span))!;
            if ((string?)json["tenant_id"] != s.School.TenantId.ToString())
            {
                continue;
            }

            var type = (string)json["event_type"]!;
            Assert.True(Contract.Messages.TryGetValue(type, out var message), $"{type} is not in the catalog.");
            Assert.Equal(message.Address, delivery.RoutingKey);
            Assert.True(message.Validate(json, out var errors), $"{type}: {errors}\n{json.ToJsonString()}");
            Assert.Equal(studentId.ToString(), (string?)json["aggregate"]!["id"]);
            seen.Add((type, (int)json["aggregate"]!["version"]!));
        }

        Assert.Equal(expected, seen.OrderBy(x => x.Version).Select(x => x.Type));
        Assert.Equal(Enumerable.Range(1, expected.Length), seen.Select(x => x.Version).Order()); // إصدار يزيد بواحد مع كل حدث
    }

    [Fact]
    public async Task A_new_profile_in_the_core_is_published_with_its_name()
    {
        await using var connection = await new ConnectionFactory { Uri = new Uri(host.BrokerUri) }.CreateConnectionAsync();
        await using var channel = await connection.CreateChannelAsync();
        await channel.ExchangeDeclarePassiveAsync("core.events");
        var capture = (await channel.QueueDeclareAsync($"contract.{Guid.NewGuid():N}", durable: false, exclusive: true, autoDelete: true)).QueueName;
        await channel.QueueBindAsync(capture, "core.events", "profile.#");

        var school = await _api.CreateSchoolAsync();
        await _api.ResolveGuardianAsync(school.TenantId, Flows.UniquePhone(), Guid.NewGuid().ToString(), "ولي أمر الحدث");
        var deadline = DateTime.UtcNow.AddSeconds(15);
        while (DateTime.UtcNow < deadline)
        {
            if (await channel.BasicGetAsync(capture, autoAck: true) is not { } delivery)
            {
                await Task.Delay(100);
                continue;
            }

            var json = JsonNode.Parse(Encoding.UTF8.GetString(delivery.Body.Span))!;
            if ((string?)json["tenant_id"] != school.TenantId.ToString())
            {
                continue;
            }

            Assert.True(Contract.Messages["ProfileActivated"].Validate(json, out var errors), $"{errors}\n{json.ToJsonString()}");
            Assert.Equal("guardian", (string?)json["data"]!["kind"]);
            Assert.Equal("ولي أمر الحدث", (string?)json["data"]!["display_name"]!["ar"]);
            return;
        }

        Assert.Fail("ProfileActivated was not published.");
    }

    [Fact]
    public async Task A_tenantless_person_update_renames_the_teacher_in_every_school_and_an_older_one_is_ignored()
    {
        var s = await SetupAsync();
        var (email, _) = await _api.InvitedStaffAsync(s.Admin, "teacher", kind: "teacher");
        await EventuallyAsync(
            async () => await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/academic/teachers", s.Admin), HttpStatusCode.OK),
            t => t.GetArrayLength() == 1);
        var personId = (await Flows.ReadAsync(await Flows.GetAsync(_api.Core, "/staff", s.Admin), HttpStatusCode.OK))
            .EnumerateArray().Single(m => m.GetProperty("email").GetString() == email).GetProperty("person_id").GetGuid();

        async Task PublishAsync(int version, string name)
        {
            var id = Guid.CreateVersion7();
            var body = JsonSerializer.Serialize(new
            {
                event_id = id,
                event_type = "PersonUpdated",
                schema_version = 1,
                producer = "core",
                occurred_at = DateTimeOffset.UtcNow,
                tenant_id = (Guid?)null,
                aggregate = new { type = "Person", id = personId.ToString(), version },
                correlation_id = Guid.CreateVersion7(),
                traceparent = $"00-{System.Diagnostics.ActivityTraceId.CreateRandom().ToHexString()}-{System.Diagnostics.ActivitySpanId.CreateRandom().ToHexString()}-01",
                data = new { person_id = personId, display_name = new { ar = name }, preferred_locale = "ar", status = "active" },
            });
            Assert.True(Contract.Messages["PersonUpdated"].Validate(JsonNode.Parse(body)!, out var errors), errors);
            await new Broker(host).PublishAsync("person.PersonUpdated.v1", body, id.ToString());
        }

        string? Name(JsonElement teachers) => teachers[0].GetProperty("name").GetProperty("ar").GetString();
        await PublishAsync(1000, "أ. منى الزهراني");
        var renamed = await EventuallyAsync(
            async () => await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/academic/teachers", s.Admin), HttpStatusCode.OK),
            t => Name(t) == "أ. منى الزهراني");
        Assert.Equal("أ. منى الزهراني", Name(renamed));

        await PublishAsync(999, "اسم قديم");
        await Task.Delay(1500);
        Assert.Equal("أ. منى الزهراني", Name(await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/academic/teachers", s.Admin), HttpStatusCode.OK)));
    }

    [Fact]
    public async Task The_core_creates_a_student_profile_once_per_idempotency_key()
    {
        var school = await _api.CreateSchoolAsync();
        var service = await _api.ServiceAsync();
        async Task<HttpResponseMessage> Create(string key, string name)
        {
            using var request = new HttpRequestMessage(HttpMethod.Post, $"/tenants/{school.TenantId}/profiles")
            {
                Content = JsonContent.Create(new { kind = "student", display_name = new { ar = name } }, options: Flows.Json),
            };
            request.Headers.Authorization = new("Bearer", service.AccessToken);
            request.Headers.Add("Idempotency-Key", key);
            return await _api.Core.SendAsync(request);
        }

        var key = Guid.NewGuid().ToString();
        var first = await Flows.ReadAsync(await Create(key, "سارة"), HttpStatusCode.Created);
        var again = await Flows.ReadAsync(await Create(key, "سارة"), HttpStatusCode.Created);
        Assert.Equal(first.GetProperty("profile_id").GetGuid(), again.GetProperty("profile_id").GetGuid());
        Assert.Equal("idempotency_key_reused", Code(await Flows.ReadAsync(await Create(key, "نورة"), HttpStatusCode.UnprocessableEntity)));
        await Flows.ReadAsync(await Create(Guid.NewGuid().ToString(), ""), HttpStatusCode.BadRequest);
    }
}
