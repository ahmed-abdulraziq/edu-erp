using System.IO.Compression;
using System.Net;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;
using System.Text.RegularExpressions;
using EduErp.Platform.Auth;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Api.Tests;

/// <summary>
/// موظف قُصر على فرع لا يرى الفرع الآخر في أي شاشة ولا تقرير. مدرسة بفرعين وفي كل قسم منها بيانات من الفرعين، ومعها ما يعبر بينهما:
/// أسرة لها ابنة في كل فرع، وطالبتان انتقلتا. كل اسم في الفرع البعيد فيه كلمة لا ترد في غيره، والاختبار يقرأ النقاط من الخدمة نفسها،
/// فنقطة تضاف غدًا تدخل فيه دون أن يعدّله أحد.
/// </summary>
public sealed partial class CampusTests(ApiHost host) : ResultsTestBase(host)
{
    private const string FarStudent = "زبرجد";
    private const string FarGuardian = "فيروزج";
    private static readonly byte[] Pdf = Encoding.ASCII.GetBytes("%PDF-1.4\n1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n2 0 obj\n<< /Type /Pages /Kids [] /Count 0 >>\nendobj\ntrailer << /Root 1 0 R >>\n%%EOF");
    private static readonly SemaphoreSlim Gate = new(1, 1);
    private static World? _world;

    [GeneratedRegex(@"\{([a-zA-Z]+)(:[a-z]+)?\}")]
    private static partial Regex Placeholder();

    [GeneratedRegex(@"\\u([0-9a-fA-F]{4})")]
    private static partial Regex Escaped();

    /// <summary>Near وFar: معرّفات كل فرع باسمها في مسارات النقاط.</summary>
    private sealed record World(Setup S, Guid Year, Session NearAdmin, Session NearNurse, Session FarAdmin, Dictionary<string, string> Near, Dictionary<string, string> Far, List<string> FarNumbers, Guid Mixed, Guid MixedInvoice,
        Guid NearChildOfMixed, Guid FarChildOfMixed, Guid Moved);

    private sealed record Pupil(Guid Id, string Phone, string Number, Guid Guardian);

    private static async Task<HttpResponseMessage> OkAsync(Task<HttpResponseMessage> response)
    {
        var r = await response;
        Assert.True(r.IsSuccessStatusCode, $"{r.RequestMessage!.Method} {r.RequestMessage.RequestUri!.PathAndQuery}: {(int)r.StatusCode} {await r.Content.ReadAsStringAsync()}");
        return r;
    }

    private async Task<Pupil> PupilAsync(Setup s, Guid section, string name, string guardian, string? phone = null, string birth = "2016-03-14")
    {
        phone ??= Flows.UniquePhone();
        var created = await PostAsync("/students", new
        {
            legal_name = new { ar = name, en = name.Contains(FarStudent, StringComparison.Ordinal) ? "Zabarjad" : "Student" },
            birth_date = birth,
            gender = "female",
            nationality = "SA",
            id_type = "national_id",
            id_number = RegistrationTests.ValidId(),
            grade_id = s.Grade,
            section_id = section,
            enrolled_on = Day(Today.AddDays(-110)),
            guardians = new[] { new { name = new { ar = guardian }, phone, relationship = "father", is_financially_responsible = true, is_authorized_pickup = true, is_primary_contact = true } },
        }, s.Principal, HttpStatusCode.Created);
        var id = created.GetProperty("id").GetGuid();
        var payer = await Host.SisDb.QueryAsync($"SELECT guardian_profile_id FROM student.guardian_link WHERE student_id = '{id}'", r => r.GetGuid(0));
        return new Pupil(id, phone, created.GetProperty("student_number").GetString()!, payer[0]);
    }

    private async Task<World> WorldAsync()
    {
        await Gate.WaitAsync(TestContext.Current.CancellationToken);
        try
        {
            return _world ??= await BuildAsync();
        }
        finally
        {
            Gate.Release();
        }
    }

    private async Task<World> BuildAsync()
    {
        var s = await SetupAsync("G11", ["MAT", "PHY"]);
        var (a, b) = (s.School.CampusA, s.School.CampusB);
        await RegistrationTests.EventuallyAsync(() => GetAsync("/academic/campuses", s.Principal), c => c.GetArrayLength() == 2);
        var year = (await GetAsync("/academic/years", s.Principal))[0].GetProperty("id").GetGuid();

        // الشعبة القائمة للفرع القريب، ومثلها للبعيد بالمعلمتين نفسيهما
        await PutAsync($"/academic/sections/{s.Section}", new { grade_id = s.Grade, code = "A", capacity = 40, gender = "girls", campus_unit_id = a }, s.Principal);
        var far = (await PostAsync("/academic/sections", new { grade_id = s.Grade, code = FarStudent + "-B", capacity = 40, gender = "girls", campus_unit_id = b }, s.Principal, HttpStatusCode.Created)).GetProperty("id").GetGuid();
        await PutAsync($"/academic/sections/{far}/assignments", new
        {
            assignments = new[]
            {
                new { subject_id = s.Subjects["MAT"], teacher_profile_id = Guid.Parse(s.MathTeacher.Claim("pid")!), is_homeroom = false },
                new { subject_id = s.Subjects["PHY"], teacher_profile_id = Guid.Parse(s.OtherTeacher.Claim("pid")!), is_homeroom = false },
            },
        }, s.Principal);
        var (nearAdmin, farAdmin) = (await Api.StaffAsync(s.Principal, "school_admin", a), await Api.StaffAsync(s.Principal, "school_admin", b));
        var (nearNurse, farNurse) = (await Api.StaffAsync(s.Principal, "nurse", a), await Api.StaffAsync(s.Principal, "nurse", b));

        // الأسرة المشتركة: الكبرى في البعيد، فالقريبة ثانية ولها خصم الإخوة
        var near = await PupilAsync(s, s.Section, "نورة خالد السبيعي", "خالد السبيعي");
        var alone = await PupilAsync(s, far, $"ريم {FarStudent}", $"سعد {FarGuardian}");
        var elder = await PupilAsync(s, far, $"هند {FarStudent}", "عبدالله الدوسري", birth: "2015-02-01");
        var younger = await PupilAsync(s, s.Section, "لمى عبدالله الدوسري", "عبدالله الدوسري", elder.Phone);
        var came = await PupilAsync(s, far, "دانة ماجد العنزي", "ماجد العنزي");
        var went = await PupilAsync(s, s.Section, $"جود {FarStudent}", $"فهد {FarGuardian}");
        Pupil[] nearNow = [near, younger, came], farNow = [alone, elder, went];

        // حضور يوم والطالبتان في شعبتيهما الأوليين، ونتائج الفصل الأول، ثم الانتقال
        async Task DayAsync(Guid section, DateOnly date, params Pupil[] pupils) => await OkAsync(Flows.PutAsync(Api.Sis, $"/attendance/sections/{section}/days/{Day(date)}",
            new { version = (int?)null, marks = pupils.Select((p, i) => new { student_id = p.Id, status = i == 0 ? "absent" : "present", minutes_late = (int?)null }).ToArray() }, s.Principal));
        var school = Today.AddDays(Today.DayOfWeek switch { DayOfWeek.Friday => -1, DayOfWeek.Saturday => -2, _ => 0 });
        await DayAsync(s.Section, school, near, younger, went);
        await DayAsync(far, school, alone, elder, came);
        var plans = new Dictionary<string, string>();
        foreach (var (section, pupils) in new[] { (s.Section, new[] { near, younger, went }), (far, [alone, elder, came]) })
        {
            var overview = await GetAsync($"/assessment/overview?term_id={s.Term1}", s.Principal);
            foreach (var subject in overview.GetProperty("sections").EnumerateArray().Single(x => x.GetProperty("section_id").GetGuid() == section).GetProperty("subjects").EnumerateArray())
            {
                var plan = subject.GetProperty("plan_id").GetGuid();
                var math = subject.GetProperty("subject_id").GetGuid() == s.Subjects["MAT"];
                plans.TryAdd("planId", plan.ToString());
                foreach (var part in new[] { "mid", "end" })
                {
                    var url = $"/assessment/sheets/{section}/{plan}/{part}";
                    var teacher = math ? s.MathTeacher : s.OtherTeacher;
                    var sheet = await GetAsync(url, teacher);
                    var items = sheet.GetProperty("items").EnumerateArray().Where(i => i.GetProperty("part").GetString() == part).ToList();
                    var rows = pupils.SelectMany(p => items.Select(i => (object)new { student_id = p.Id, item_id = i.GetProperty("item_id").GetGuid(), score = i.GetProperty("max").GetDecimal() })).ToArray();
                    var version = (await PutAsync(url, new { version = sheet.GetProperty("version").GetInt32(), marks = rows }, teacher)).GetProperty("version").GetInt32();
                    await PostAsync(url + "/submit", new { version }, teacher);
                    await PostAsync(url + "/approve", new { version }, s.Deputy);
                }
            }

            await PostAsync($"/assessment/sections/{section}/terms/{s.Term1}/publish", new { kind = "end" }, s.Principal);
        }

        await PostAsync($"/students/{came.Id}/placement", new { section_id = s.Section }, s.Principal);
        await PostAsync($"/students/{went.Id}/placement", new { section_id = far }, s.Principal);

        // الرسوم: قسط فات موعده، ودفعات عند خزينتي الفرعين، ورد زيادة، وإشعار دائن، ورصيد من النظام السابق
        await RegistrationTests.EventuallyAsync(() => GetAsync("/fees/settings", s.Principal), x => x.GetProperty("configured").GetBoolean());
        var fees = JsonNode.Parse((await GetAsync($"/fees/years/{year}/setup", s.Principal)).GetRawText())!.AsObject();
        fees["approve"] = true;
        fees["options"]!["auto_issue"] = false;
        fees["grades"] = new JsonArray(new JsonObject
        {
            ["grade_id"] = s.Grade.ToString(),
            ["amounts"] = new JsonArray(new JsonObject { ["item_code"] = "tuition", ["amount"] = 12000 }, new JsonObject { ["item_code"] = "books", ["amount"] = 500 }),
        });
        var installments = fees["plans"]!.AsArray().First(p => (string)p!["code"]! == "termly")!["installments"]!.AsArray();
        var due = new[] { Today.AddDays(3), Today.AddDays(40), Today.AddDays(80) };
        foreach (var (installment, date) in installments.Zip(due))
        {
            installment!["due_on"] = Day(date);
        }

        await PutAsync($"/fees/years/{year}/setup", fees, s.Principal);
        await PutAsync("/einvoice/seller", FeeTestBase.Seller, s.Principal);
        var preview = await GetAsync($"/fees/years/{year}/issuing/preview?due_on={Day(due[0])}", s.Principal);
        Assert.Equal((5, 6), (preview.GetProperty("invoices").GetInt32(), preview.GetProperty("students").GetInt32()));
        await PostAsync($"/fees/years/{year}/issuing", new { due_on = Day(due[0]), invoices = 5, total = preview.GetProperty("total").GetDecimal() }, s.Principal);
        await Host.SisDb.ExecuteAsync($"SET session_replication_role = replica; UPDATE fees.invoice SET due_on = '{Day(Today.AddDays(-45))}' WHERE tenant_id = '{s.School.TenantId}'");
        async Task<Guid> InvoiceAsync(Guid guardian) => (await Host.SisDb.QueryAsync($"SELECT id FROM fees.invoice WHERE guardian_profile_id = '{guardian}'", r => r.GetGuid(0)))[0];
        async Task<Guid> PayAsync(Session who, Guid guardian, decimal amount) => (await PostAsync("/fees/payments", new { request_id = Guid.NewGuid(), guardian_id = guardian, amount, method = "cash" }, who, HttpStatusCode.Created)).GetProperty("id").GetGuid();
        await PostAsync("/fees/till", new { opening_float = 100 }, nearAdmin, HttpStatusCode.Created);
        await PostAsync("/fees/till", new { opening_float = 200 }, farAdmin, HttpStatusCode.Created);
        var (nearPaid, farPaid) = (await PayAsync(nearAdmin, near.Guardian, 9000), await PayAsync(farAdmin, alone.Guardian, 9000));
        await PayAsync(farAdmin, elder.Guardian, 3333.33m);
        async Task<Guid> RefundAsync(Guid payment) => (await PostAsync($"/fees/payments/{payment}/refunds", new { request_id = Guid.NewGuid(), amount = 50, way = "bank_transfer", reason = "رصيد زائد", reference = "TR-1" }, s.Principal, HttpStatusCode.Created)).GetProperty("id").GetGuid();
        var (nearRefund, farRefund) = (await RefundAsync(nearPaid), await RefundAsync(farPaid));
        async Task<Guid> CreditAsync(Guid guardian, Guid student)
        {
            var invoice = await GetAsync($"/fees/invoices/{await InvoiceAsync(guardian)}", s.Principal);
            var line = invoice.GetProperty("lines").EnumerateArray().First(l => l.GetProperty("student_id").GetGuid() == student).GetProperty("id").GetGuid();
            return (await PostAsync($"/fees/invoices/{invoice.GetProperty("id").GetGuid()}/credit-notes", new { request_id = Guid.NewGuid(), reason_code = "correction", lines = new[] { new { invoice_line_id = line, amount = 100 } }, release = false }, s.Principal, HttpStatusCode.Created)).GetProperty("id").GetGuid();
        }

        var (nearNote, farNote) = (await CreditAsync(came.Guardian, came.Id), await CreditAsync(went.Guardian, went.Id));

        // وثائق وطلباتها ودفعاتها، ورسائل وإعلانات، وصحة، وقبول
        await PutAsync("/document-settings/signatory", new { name = new { ar = "موقّعة المدرسة" }, title = new { ar = "المديرة" } }, s.Principal);
        await PutAsync("/document-settings/signatory", new { name = new { ar = $"سلوى {FarGuardian}" }, title = new { ar = "وكيلة الفرع" }, campus_id = b }, s.Principal);
        async Task<Guid> DocumentAsync(Pupil p) => (await PostAsync("/documents", new { student_id = p.Id, kind = "enrollment", visible_to_guardian = true }, s.Principal, HttpStatusCode.Created)).GetProperty("id").GetGuid();
        var (nearDocument, farDocument) = (await DocumentAsync(near), await DocumentAsync(alone));
        async Task<Guid> BatchAsync(Session who, Guid section)
        {
            var id = (await PostAsync("/document-batches", new { kind = "enrollment", grade_id = s.Grade, section_id = section }, who, HttpStatusCode.Created)).GetProperty("id").GetGuid();
            await RegistrationTests.EventuallyAsync(() => GetAsync("/document-batches", who), x => x.EnumerateArray().Single(y => y.GetProperty("id").GetGuid() == id).GetProperty("status").GetString() == "done");
            return id;
        }

        var (nearBatch, farBatch) = (await BatchAsync(nearAdmin, s.Section), await BatchAsync(farAdmin, far));
        foreach (var p in new[] { near, alone })
        {
            await PostAsync($"/my/children/{p.Id}/document-requests", new { kind = "conduct", addressed_to = p == alone ? FarGuardian : "جهة" }, await Api.GuardianSignInAsync(p.Phone), HttpStatusCode.Created);
            await PostAsync($"/students/{p.Id}/volunteer-work", new { activity = p == alone ? FarStudent : "تشجير", done_on = Day(Today.AddDays(-10)), hours = 4 }, s.Deputy);
            await PutAsync($"/students/{p.Id}/health", new { allergies = p == alone ? FarStudent : "غبار" }, p == alone ? farNurse : nearNurse);
        }

        object Message(string text) => new { request_id = Guid.NewGuid(), content = new { title = text, text, audience = "all", audience_ids = Array.Empty<Guid>(), both_guardians = false }, sms = "none", accepted_cost = 0 };
        async Task<Guid> SendAsync(Session who, string text) => (await PostAsync("/messages", Message(text), who, HttpStatusCode.Created)).GetProperty("id").GetGuid();
        var (nearMessage, farMessage) = (await SendAsync(nearAdmin, "رسالة الفرع"), await SendAsync(farAdmin, $"رسالة {FarStudent}"));
        async Task AnnounceAsync(Session who, string title) => await PostAsync("/announcements", new { title, text = title, audience = "all", audience_ids = Array.Empty<Guid>(), for_guardians = true, for_students = true, starts_on = Day(Today), ends_on = Day(Today) }, who, HttpStatusCode.Created);
        await AnnounceAsync(s.Principal, "إعلان المدرسة");
        await AnnounceAsync(nearAdmin, "إعلان الفرع");
        await AnnounceAsync(farAdmin, $"إعلان {FarStudent}");
        var (nearApplication, farApplication) = await ApplyAsync(s, year);

        Dictionary<string, string> Ids(Guid section, Pupil student, Guid document, Guid batch, Guid message, Guid payment, Guid refund, Guid note, Guid application, Guid invoice) => new()
        {
            ["studentId"] = student.Id.ToString(),
            ["sectionId"] = section.ToString(),
            ["guardianId"] = student.Guardian.ToString(),
            ["documentId"] = document.ToString(),
            ["batchId"] = batch.ToString(),
            ["messageId"] = message.ToString(),
            ["paymentId"] = payment.ToString(),
            ["refundId"] = refund.ToString(),
            ["creditNoteId"] = note.ToString(),
            ["id"] = application.ToString(),
            ["invoiceId"] = invoice.ToString(),
            ["termId"] = s.Term1.ToString(),
            ["gradeId"] = s.Grade.ToString(),
            ["planId"] = plans["planId"],
            ["part"] = "end",
            ["date"] = Day(school),
            ["yearId"] = year.ToString(),
            ["toYearId"] = year.ToString(),
        };
        return new World(s, year, nearAdmin, nearNurse, farAdmin,
            Ids(s.Section, near, nearDocument, nearBatch, nearMessage, nearPaid, nearRefund, nearNote, nearApplication, await InvoiceAsync(near.Guardian)),
            Ids(far, alone, farDocument, farBatch, farMessage, farPaid, farRefund, farNote, farApplication, await InvoiceAsync(alone.Guardian)),
            [.. farNow.Select(p => p.Number)], elder.Guardian, await InvoiceAsync(elder.Guardian), younger.Id, elder.Id, came.Id);
    }

    /// <summary>مقاعد لكل فرع، وطلب مُرسل في كل منهما.</summary>
    private async Task<(Guid Near, Guid Far)> ApplyAsync(Setup s, Guid year)
    {
        var slug = "s" + Guid.NewGuid().ToString("N")[..12];
        var setup = JsonNode.Parse((await GetAsync($"/admission-setup?academicYearId={year}&byCampus=true", s.Principal)).GetRawText())!.AsObject();
        (setup["slug"], setup["opens_on"], setup["closes_on"]) = (slug, Day(Today.AddDays(-1)), Day(Today.AddDays(30)));
        foreach (var grade in setup["grades"]!.AsArray().Where(g => (string)g!["grade_id"]! == s.Grade.ToString()))
        {
            (grade!["boys"], grade["girls"], grade["mixed"]) = (null, null, 5);
        }

        var saved = await PutAsync("/admission-setup", setup, s.Principal);
        Assert.True(saved.GetProperty("by_campus").GetBoolean());
        var documents = saved.GetProperty("documents").EnumerateArray().Select(d => d.GetProperty("id").GetGuid()).Take(2).ToList();
        async Task<Guid> SentAsync(Guid campus, string child, string guardian)
        {
            var who = await new Applicant(Host, slug, Flows.UniquePhone()).SignInAsync();
            var draft = await Flows.ReadAsync(await who.SendAsync(HttpMethod.Post, "/applications", new
            {
                academic_year_id = year,
                grade_id = s.Grade,
                campus_id = campus,
                legal_name = new { ar = child, en = "Applicant" },
                birth_date = "2016-03-14",
                gender = "female",
                nationality = "SA",
                id_type = "national_id",
                id_number = RegistrationTests.ValidId(),
                address = "حي الملقا",
                guardian_name = new { ar = guardian },
                relationship = "father",
                payer = "applicant",
                locale = "ar",
            }), HttpStatusCode.Created);
            var id = draft.GetProperty("id").GetGuid();
            foreach (var document in documents)
            {
                await Flows.ReadAsync(await who.UploadAsync(id, document, Pdf), HttpStatusCode.OK);
            }

            await Flows.ReadAsync(await who.SendAsync(HttpMethod.Post, $"/applications/{id}/submit", new { version = 0, consent = true }), HttpStatusCode.OK);
            return id;
        }

        return (await SentAsync(s.School.CampusA, "شهد سامي الحربي", "سامي الحربي"), await SentAsync(s.School.CampusB, $"غلا {FarStudent}", $"نايف {FarGuardian}"));
    }

    // ------------------------------------------------------------- كل نقطة قراءة

    private IEnumerable<string> Reads() =>
        from endpoint in Host.Sis.Services.GetRequiredService<EndpointDataSource>().Endpoints.OfType<RouteEndpoint>()
        where endpoint.Metadata.GetMetadata<IHttpMethodMetadata>()?.HttpMethods.Contains("GET") == true
              && endpoint.Metadata.GetMetadata<IAllowAnonymous>() is null && endpoint.Metadata.GetMetadata<IAuthorizeData>() is not null && endpoint.Metadata.GetMetadata<OutsideSchools>() is null
        let path = "/" + endpoint.RoutePattern.RawText!.TrimStart('/')
        where !path.StartsWith("/my/", StringComparison.Ordinal) && !path.StartsWith("/student/", StringComparison.Ordinal)
        select path;

    /// <summary>ما تشترطه النقطة في العنوان، وإلا ردت بخطأ إدخال ولم تُختبر.</summary>
    private static string Query(World w, string path) => path switch
    {
        "/fees/accounts" => "?q=" + Uri.EscapeDataString("الله"),
        "/fees/years/{yearId:guid}/issuing/preview" => $"?due_on={Day(Today.AddDays(40))}",
        "/assessment/retakes" => $"?term_id={w.S.Term1}",
        "/guardians" => "?q=" + Uri.EscapeDataString("سعد"),
        "/admissions/{id:guid}/registration" => $"?section_id={w.S.Section}",
        "/students/{studentId:guid}/leaving-fees" => $"?effective_date={Day(Today)}",
        _ => "",
    };

    private async Task<(int Status, string Text)> ReadAsync(World w, string path, Dictionary<string, string> ids, Session who)
    {
        var url = Placeholder().Replace(path, m => ids.GetValueOrDefault(m.Groups[1].Value, Guid.NewGuid().ToString())) + Query(w, path);
        using var response = await Flows.GetAsync(Api.Sis, url, who);
        var bytes = await response.Content.ReadAsByteArrayAsync(TestContext.Current.CancellationToken);
        if (bytes is not [0x50, 0x4B, ..])
        {
            return ((int)response.StatusCode, Encoding.UTF8.GetString(bytes));
        }

        // ملف Excel: نصوصه داخل الضغط
        using var zip = new ZipArchive(new MemoryStream(bytes));
        var text = new StringBuilder();
        foreach (var entry in zip.Entries.Where(e => e.FullName.EndsWith(".xml", StringComparison.Ordinal)))
        {
            using var reader = new StreamReader(entry.Open());
            text.Append(await reader.ReadToEndAsync(TestContext.Current.CancellationToken));
        }

        return ((int)response.StatusCode, text.ToString());
    }

    /// <summary>لا شيء في المدرسة يُقرأ منهما: لا مستند رفضته الهيئة، ولا طالب جاء من طلب التحاق. وجدولاهما وراء الفاتورة والطلب المفحوصين.</summary>
    private static readonly string[] Absent = ["/fees/documents/{documentId:guid}/rejection", "/students/{studentId:guid}/admission"];

    [Fact]
    public async Task An_employee_of_one_campus_finds_nothing_of_the_other_on_any_screen_or_report()
    {
        var w = await WorldAsync();
        string? Leak(string text)
        {
            var plain = Escaped().Replace(text, m => ((char)Convert.ToInt32(m.Groups[1].Value, 16)).ToString());
            return new[] { FarStudent, FarGuardian, "Zabarjad" }.Concat(w.FarNumbers).FirstOrDefault(m => plain.Contains(m, StringComparison.Ordinal));
        }

        var paths = Reads().Order(StringComparer.Ordinal).ToList();
        Assert.True(paths.Count > 75, $"{paths.Count}");
        var (problems, seen, wholeSchool, unread) = (new List<string>(), 0, new List<string>(), new List<string>());
        foreach (var path in paths)
        {
            var health = path.EndsWith("/health", StringComparison.Ordinal);
            var who = health ? w.NearNurse : w.NearAdmin;
            foreach (var (which, ids) in new[] { ("near", w.Near), ("far", w.Far) })
            {
                var (status, text) = await ReadAsync(w, path, ids, who);
                if (status >= 500)
                {
                    problems.Add($"{path} ({which}): {status} {text[..Math.Min(200, text.Length)]}");
                }

                if (status == 200 && Leak(text) is { } leak)
                {
                    problems.Add($"{path} ({which}): shows {leak}");
                }

                if (which == "near" && status == 403 && text.Contains("whole_school_only", StringComparison.Ordinal))
                {
                    wholeSchool.Add(path);
                }
                else if (which == "near" && status != 200 && !text.Contains("permission_denied", StringComparison.Ordinal) && !Absent.Contains(path))
                {
                    unread.Add($"{path}: {status} {text[..Math.Min(160, text.Length)]}");
                }

                // ملف بمعرّف من الفرع الآخر لا يُفتح: محتواه صورة لا يفحصها البحث
                if (which == "far" && status == 200 && (path.EndsWith("/pdf", StringComparison.Ordinal) || path.EndsWith("/link", StringComparison.Ordinal) || path.EndsWith("/xml", StringComparison.Ordinal)))
                {
                    problems.Add($"{path}: opened a file of the other campus");
                }
            }

            // من يرى المدرسة كلها يجد ما خفي، فالبحث يبحث حيث توجد البيانات
            if (!health && await ReadAsync(w, path, w.Far, w.S.Principal) is (200, var all) && Leak(all) is not null)
            {
                seen++;
            }
        }

        Assert.True(problems.Count == 0, string.Join("\n", problems));
        Assert.True(unread.Count == 0, "Not tested, so not proven:\n" + string.Join("\n", unread));
        Assert.True(seen > 30, $"Only {seen} screens show the other campus to the principal.");
        Assert.Equal(["/einvoice/documents/{documentId:guid}/xml", "/einvoice/status", "/fees/reconciliation", "/fees/years/{yearId:guid}/issuing", "/fees/years/{yearId:guid}/issuing/preview", "/student-moves",
            "/student-moves/{moveId:guid}"],
            wholeSchool.Where(p => !p.StartsWith("/imports/", StringComparison.Ordinal)));
    }

    [Fact]
    public async Task A_student_who_came_from_the_other_campus_brings_their_whole_record()
    {
        var w = await WorldAsync();
        var ids = new Dictionary<string, string>(w.Near) { ["studentId"] = w.Moved.ToString() };
        var different = new List<string>();
        foreach (var path in Reads().Where(p => p.Contains("{studentId:guid}", StringComparison.Ordinal) && !p.EndsWith("/health", StringComparison.Ordinal)).Order(StringComparer.Ordinal))
        {
            var (mine, whole) = (await ReadAsync(w, path, ids, w.NearAdmin), await ReadAsync(w, path, ids, w.S.Principal));
            if (mine.Status != whole.Status || (mine.Status == 200 && mine.Text != whole.Text))
            {
                different.Add($"{path}\n  campus: {mine.Text}\n  school: {whole.Text}");
            }
        }

        Assert.True(different.Count == 0, string.Join("\n", different));
    }

    // ------------------------------------------------------------- المجاميع

    private static decimal N(JsonElement e, string name) => e.GetProperty(name).GetDecimal();

    [Fact]
    public async Task The_campuses_add_up_to_the_school_in_every_total()
    {
        var w = await WorldAsync();
        async Task<(JsonElement Whole, JsonElement Near, JsonElement Far)> AllAsync(string url) => (await GetAsync(url, w.S.Principal), await GetAsync(url, w.NearAdmin), await GetAsync(url, w.FarAdmin));
        void Adds((JsonElement Whole, JsonElement Near, JsonElement Far) r, string what, Func<JsonElement, decimal> read) =>
            Assert.True(read(r.Whole) == read(r.Near) + read(r.Far) && read(r.Near) > 0 && read(r.Far) > 0, $"{what}: {read(r.Whole)} is not {read(r.Near)} + {read(r.Far)}");

        var summary = await AllAsync("/fees/summary");
        Adds(summary, "outstanding", x => N(x, "outstanding"));
        Adds(summary, "overdue", x => N(x, "overdue"));
        Adds(summary, "billed", x => N(x.GetProperty("installment"), "billed"));
        Adds(summary, "collected", x => N(x.GetProperty("installment"), "collected"));
        var arrears = await AllAsync("/reports/arrears");
        Adds(arrears, "arrears", x => N(x, "overdue"));
        Assert.Equal(N(summary.Near, "overdue"), N(arrears.Near, "overdue"));
        var collection = await AllAsync("/reports/collection?installment=all");
        foreach (var name in new[] { "students", "billed", "collected", "remaining", "overdue" })
        {
            Adds(collection, name, x => N(x.GetProperty("totals"), name));
        }

        Assert.Equal(N(summary.Near.GetProperty("installment"), "billed"), N(collection.Near.GetProperty("totals"), "billed"));
        var cash = await AllAsync("/reports/cash");
        Adds(cash, "cash", x => N(x, "total"));
        Adds(cash, "tills", x => x.GetProperty("tills").GetArrayLength());
        var students = await AllAsync("/students/summary");
        Adds(students, "enrolled", x => N(x, "enrolled"));
        Adds(await AllAsync("/reports/students"), "headcount", x => x.GetProperty("rows").EnumerateArray().Sum(r => N(r, "enrolled")));
        var attendance = await AllAsync($"/reports/attendance?from={Day(Today.AddDays(-7))}&to={Day(Today)}");
        foreach (var name in new[] { "students", "sheets", "entries", "present" })
        {
            Adds(attendance, "attendance " + name, x => N(x.GetProperty("totals"), name));
        }
    }

    // ------------------------------------------------------------- أسرة في فرعين

    [Fact]
    public async Task A_family_in_two_campuses_has_one_account_and_no_name_from_the_other_campus()
    {
        var w = await WorldAsync();
        var account = await GetAsync($"/fees/accounts/{w.Mixed}", w.NearAdmin);
        var whole = await GetAsync($"/fees/accounts/{w.Mixed}", w.S.Principal);
        Assert.Equal(N(whole, "outstanding"), N(account, "outstanding")); // المحصّل يرى ما على ولي الأمر كله
        Assert.Equal((1, 2), (account.GetProperty("students").GetArrayLength(), whole.GetProperty("students").GetArrayLength()));

        var invoice = await GetAsync($"/fees/invoices/{w.MixedInvoice}", w.NearAdmin);
        var names = invoice.GetProperty("students").EnumerateArray().ToDictionary(x => x.GetProperty("student_id").GetGuid(), x => (x.GetProperty("name").GetProperty("ar").GetString(), x.GetProperty("number").GetString()));
        Assert.Equal(("طالب في فرع آخر", ""), names[w.FarChildOfMixed]);
        Assert.Equal("لمى عبدالله الدوسري", names[w.NearChildOfMixed].Item1);
        Assert.Equal("invoice_spans_campuses", Code(await GetAsync($"/fees/invoices/{w.MixedInvoice}/pdf", w.NearAdmin, HttpStatusCode.Conflict)));
        await OkAsync(Flows.GetAsync(Api.Sis, $"/fees/invoices/{w.MixedInvoice}/pdf", w.S.Principal));

        // الخصم على الأسرة كلها: القريبة ثانية بعد أختها، وإن لم يرها الموظف
        var fees = await GetAsync($"/students/{w.NearChildOfMixed}/fees", w.NearAdmin);
        Assert.Equal(2, fees.GetProperty("sibling_rank").GetInt32());
        Assert.Equal(fees.GetProperty("year_total").GetDecimal(), (await GetAsync($"/students/{w.NearChildOfMixed}/fees", w.S.Principal)).GetProperty("year_total").GetDecimal());
    }

    [Fact]
    public async Task A_campus_employee_writes_in_their_campus_only()
    {
        var w = await WorldAsync();
        var (near, far) = (w.Near, w.Far);
        await GetAsync($"/students/{far["studentId"]}", w.NearAdmin, HttpStatusCode.NotFound);
        await PostAsync($"/students/{far["studentId"]}/placement", new { section_id = near["sectionId"] }, w.NearAdmin, HttpStatusCode.NotFound);
        foreach (var (method, url, body) in new (string, string, object)[]
        {
            ("POST", "/documents", new { student_id = far["studentId"], kind = "enrollment" }),
            ("POST", $"/students/{far["studentId"]}/withdrawal", new { effective_date = Day(Today), reason_code = "other" }),
            ("PUT", $"/attendance/sections/{far["sectionId"]}/days/{far["date"]}", new { version = 1, marks = Array.Empty<object>() }),
            ("POST", $"/admissions/{far["id"]}/accept", new { version = 1 }),
            ("POST", "/fees/payments", new { request_id = Guid.NewGuid(), guardian_id = far["guardianId"], amount = 10, method = "cash" }),
        })
        {
            using var response = method == "PUT" ? await Flows.PutAsync(Api.Sis, url, body, w.NearAdmin) : await Flows.PostAsync(Api.Sis, url, body, w.NearAdmin);
            Assert.True((int)response.StatusCode is >= 400 and < 500, $"{method} {url}: {(int)response.StatusCode}");
        }

        // والواجهة تعرف فرعه، وأن إذنه عليه وحده
        var me = await Flows.ReadAsync(await Flows.GetAsync(Api.Core, "/auth/me", w.NearAdmin), HttpStatusCode.OK);
        Assert.Equal(w.S.School.CampusA, Assert.Single(me.GetProperty("campuses").EnumerateArray()).GetProperty("id").GetGuid());
        Assert.Contains("sis.student.read", me.GetProperty("campus_permissions").EnumerateArray().Select(p => p.GetString()));
        var principal = await Flows.ReadAsync(await Flows.GetAsync(Api.Core, "/auth/me", w.S.Principal), HttpStatusCode.OK);
        Assert.Empty(principal.GetProperty("campuses").EnumerateArray());
        Assert.Empty(principal.GetProperty("campus_permissions").EnumerateArray());

        // ما هو للمدرسة كلها ليس في رمزه أصلًا
        Assert.DoesNotContain(w.NearAdmin.ClaimList("perm"), p => p.StartsWith("sis.fees.issue", StringComparison.Ordinal) || p.StartsWith("sis.academic.manage", StringComparison.Ordinal) || p.StartsWith("core.org.manage", StringComparison.Ordinal));
        await PostAsync("/academic/subjects", new { code = "X", name = new { ar = "مادة" } }, w.NearAdmin, HttpStatusCode.Forbidden);

        // تسجيل بلا اختيار فرع يذهب إلى فرعه الوحيد، ويراه وحده
        var created = await PostAsync("/students", new
        {
            legal_name = new { ar = "أروى ناصر الشهري" },
            birth_date = "2016-05-01",
            gender = "female",
            nationality = "SA",
            id_type = "national_id",
            id_number = RegistrationTests.ValidId(),
            grade_id = near["gradeId"],
            guardians = new[] { new { name = new { ar = "ناصر الشهري" }, phone = Flows.UniquePhone(), relationship = "father", is_financially_responsible = true, is_authorized_pickup = true, is_primary_contact = true } },
        }, w.NearAdmin, HttpStatusCode.Created);
        var id = created.GetProperty("id").GetGuid();
        await GetAsync($"/students/{id}", w.NearAdmin);
        await GetAsync($"/students/{id}", w.FarAdmin, HttpStatusCode.NotFound);
        await PostAsync($"/students/{id}/withdrawal", new { effective_date = Day(Today), reason_code = "other" }, w.NearAdmin); // ثم تخرج، فلا تتغير المجاميع
    }
}
