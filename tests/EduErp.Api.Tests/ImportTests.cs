using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using ClosedXML.Excel;
using EduErp.Sis.Students.Import;

namespace EduErp.Api.Tests;

/// <summary>
/// الشريحة 1أ، المرحلة 2: ملف فيه أخطاء معروفة يُرفض بتقريرها ولا يُكتب منه شيء، والسليم يُستورد كله.
/// ومعه ما تقدمه النواة له: ملفات بالدفعة.
/// </summary>
public sealed class ImportTests(ApiHost host)
{
    private readonly Flows _api = new(host);

    private static readonly string[] Headers =
        ["اسم الطالب", "الاسم بالإنجليزية", "رقم الهوية", "الجنسية", "تاريخ الميلاد", "الجنس", "الصف", "الفصل", "ولي الأمر", "القرابة", "الجوال", "البريد الإلكتروني", "ملاحظات"];

    private static string[] Row(string name, string id, string phone, string nationality = "سعودية", string birth = "2016-03-14", string gender = "أنثى",
        string grade = "الخامس الابتدائي", string section = "", string en = "Student", string guardian = "عبدالله القحطاني", string relation = "أب", string email = "") =>
        [name, en, id, nationality, birth, gender, grade, section, guardian, relation, phone, email, "—"];

    private static string Local(string phone) => "0" + phone[4..];

    private static byte[] Workbook(IEnumerable<object[]> rows, string[]? headers = null)
    {
        using var workbook = new XLWorkbook();
        var sheet = workbook.AddWorksheet("Sheet1");
        var line = 1;
        foreach (var row in rows.Prepend(headers ?? Headers))
        {
            for (var i = 0; i < row.Length; i++)
            {
                sheet.Cell(line, i + 1).Value = row[i] switch
                {
                    DateTime d => d,
                    double n => n,
                    var other => (string)other,
                };
            }

            line++;
        }

        using var stream = new MemoryStream();
        workbook.SaveAs(stream);
        return stream.ToArray();
    }

    private async Task<HttpResponseMessage> UploadAsync(byte[] file, Session session, string name = "students.xlsx")
    {
        using var content = new MultipartFormDataContent();
        var part = new ByteArrayContent(file);
        part.Headers.ContentType = new MediaTypeHeaderValue(WorkbookWriter.ContentType);
        content.Add(part, "file", name);
        using var request = new HttpRequestMessage(HttpMethod.Post, "/imports/students") { Content = content };
        request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", session.AccessToken);
        return await _api.Sis.SendAsync(request);
    }

    private async Task<(School School, Session Admin)> SchoolAsync()
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        await Academy.OpenYearAsync(_api, admin, "2026-2027");
        return (school, admin);
    }

    private Task<long> StudentsAsync(School school) => host.SisDb.ScalarAsync($"SELECT count(*) FROM student.student WHERE tenant_id = '{school.TenantId}'");

    private static List<string> Codes(JsonElement import, int row) =>
        [.. import.GetProperty("issues").EnumerateArray().Where(i => i.GetProperty("row").GetInt32() == row).Select(i => i.GetProperty("code").GetString()!)];

    // ------------------------------------------------------------- الملف

    [Fact]
    public async Task A_file_with_known_errors_is_refused_with_a_report_and_the_corrected_one_is_imported_whole()
    {
        var (school, admin) = await SchoolAsync();
        var family = Flows.UniquePhone();
        var taken = RegistrationTests.ValidId();
        var twice = RegistrationTests.ValidId();
        var registered = RegistrationTests.ValidId();
        await Flows.ReadAsync(await UploadAndCommitAsync(
            [Row("نورة العتيبي", registered, Local(Flows.UniquePhone())), Row("لمى الحربي", taken, Local(Flows.UniquePhone()))], admin), HttpStatusCode.OK);

        object[][] rows =
        [
            Row("ريم القحطاني", RegistrationTests.ValidId(), Local(family), section: "5A"),                                    // 2 سليم
            Row("فهد القحطاني", RegistrationTests.ValidId(), Local(family), gender: "ذكر", birth: "1437/06/05", en: ""),      // 3 تحذيران
            Row("سارة", "2" + RegistrationTests.ValidId()[1..], Local(Flows.UniquePhone())),                                   // 4 هوية سعودي تبدأ بـ 2
            Row("طالبة أخرى", taken, Local(Flows.UniquePhone()), birth: "2015-01-01"),                                        // 5 هوية طالب آخر
            Row("منى", RegistrationTests.ValidId(), Local(Flows.UniquePhone()), grade: "الثالث المتوسط ب"),                    // 6 صف غير موجود
            Row("هند", RegistrationTests.ValidId(), ""),                                                                       // 7 بلا جوال
            Row("ليان", RegistrationTests.ValidId(), Local(Flows.UniquePhone()), birth: "2016-13-40"),                         // 8 تاريخ
            Row("جود", twice, Local(Flows.UniquePhone())),                                                                     // 9 مكرر
            Row("جنى", twice, Local(Flows.UniquePhone())),                                                                     // 10 مكرر
            Row("خالد", RegistrationTests.ValidId(), Local(Flows.UniquePhone()), gender: "ذكر", section: "5A"),               // 11 شعبة بنات
            Row("نورة العتيبي", registered, Local(Flows.UniquePhone())),                                                         // 12 مسجّلة من قبل
        ];
        var import = await Flows.ReadAsync(await UploadAsync(Workbook(rows), admin), HttpStatusCode.Created);
        var id = import.GetProperty("id").GetGuid();
        Assert.Equal((11, 1, 1, 8, 1), (import.GetProperty("total").GetInt32(), import.GetProperty("ready").GetInt32(),
            import.GetProperty("warnings").GetInt32(), import.GetProperty("errors").GetInt32(), import.GetProperty("skipped").GetInt32()));
        Assert.Equal(["no_english_name", "hijri_converted"], Codes(import, 3));
        Assert.Equal(["invalid_id_number"], Codes(import, 4));
        Assert.Equal(["id_taken"], Codes(import, 5));
        Assert.Equal(["unknown_grade"], Codes(import, 6));
        Assert.Equal(["guardian_without_phone"], Codes(import, 7));
        Assert.Equal(["invalid_date"], Codes(import, 8));
        Assert.Equal(["duplicate_in_file"], Codes(import, 9));
        Assert.Equal(["duplicate_in_file"], Codes(import, 10));
        Assert.Equal(["section_gender_mismatch"], Codes(import, 11));
        Assert.Equal("error", import.GetProperty("issues")[0].GetProperty("severity").GetString()); // الأخطاء أولًا
        Assert.Equal(12, import.GetProperty("columns").EnumerateArray().Select((c, i) => i)
            .Count(i => import.GetProperty("mapping").EnumerateArray().Any(m => m.GetProperty("column") is { ValueKind: JsonValueKind.Number } n && n.GetInt32() == i)));

        // لا شيء منه يُكتب
        Assert.Equal("import_has_errors", RegistrationTests.Code(await Flows.ReadAsync(
            await Flows.PostAsync(_api.Sis, $"/imports/students/{id}/commit", new { }, admin), HttpStatusCode.Conflict)));
        Assert.Equal(2, await StudentsAsync(school));

        // ملف الأخطاء: الصفوف كلها، والمشكلة في آخر الصف، ويُصحَّح ويُرفع نفسه
        var report = await (await Flows.GetAsync(_api.Sis, $"/imports/students/{id}/report?locale=ar", admin)).Content.ReadAsByteArrayAsync();
        using var workbook = new XLWorkbook(new MemoryStream(report));
        var sheet = workbook.Worksheet(1);
        Assert.Equal("نتيجة الفحص", sheet.Cell(1, 14).GetString());
        Assert.Contains("لا يبدأ بـ 1", sheet.Cell(4, 14).GetString(), StringComparison.Ordinal);
        Assert.Equal("#FFFCE8E6", "#" + sheet.Cell(4, 3).Style.Fill.BackgroundColor.Color.ToArgb().ToString("X8", System.Globalization.CultureInfo.InvariantCulture));
        sheet.Cell(4, 3).SetValue(RegistrationTests.ValidId());
        sheet.Cell(5, 3).SetValue(RegistrationTests.ValidId());
        sheet.Cell(6, 7).SetValue("G9");
        sheet.Cell(7, 11).SetValue(Local(Flows.UniquePhone()));
        sheet.Cell(8, 5).SetValue("14/03/2016");
        sheet.Cell(9, 3).SetValue(RegistrationTests.ValidId());
        sheet.Cell(11, 8).SetValue("5B");
        using var corrected = new MemoryStream();
        workbook.SaveAs(corrected);

        var again = await Flows.ReadAsync(await UploadAsync(corrected.ToArray(), admin), HttpStatusCode.Created);
        Assert.Equal((0, 1), (again.GetProperty("errors").GetInt32(), again.GetProperty("skipped").GetInt32()));
        var done = await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, $"/imports/students/{again.GetProperty("id").GetGuid()}/commit", new { }, admin), HttpStatusCode.OK);
        Assert.Equal("completed", done.GetProperty("status").GetString());
        Assert.Equal(12, await StudentsAsync(school));

        // الأخوان بولي أمر واحد، وريم في شعبتها، والأرقام متتالية بترتيب الملف
        var reem = (await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, "/students?q=" + Uri.EscapeDataString("ريم"), admin), HttpStatusCode.OK)).GetProperty("items")[0];
        Assert.Equal("5A", reem.GetProperty("section_code").GetString());
        Assert.Equal("2026-0003", reem.GetProperty("student_number").GetString());
        var profile = await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, $"/students/{reem.GetProperty("id").GetGuid()}", admin), HttpStatusCode.OK);
        Assert.Equal(["ريم القحطاني", "فهد القحطاني"], profile.GetProperty("siblings").EnumerateArray().Select(s => s.GetProperty("legal_name").GetProperty("ar").GetString()!).Order(StringComparer.Ordinal));

        // إعادة الاعتماد لا تكرر، وبيانات الصفوف لا تبقى بعده
        await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, $"/imports/students/{again.GetProperty("id").GetGuid()}/commit", new { }, admin), HttpStatusCode.OK);
        Assert.Equal(12, await StudentsAsync(school));
        Assert.Equal(0, await host.SisDb.ScalarAsync($"SELECT count(*) FROM student.import_row WHERE import_id = '{again.GetProperty("id").GetGuid()}'"));
    }

    private async Task<HttpResponseMessage> UploadAndCommitAsync(object[][] rows, Session admin)
    {
        var import = await Flows.ReadAsync(await UploadAsync(Workbook(rows), admin), HttpStatusCode.Created);
        Assert.True(import.GetProperty("errors").GetInt32() == 0, import.GetProperty("issues").GetRawText());
        return await Flows.PostAsync(_api.Sis, $"/imports/students/{import.GetProperty("id").GetGuid()}/commit", new { }, admin);
    }

    [Fact]
    public async Task Sections_that_exist_only_in_the_file_are_created_after_review()
    {
        var (school, admin) = await SchoolAsync();
        string[] New(string name, string gender, string grade, string section) =>
            Row(name, RegistrationTests.ValidId(), Local(Flows.UniquePhone()), gender: gender, grade: grade, section: section);
        object[][] rows =
        [
            New("ريم", "أنثى", "الخامس الابتدائي", "أ"), New("هند", "أنثى", "الخامس الابتدائي", "ا"), // «أ» و«ا» شعبة واحدة
            New("فهد", "ذكر", "السادس الابتدائي", "أ"), New("سعد", "ذكر", "السادس الابتدائي", "6C"), New("منى", "أنثى", "السادس الابتدائي", "6C"),
            New("نورة", "أنثى", "الخامس الابتدائي", "5A"),
        ];
        var import = await Flows.ReadAsync(await UploadAsync(Workbook(rows), admin), HttpStatusCode.Created);
        var path = $"/imports/students/{import.GetProperty("id").GetGuid()}";
        Assert.Equal(5, import.GetProperty("errors").GetInt32()); // لا شيء يُنشأ قبل الطلب
        Assert.Equal([("G5-أ", 2, "girls"), ("6C", 2, "mixed"), ("G6-أ", 1, "boys")], import.GetProperty("missing_sections").EnumerateArray()
            .Select(s => (s.GetProperty("code").GetString()!, s.GetProperty("students").GetInt32(), s.GetProperty("gender").GetString()!)).Order(Comparer<(string, int, string)>.Create((a, b) => b.Item2 != a.Item2 ? b.Item2 - a.Item2 : string.CompareOrdinal(b.Item1, a.Item1))));

        Assert.Equal("capacity_below_enrolled", RegistrationTests.Code(await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, path + "/sections", new { capacity = 1 }, admin), HttpStatusCode.Conflict)));
        var ready = await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, path + "/sections", new { capacity = 30 }, admin), HttpStatusCode.OK);
        Assert.Equal((0, 0), (ready.GetProperty("errors").GetInt32(), ready.GetProperty("missing_sections").GetArrayLength()));
        await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, path + "/commit", new { }, admin), HttpStatusCode.OK);
        Assert.Equal(6, await host.SisDb.ScalarAsync($"SELECT count(section_id) FROM student.placement WHERE tenant_id = '{school.TenantId}'"));
        Assert.Equal(2, await host.SisDb.ScalarAsync($"SELECT count(*) FROM student.placement p JOIN academic.section s ON s.id = p.section_id WHERE s.tenant_id = '{school.TenantId}' AND s.code = 'G5-أ' AND s.capacity = 30"));
        Assert.Equal(HttpStatusCode.Conflict, (await Flows.PostAsync(_api.Sis, path + "/sections", new { }, admin)).StatusCode); // بعد الاستيراد لا
    }

    /// <summary>بلا تحديث الإحصاءات مع الاستيراد يقدّر المخطِّط المدرسة بصف واحد، فتبطؤ شاشاتها. وجده اختبار الأحمال.</summary>
    [Fact]
    public async Task The_planner_knows_the_size_of_a_school_right_after_its_import()
    {
        var (school, admin) = await SchoolAsync();
        var rows = Enumerable.Range(0, 240).Select(_ => (object[])Row("ريم", RegistrationTests.ValidId(), Local(Flows.UniquePhone()))).ToArray();
        await Flows.ReadAsync(await UploadAndCommitAsync(rows, admin), HttpStatusCode.OK);

        var plan = string.Join('\n', await host.SisDb.QueryAsync($"EXPLAIN (FORMAT JSON) SELECT * FROM student.student WHERE tenant_id = '{school.TenantId}'", r => r.GetString(0)));
        var estimated = JsonDocument.Parse(plan).RootElement[0].GetProperty("Plan").GetProperty("Plan Rows").GetInt32();
        Assert.InRange(estimated, 120, 480);
    }

    [Fact]
    public async Task Cells_are_read_as_excel_keeps_them_and_unknown_columns_wait_for_mapping()
    {
        var (school, admin) = await SchoolAsync();
        var phone = Flows.UniquePhone();
        // الهوية والجوال عددان ضاع صفر الثاني، والتاريخ تاريخ Excel، والأرقام عربية، وعمود الجوال باسم لا نعرفه
        string[] headers = [.. Headers];
        headers[10] = "تليفون البيت";
        var id = RegistrationTests.ValidId('2');
        object[] row = [.. Row("كريم مصطفى", "", "", nationality: "مصري", gender: "ذكر")];
        row[2] = double.Parse(id, System.Globalization.CultureInfo.InvariantCulture);
        row[4] = new DateTime(2016, 3, 14);
        row[10] = double.Parse(phone[4..], System.Globalization.CultureInfo.InvariantCulture);
        object[] second = Row("مريم مصطفى", "A١٢٣٤٥٦٧", "٠" + phone[4..].Aggregate("", (s, c) => s + (char)('٠' + (c - '0'))), nationality: "EG", grade: "خامس ابتدائي");

        var import = await Flows.ReadAsync(await UploadAsync(Workbook([row, second], headers), admin), HttpStatusCode.Created);
        Assert.Equal("guardian_phone", Assert.Single(import.GetProperty("missing_fields").EnumerateArray()).GetString());
        var url = $"/imports/students/{import.GetProperty("id").GetGuid()}";
        Assert.Equal("import_has_errors", RegistrationTests.Code(await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, $"{url}/commit", new { }, admin), HttpStatusCode.Conflict)));

        var mapping = import.GetProperty("mapping").EnumerateArray()
            .Select(m => new { field = m.GetProperty("field").GetString(), column = m.GetProperty("column") is { ValueKind: JsonValueKind.Number } n ? n.GetInt32() : (int?)null })
            .Where(m => m.field != "guardian_phone").Append(new { field = (string?)"guardian_phone", column = (int?)10 });
        await Flows.ReadAsync(await Flows.PutAsync(_api.Sis, $"{url}/mapping", new { mapping = new[] { new { field = "name_ar", column = 99 } } }, admin), HttpStatusCode.BadRequest);
        import = await Flows.ReadAsync(await Flows.PutAsync(_api.Sis, $"{url}/mapping", new { mapping }, admin), HttpStatusCode.OK);
        Assert.True(import.GetProperty("ready").GetInt32() == 2, import.GetProperty("issues").GetRawText());
        await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, $"{url}/commit", new { }, admin), HttpStatusCode.OK);

        var types = await host.SisDb.QueryAsync($"SELECT id_type || ' ' || id_number || ' ' || birth_date FROM student.student WHERE tenant_id = '{school.TenantId}' ORDER BY student_number", r => r.GetString(0));
        Assert.Equal([$"iqama {id} 2016-03-14", "passport A1234567 2016-03-14"], types);
        Assert.Equal(1, await host.SisDb.ScalarAsync($"SELECT count(DISTINCT guardian_profile_id) FROM student.guardian_link WHERE tenant_id = '{school.TenantId}'"));
    }

    [Fact]
    public async Task The_template_of_the_school_is_accepted_back_and_other_files_are_not()
    {
        var (_, admin) = await SchoolAsync();
        foreach (var (locale, grade, gender, relation, country) in new[] { ("ar", "الخامس الابتدائي", "أنثى", "أم", "السعودية"), ("en", "Grade 5", "Female", "Mother", "Saudi Arabia") })
        {
            var bytes = await (await Flows.GetAsync(_api.Sis, $"/imports/students/template?locale={locale}", admin)).Content.ReadAsByteArrayAsync();
            using var workbook = new XLWorkbook(new MemoryStream(bytes));
            var sheet = workbook.Worksheet(1);
            var values = new Dictionary<string, string>
            {
                ["name_ar"] = "ريم القحطاني",
                ["name_en"] = "Reem",
                ["id_number"] = RegistrationTests.ValidId(),
                ["nationality"] = country,
                ["birth_date"] = "2016-03-14",
                ["gender"] = gender,
                ["grade"] = grade,
                ["section"] = "5A",
                ["guardian_name"] = "هند",
                ["guardian_relationship"] = relation,
                ["guardian_phone"] = Local(Flows.UniquePhone()),
            };
            for (var i = 0; i < ImportFields.All.Count; i++)
            {
                if (values.TryGetValue(ImportFields.All[i].Code, out var value))
                {
                    sheet.Cell(2, i + 1).SetValue(value);
                }
            }

            using var filled = new MemoryStream();
            workbook.SaveAs(filled);
            var import = await Flows.ReadAsync(await UploadAsync(filled.ToArray(), admin), HttpStatusCode.Created);
            Assert.True(import.GetProperty("ready").GetInt32() == 1, import.GetProperty("issues").GetRawText());
            Assert.Empty(import.GetProperty("missing_fields").EnumerateArray());
        }

        Assert.Equal("import_file_unreadable", RegistrationTests.Code(await Flows.ReadAsync(await UploadAsync("name,id"u8.ToArray(), admin), HttpStatusCode.Conflict)));
        Assert.Equal("import_file_empty", RegistrationTests.Code(await Flows.ReadAsync(await UploadAsync(Workbook([]), admin), HttpStatusCode.Conflict)));
        Assert.Equal("import_file_too_large", RegistrationTests.Code(await Flows.ReadAsync(await UploadAsync(new byte[WorkbookReader.MaxBytes + 1], admin), HttpStatusCode.Conflict)));
    }

    [Fact]
    public async Task An_import_belongs_to_its_school_and_needs_the_permission()
    {
        var (_, admin) = await SchoolAsync();
        var import = await Flows.ReadAsync(await UploadAsync(Workbook([Row("ريم", RegistrationTests.ValidId(), Local(Flows.UniquePhone()))]), admin), HttpStatusCode.Created);
        var (_, other) = await SchoolAsync();
        var url = $"/imports/students/{import.GetProperty("id").GetGuid()}";
        Assert.Equal(HttpStatusCode.NotFound, (await Flows.GetAsync(_api.Sis, url, other)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await Flows.GetAsync(_api.Sis, $"{url}/report", other)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await Flows.PostAsync(_api.Sis, $"{url}/commit", new { }, other)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await _api.Sis.SendAsync(Delete(url, other))).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized, (await Flows.GetAsync(_api.Sis, url)).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await _api.Sis.SendAsync(Delete(url, admin))).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await Flows.GetAsync(_api.Sis, url, admin)).StatusCode);
    }

    private static HttpRequestMessage Delete(string url, Session session)
    {
        var request = new HttpRequestMessage(HttpMethod.Delete, url);
        request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", session.AccessToken);
        return request;
    }

    [Theory]
    [InlineData("0551234567", "+966551234567")]
    [InlineData("551234567", "+966551234567")]
    [InlineData("00966 55 123 4567", "+966551234567")]
    [InlineData("966551234567", "+966551234567")]
    [InlineData("+20 100 123 4567", "+201001234567")]
    [InlineData("0112345678", null)]
    [InlineData("05512345", null)]
    public void Phones_become_international(string written, string? expected) => Assert.Equal(expected, ImportRowParser.Phone(written));

    [Theory]
    [InlineData("2016-03-14", "2016-03-14", false)]
    [InlineData("14/3/2016", "2016-03-14", false)]
    [InlineData("1437/06/05", "2016-03-14", true)]
    [InlineData("05-06-1437", "2016-03-14", true)]
    [InlineData("2016-02-30", null, false)]
    [InlineData("14/3/16", null, false)]
    public void Dates_are_gregorian_or_hijri(string written, string? expected, bool hijri)
    {
        var parsed = ImportRowParser.ParseDate(written);
        Assert.Equal(expected, parsed?.Date.ToString("yyyy-MM-dd", System.Globalization.CultureInfo.InvariantCulture));
        Assert.Equal(hijri, parsed?.Hijri ?? false);
    }

    // ------------------------------------------------------------- النواة

    private async Task<HttpResponseMessage> ImportProfilesAsync(Guid tenant, object body, string? key, string scope = "core.profiles.write")
    {
        using var request = new HttpRequestMessage(HttpMethod.Post, $"/tenants/{tenant}/profiles/import") { Content = JsonContent.Create(body, options: Flows.Json) };
        request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", (await _api.ServiceAsync(scope)).AccessToken);
        if (key is not null)
        {
            request.Headers.Add("Idempotency-Key", key);
        }

        return await _api.Core.SendAsync(request);
    }

    private static object Guardian(string @ref, params (string Kind, string Value)[] identifiers) =>
        new { @ref, kind = "guardian", display_name = new { ar = "ولي أمر" }, identifiers = identifiers.Select(i => new { kind = i.Kind, value = i.Value }) };

    [Fact]
    public async Task Profiles_are_created_in_one_batch_that_can_be_repeated()
    {
        var school = await _api.CreateSchoolAsync();
        var (phone, profile, _) = await _api.GuardianAsync(school);
        var (elsewhere, _, _) = await _api.GuardianAsync(await _api.CreateSchoolAsync());
        var shared = Flows.UniquePhone();
        object body(bool dry) => new
        {
            dry_run = dry,
            items = new object[]
            {
                new { @ref = "s:1", kind = "student", display_name = new { ar = "ريم" } },
                Guardian("g:known", ("phone", phone)),
                Guardian("g:elsewhere", ("phone", elsewhere)),
                Guardian("g:a", ("phone", shared)),
                Guardian("g:b", ("phone", shared), ("email", Flows.UniqueEmail("b"))),
            },
        };

        // التجربة لا تكتب، ولا تكشف ولي أمر مدرسة أخرى
        var people = await host.CoreDb.ScalarAsync($"SELECT count(*) FROM identity.profile WHERE tenant_id = '{school.TenantId}'");
        var dry = (await Flows.ReadAsync(await ImportProfilesAsync(school.TenantId, body(true), null), HttpStatusCode.OK)).GetProperty("items");
        Assert.Equal(["new_in_school", "matched_verified", "new_in_school", "new_in_school", "new_in_school"], dry.EnumerateArray().Select(i => i.GetProperty("outcome").GetString()));
        Assert.Equal(profile, dry[1].GetProperty("profile_id").GetGuid());
        Assert.Equal(people, await host.CoreDb.ScalarAsync($"SELECT count(*) FROM identity.profile WHERE tenant_id = '{school.TenantId}'"));

        await Flows.ReadAsync(await ImportProfilesAsync(school.TenantId, body(false), null), HttpStatusCode.BadRequest); // المفتاح إلزامي
        var key = Guid.NewGuid().ToString();
        var b = body(false);
        var first = (await Flows.ReadAsync(await ImportProfilesAsync(school.TenantId, b, key), HttpStatusCode.OK)).GetProperty("items");
        Assert.Equal(["created", "matched_verified", "matched_verified", "created", "matched_in_tenant"], first.EnumerateArray().Select(i => i.GetProperty("outcome").GetString()));
        Assert.Equal(first[3].GetProperty("profile_id").GetGuid(), first[4].GetProperty("profile_id").GetGuid());
        Assert.Equal(people + 3, await host.CoreDb.ScalarAsync($"SELECT count(*) FROM identity.profile WHERE tenant_id = '{school.TenantId}'"));
        var second = (await Flows.ReadAsync(await ImportProfilesAsync(school.TenantId, b, key), HttpStatusCode.OK)).GetProperty("items");
        Assert.Equal(first.EnumerateArray().Select(i => i.GetProperty("profile_id").GetGuid()), second.EnumerateArray().Select(i => i.GetProperty("profile_id").GetGuid()));
    }

    [Fact]
    public async Task A_batch_with_a_conflict_writes_nothing()
    {
        var school = await _api.CreateSchoolAsync();
        var (phoneA, _, _) = await _api.GuardianAsync(school);
        var (login, _) = await _api.SchoolAdminAsync(school); // بريد موثّق لشخص آخر
        var people = await host.CoreDb.ScalarAsync($"SELECT count(*) FROM identity.profile WHERE tenant_id = '{school.TenantId}'");
        var body = new { items = new[] { new { @ref = "s:1", kind = "student", display_name = new { ar = "ريم" } }, Guardian("g:x", ("phone", phoneA), ("email", login)) } };
        var problem = await Flows.ReadAsync(await ImportProfilesAsync(school.TenantId, body, Guid.NewGuid().ToString()), HttpStatusCode.Conflict);
        Assert.Equal("conflicting_identifiers", RegistrationTests.Code(problem));
        Assert.Equal("g:x", Assert.Single(problem.GetProperty("refs").EnumerateArray()).GetString());
        Assert.Equal(people, await host.CoreDb.ScalarAsync($"SELECT count(*) FROM identity.profile WHERE tenant_id = '{school.TenantId}'"));
    }

    [Fact]
    public async Task Usage_is_kept_per_day_and_a_repeat_replaces_it()
    {
        var school = await _api.CreateSchoolAsync();
        async Task<HttpResponseMessage> Put(string metric, string day, object body, string scope = "core.usage.write", Guid? tenant = null)
        {
            using var request = new HttpRequestMessage(HttpMethod.Put, $"/tenants/{tenant ?? school.TenantId}/usage/{metric}/{day}") { Content = JsonContent.Create(body, options: Flows.Json) };
            request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", (await _api.ServiceAsync(scope)).AccessToken);
            return await _api.Core.SendAsync(request);
        }

        Assert.Equal(HttpStatusCode.NoContent, (await Put("enrolled_students", "2026-12-20", new { value = "1043" })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await Put("enrolled_students", "2026-12-20", new { value = "1044" })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await Put("enrolled_students", "2026-12-21", new { value = "1050" })).StatusCode);
        Assert.Equal(["2026-12-20 1044", "2026-12-21 1050"], await host.CoreDb.QueryAsync(
            $"SELECT measured_on || ' ' || trim_scale(value) FROM commerce.usage_snapshot WHERE tenant_id = '{school.TenantId}' ORDER BY measured_on", r => r.GetString(0)));

        Assert.Equal(HttpStatusCode.BadRequest, (await Put("enrolled_students", "2026-12-20", new { value = "-1" })).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await Put("active_vehicles", "2026-12-20", new { value = "3" })).StatusCode); // عدّاد منتج آخر
        Assert.Equal(HttpStatusCode.Forbidden, (await Put("enrolled_students", "2026-12-20", new { value = "3" }, "core.profiles.write")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await Put("enrolled_students", "2026-12-20", new { value = "3" }, tenant: Guid.NewGuid())).StatusCode);
    }
}
