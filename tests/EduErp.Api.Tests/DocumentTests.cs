using System.Collections.Concurrent;
using System.Diagnostics;
using System.Net;
using System.Net.Http.Headers;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using EduErp.Sis.Documents;
using Microsoft.Extensions.DependencyInjection;
using SkiaSharp;

namespace EduErp.Api.Tests;

/// <summary>الوثائق من الطرف إلى الطرف: الإصدار والترقيم، وما يراه ولي الأمر، والطلب والرد، والدفعة، وصفحة التحقق، والإلغاء.</summary>
public sealed class DocumentTests(ApiHost host) : ResultsTestBase(host)
{
    private static CancellationToken Ct => TestContext.Current.CancellationToken;

    private readonly HttpClient _anyone = ApiHost.WithClientIp(host.Sis.CreateClient());

    /// <summary>نتيجة فصل منشورة لطالبتين.</summary>
    private async Task<(Setup S, Child Reem, Child Sara, Guid Release)> PublishedAsync()
    {
        var s = await SetupAsync();
        var (reem, sara) = (await StudentAsync(s, "ريم عبدالله سعد القحطاني"), await StudentAsync(s, "سارة محمد العتيبي"));
        await ApprovedAsync(s, s.Term1, "MAT", "mid", (reem, "19+16"), (sara, "15+15"));
        await ApprovedAsync(s, s.Term1, "SOC", "mid", (reem, "20+28"), (sara, "18+25"));
        await ApprovedAsync(s, s.Term1, "MAT", "end", (reem, "19+16+30"), (sara, "15+15+25"));
        await ApprovedAsync(s, s.Term1, "SOC", "end", (reem, "20+27"), (sara, "18+25"));
        await PublishAsync(s, s.Term1, "end");
        var release = (await GetAsync($"/students/{reem.Id}/results", s.Principal)).GetProperty("results")[0].GetProperty("release_id").GetGuid();
        return (s, reem, sara, release);
    }

    private async Task<byte[]> OpenAsync(JsonElement link)
    {
        using var response = await _anyone.GetAsync(link.GetProperty("path").GetString(), Ct);
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        var pdf = await response.Content.ReadAsByteArrayAsync(Ct);
        Assert.Equal("%PDF", Encoding.ASCII.GetString(pdf, 0, 4));
        return pdf;
    }

    private async Task<string> CodeOfAsync(string number, Setup s) =>
        (await Host.SisDb.QueryAsync($"SELECT verify_code FROM documents.document WHERE tenant_id = '{s.School.TenantId}' AND number = '{number}'", r => r.GetString(0)))[0];

    private async Task<JsonElement> VerifyAsync(string code, HttpStatusCode status = HttpStatusCode.OK) => await Flows.ReadAsync(await _anyone.GetAsync($"verify/{code}", Ct), status);

    private static StringContent Json(object body) => new(JsonSerializer.Serialize(body), Encoding.UTF8, "application/json");

    private async Task<JsonElement> CheckAsync(string code, object body, HttpStatusCode status = HttpStatusCode.OK) =>
        await Flows.ReadAsync(await _anyone.PostAsync($"verify/{code}/check", Json(body), Ct), status);

    [Fact]
    public async Task A_result_notice_is_one_document_per_version_and_the_page_tells_the_true_from_the_altered()
    {
        var (s, reem, sara, release) = await PublishedAsync();
        var father = await FatherAsync(s, reem);
        var url = $"/my/children/{reem.Id}/results/{release}/notice";
        // ضغطتان معًا: وثيقة واحدة
        var links = await Task.WhenAll(PostAsync(url, new { }, father), PostAsync(url, new { }, father), PostAsync(url, new { }, father));
        var files = await Task.WhenAll(links.Select(OpenAsync));
        Assert.Single(files.Select(Convert.ToHexString).Distinct());
        var mine = await GetAsync($"/my/children/{reem.Id}/documents", father);
        var document = mine.GetProperty("documents").EnumerateArray().Single();
        Assert.Equal(($"DOC-{DateTime.UtcNow.AddHours(3).Year}-000001", "valid", "end", true), (document.GetProperty("number").GetString(), document.GetProperty("status").GetString(),
            document.GetProperty("result_kind").GetString(), document.GetProperty("by_guardian").GetBoolean()));

        // ابنة غيره لا تُفتح، لا نتيجتها ولا وثائقها
        await PostAsync($"/my/children/{sara.Id}/results/{release}/notice", new { }, father, HttpStatusCode.NotFound);
        await GetAsync($"/my/children/{sara.Id}/documents", father, HttpStatusCode.NotFound);

        // الصفحة العامة: أقل ما يكفي، والرمز كما يُكتب باليد
        var code = await CodeOfAsync(document.GetProperty("number").GetString()!, s);
        var shown = await VerifyAsync(VerifyCode.Show(code).ToLowerInvariant());
        Assert.Equal(("valid", "ريم ع. س. ق."), (shown.GetProperty("status").GetString(), shown.GetProperty("student").GetProperty("ar").GetString()));
        Assert.DoesNotContain("القحطاني", shown.GetRawText(), StringComparison.Ordinal);
        Assert.DoesNotContain("92", shown.GetProperty("student").GetRawText(), StringComparison.Ordinal);
        Assert.Equal("document_unknown", Code(await VerifyAsync(VerifyCode.New(), HttpStatusCode.NotFound)));
        await VerifyAsync("abc", HttpStatusCode.NotFound);

        // المطابقة: ما على الورقة صحيح، وما عُدّل يظهر
        var detail = (await GetAsync($"/my/children/{reem.Id}/results", father)).GetProperty("results")[0].GetProperty("result");
        var total = detail.GetProperty("subjects").EnumerateArray().Sum(x => x.GetProperty("mark").GetInt32());
        var average = detail.GetProperty("average").GetDecimal();
        var hash = Convert.ToHexString(SHA256.HashData(files[0]));
        Assert.Equal("""{"total":true,"average":true,"id_last4":null,"file":true}""", (await CheckAsync(code, new { total, average, sha256 = hash })).GetRawText());
        var altered = files[0].ToArray();
        altered[^30] ^= 1;
        Assert.Equal("""{"total":false,"average":false,"id_last4":false,"file":false}""", (await CheckAsync(code, new { total = total + 5, average = average + 2, id_last4 = "0000x", sha256 = Convert.ToHexString(SHA256.HashData(altered)) })).GetRawText());

        // عُدّلت النتيجة: القديمة «حلّت محلها أحدث»، ولولي الأمر وثيقة جديدة
        var sheet = await SheetAsync(s, s.Term1, "MAT", "end");
        var item = (await GetAsync(sheet, s.Deputy)).GetProperty("items").EnumerateArray().Last(i => i.GetProperty("part").GetString() == "end").GetProperty("item_id").GetGuid();
        await PostAsync(sheet[..^4] + "/corrections", new { student_id = reem.Id, item_id = item, score = 33, reason = "خطأ في الجمع" }, s.Principal);
        Assert.Equal("superseded", (await VerifyAsync(code)).GetProperty("status").GetString());
        await PostAsync(url, new { }, father);
        var now = (await GetAsync($"/my/children/{reem.Id}/documents", father)).GetProperty("documents").EnumerateArray().Single();
        Assert.EndsWith("-000002", now.GetProperty("number").GetString(), StringComparison.Ordinal);
    }

    [Fact]
    public async Task Guessing_what_is_on_a_document_is_stopped_however_the_code_is_typed()
    {
        var (s, reem, _, release) = await PublishedAsync();
        await PostAsync($"/my/children/{reem.Id}/results/{release}/notice", new { }, await FatherAsync(s, reem));
        var code = await CodeOfAsync($"DOC-{DateTime.UtcNow.AddHours(3).Year}-000001", s);
        // الرمز نفسه بشرطات في كل موضع: وثيقة واحدة وعدّ واحد
        string Typed(int i) => (i % 2 == 0 ? code.ToLowerInvariant() : code).Insert(1 + (i % 19), "-");
        var tries = await Task.WhenAll(Enumerable.Range(0, 24).Select(async i => (await _anyone.PostAsync($"verify/{Typed(i)}/check", Json(new { total = i }), Ct)).StatusCode));
        Assert.Equal((20, 4), (tries.Count(x => x == HttpStatusCode.OK), tries.Count(x => x == HttpStatusCode.TooManyRequests)));
        Assert.Equal("document_checks_spent", Code(await CheckAsync(code, new { average = 90 }, HttpStatusCode.TooManyRequests)));
        // والصفحة نفسها تبقى، ومطابقة الملف كذلك: بصمته لا تُخمَّن
        await VerifyAsync(code);
        Assert.False((await CheckAsync(code, new { sha256 = new string('0', 64) })).GetProperty("file").GetBoolean());

        // ومن يمر على رموز كثيرة من عنوان واحد يوقفه حد العنوان
        using var one = Host.Sis.CreateClient();
        one.DefaultRequestHeaders.Add(ApiHost.ClientIpHeader, "203.0.113.77");
        var walk = new List<HttpStatusCode>();
        for (var i = 0; i < 31; i++)
        {
            walk.Add((await one.GetAsync($"verify/{VerifyCode.New()}", Ct)).StatusCode);
        }

        Assert.Equal((30, HttpStatusCode.TooManyRequests), (walk.Count(x => x == HttpStatusCode.NotFound), walk[^1]));

        // الرمز يفتح وثيقة: يبقى قالب المسار في التتبع لا قيمته
        var spans = new ConcurrentQueue<Activity>();
        using (var listener = new ActivityListener
        {
            ShouldListenTo = source => source.Name == "Microsoft.AspNetCore",
            Sample = (ref ActivityCreationOptions<ActivityContext> _) => ActivitySamplingResult.AllDataAndRecorded,
            ActivityStopped = spans.Enqueue,
        })
        {
            ActivitySource.AddActivityListener(listener);
            await VerifyAsync(code);
            await RegistrationTests.EventuallyAsync(() => Task.FromResult(JsonSerializer.SerializeToElement(spans.Any(a => (string?)a.GetTagItem("url.path") == "/verify/{code}"))), x => x.GetBoolean());
        }

        Assert.DoesNotContain(spans, a => a.TagObjects.Any(tag => tag.Value is string v && v.Contains(code, StringComparison.Ordinal)));
    }

    [Fact]
    public async Task A_guardian_asks_the_school_answers_and_revoking_reaches_whoever_holds_the_paper()
    {
        var s = await SetupAsync();
        var reem = await StudentAsync(s, "ريم عبدالله القحطاني");
        var father = await FatherAsync(s, reem);
        var registrar = await Api.StaffAsync(s.Principal, "registrar");
        var asked = await PostAsync($"/my/children/{reem.Id}/document-requests", new { kind = "enrollment", addressed_to = "الأحوال المدنية" }, father, HttpStatusCode.Created);
        Assert.Equal("request_open", Code(await PostAsync($"/my/children/{reem.Id}/document-requests", new { kind = "enrollment" }, father, HttpStatusCode.Conflict)));
        await PostAsync($"/my/children/{reem.Id}/document-requests", new { kind = "statement" }, father, HttpStatusCode.BadRequest);
        var conduct = await PostAsync($"/my/children/{reem.Id}/document-requests", new { kind = "conduct" }, father, HttpStatusCode.Created);

        // المعلم لا يصل، وشؤون الطلاب تصدر ولا تلغي
        await GetAsync("/document-requests", s.MathTeacher, HttpStatusCode.Forbidden);
        var open = await GetAsync("/document-requests", registrar);
        Assert.Equal(2, open.GetArrayLength());
        await PutAsync("/document-settings/signatory", new { name = new { ar = "سعاد المطيري", en = "Suad Almutairi" }, title = new { ar = "مديرة المدرسة", en = "Principal" } }, s.Principal);
        await PutAsync("/document-settings/signatory", new { name = new { ar = "x" }, title = new { ar = "y" } }, registrar, HttpStatusCode.Forbidden);
        var order = new { student_id = reem.Id, kind = "enrollment", addressed_to = "الأحوال المدنية", request_id = asked.GetProperty("id").GetGuid(), visible_to_guardian = false };
        var issued = await PostAsync("/documents", order, registrar, HttpStatusCode.Created);
        Assert.True(issued.GetProperty("visible_to_guardian").GetBoolean()); // ما طُلب يُرى
        Assert.Equal("request_closed", Code(await PostAsync("/documents", order, registrar, HttpStatusCode.Conflict)));
        await PostAsync($"/document-requests/{conduct.GetProperty("id").GetGuid()}/decline", new { reason = "تُستلم من المدرسة" }, registrar, HttpStatusCode.NoContent);
        await PostAsync($"/my/document-requests/{conduct.GetProperty("id").GetGuid()}/cancel", new { }, father, HttpStatusCode.NotFound);

        // الرد يصله رسالةً، ومعها ما في التطبيق
        await UntilAsync(async () => (await Host.CoreDb.QueryAsync($"SELECT DISTINCT template_code FROM notify.message WHERE tenant_id = '{s.School.TenantId}' AND template_code LIKE 'documents.%'", r => r.GetString(0))).Count == 2, "notices");
        var mine = await GetAsync($"/my/children/{reem.Id}/documents", father);
        Assert.Equal(["declined", "issued"], mine.GetProperty("requests").EnumerateArray().Select(r => r.GetProperty("status").GetString()!).Order());
        var id = issued.GetProperty("id").GetGuid();
        await OpenAsync(await GetAsync($"/my/documents/{id}/link", father));
        await OpenAsync(await GetAsync($"/documents/{id}/link", registrar));

        // إفادة لا يراها ولي الأمر
        var statement = await PostAsync("/documents", new { student_id = reem.Id, kind = "statement", body = new { ar = "نفيدكم بأن الطالبة شاركت في أولمبياد الرياضيات." }, visible_to_guardian = false }, registrar, HttpStatusCode.Created);
        await GetAsync($"/my/documents/{statement.GetProperty("id").GetGuid()}/link", father, HttpStatusCode.NotFound);
        await PostAsync("/documents", new { student_id = reem.Id, kind = "statement" }, registrar, HttpStatusCode.BadRequest);
        Assert.Equal("no_result", Code(await PostAsync("/documents", new { student_id = reem.Id, kind = "transcript" }, registrar, HttpStatusCode.Conflict)));

        // الإلغاء للمدير وحده، والورقة في يد غيره تقول ملغاة
        await PostAsync($"/documents/{id}/revoke", new { reason = "خطأ في الاسم" }, registrar, HttpStatusCode.Forbidden);
        await PostAsync($"/documents/{id}/revoke", new { reason = "خطأ في الاسم" }, s.Principal);
        Assert.Equal("document_revoked", Code(await PostAsync($"/documents/{id}/revoke", new { reason = "خطأ في الاسم" }, s.Principal, HttpStatusCode.Conflict)));
        Assert.Equal("revoked", (await VerifyAsync(await CodeOfAsync(issued.GetProperty("number").GetString()!, s))).GetProperty("status").GetString());
        await GetAsync($"/my/documents/{id}/link", father, HttpStatusCode.NotFound);

        // مدرسة أخرى لا ترى شيئًا منها
        var other = await Api.SchoolAdminAsync(await Api.CreateSchoolAsync());
        await GetAsync($"/documents/{id}/link", other.Session, HttpStatusCode.NotFound);
        Assert.Equal(0, (await GetAsync("/documents", other.Session)).GetProperty("total").GetInt32());
        Assert.Equal(1, (await GetAsync("/documents?q=" + issued.GetProperty("number").GetString(), registrar)).GetProperty("total").GetInt32());
    }

    [Fact]
    public async Task A_whole_section_is_issued_in_the_background_into_one_file_and_continues_after_a_stop()
    {
        var (s, reem, _, _) = await PublishedAsync();
        await StudentAsync(s, "نورة الشهري", Today.AddDays(-5)); // جاءت بعد النشر: لا نتيجة لها
        var body = new { kind = "result_notice", grade_id = s.Grade, section_id = s.Section, term_id = s.Term1 };
        // ولي أمر فتح إشعار ابنته قبل الدفعة: يبقى هو نفسه فيها
        var release = (await GetAsync($"/students/{reem.Id}/documents", s.Principal)).GetProperty("results")[0].GetProperty("release_id").GetGuid();
        await PostAsync($"/my/children/{reem.Id}/results/{release}/notice", new { }, await FatherAsync(s, reem));
        var batch = await PostAsync("/document-batches", body, s.Principal, HttpStatusCode.Created);
        Assert.Equal(("waiting", 3), (batch.GetProperty("status").GetString(), batch.GetProperty("total").GetInt32()));
        JsonElement row = default;
        await UntilAsync(async () => (row = (await GetAsync("/document-batches", s.Principal)).EnumerateArray().Single()).GetProperty("status").GetString() == "ready", "batch");
        Assert.Equal((2, 1, true), (row.GetProperty("done").GetInt32(), row.GetProperty("skipped").GetInt32(), row.GetProperty("can_download").GetBoolean()));
        Assert.Equal("no_result", row.GetProperty("skipped_students").EnumerateArray().Single().GetProperty("reason").GetString());
        var id = row.GetProperty("id").GetGuid();
        await OpenAsync(await GetAsync($"/document-batches/{id}/link", s.Principal));
        Assert.Equal(2, (await GetAsync("/documents", s.Principal)).GetProperty("total").GetInt32());

        // توقفت في منتصفها: تكمل بلا وثيقة مكررة ولا رقم ناقص
        await Host.SisDb.ExecuteAsync($"""
            UPDATE documents.batch_item SET document_id = NULL WHERE batch_id = '{id}' AND position = 2;
            UPDATE documents.batch SET status = 'waiting', finished_at = NULL, file_id = NULL, done = 1, skipped = 1, lease_until = now() - interval '1 second' WHERE id = '{id}';
            """);
        await Host.Sis.Services.GetRequiredService<BatchJob>().RunWaitingAsync(s.School.TenantId, Ct);
        await UntilAsync(async () => (row = (await GetAsync("/document-batches", s.Principal)).EnumerateArray().Single()).GetProperty("status").GetString() == "ready", "batch again");
        Assert.Equal(2, (await GetAsync("/documents", s.Principal)).GetProperty("total").GetInt32());

        // شهادات قيد للصف كله: لكل طالبة شهادة
        await PostAsync("/document-batches", new { kind = "enrollment", grade_id = s.Grade }, s.Principal, HttpStatusCode.Created);
        await UntilAsync(async () => (await GetAsync("/document-batches", s.Principal))[0].GetProperty("done").GetInt32() == 3, "enrollment batch");
        var numbers = await Host.SisDb.QueryAsync($"SELECT number FROM documents.document WHERE tenant_id = '{s.School.TenantId}' ORDER BY number", r => r.GetString(0)[^6..]);
        Assert.Equal(["000001", "000002", "000003", "000004", "000005"], numbers);
        await PostAsync("/document-batches", new { kind = "statement", grade_id = s.Grade }, s.Principal, HttpStatusCode.BadRequest);
    }

    [Fact]
    public async Task The_logo_is_uploaded_clean_and_the_basic_plan_has_no_documents()
    {
        var s = await SetupAsync();
        async Task<JsonElement> UploadAsync(byte[] bytes, Session who, HttpStatusCode status)
        {
            using var content = new MultipartFormDataContent { { new ByteArrayContent(bytes) { Headers = { ContentType = new MediaTypeHeaderValue("image/png") } }, "file", "logo.png" } };
            using var request = new HttpRequestMessage(HttpMethod.Post, "document-settings/logo") { Content = content };
            request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", who.AccessToken);
            return await Flows.ReadAsync(await _anyone.SendAsync(request, Ct), status);
        }

        using var bitmap = new SKBitmap(64, 64);
        bitmap.Erase(SKColors.DarkGreen);
        using var png = bitmap.Encode(SKEncodedImageFormat.Png, 100);
        var settings = await UploadAsync(png.ToArray(), s.Principal, HttpStatusCode.OK);
        using (var logo = await _anyone.GetAsync(settings.GetProperty("logo").GetProperty("path").GetString(), Ct))
        {
            Assert.Equal("image/png", logo.Content.Headers.ContentType!.MediaType);
        }

        Assert.Equal("file_not_image", Code(await UploadAsync("not an image"u8.ToArray(), s.Principal, HttpStatusCode.Conflict)));
        await UploadAsync(png.ToArray(), s.Deputy, HttpStatusCode.Forbidden);
        Assert.False((await Flows.ReadAsync(await Flows.DeleteAsync(Api.Sis, "/document-settings/logo", s.Principal), HttpStatusCode.OK)).TryGetProperty("logo", out var gone) && gone.ValueKind != JsonValueKind.Null);

        var basic = (await Api.SchoolAdminAsync(await Api.CreateSchoolAsync("sis-essentials"))).Session;
        Assert.Equal("feature_not_entitled", Code(await GetAsync("/documents", basic, HttpStatusCode.Forbidden)));
        Assert.Equal("feature_not_entitled", Code(await GetAsync("/document-settings", basic, HttpStatusCode.Forbidden)));
    }

    [Fact]
    public async Task The_year_ends_from_its_results_and_the_school_decides_the_rest()
    {
        var s = await SetupAsync(lastTermOnly: true);
        var (good, second, absent) = (await StudentAsync(s, "أمل ناجحة"), await StudentAsync(s, "بدور مكملة"), await StudentAsync(s, "تهاني جديدة", Today.AddDays(-2)));
        await ApprovedAsync(s, s.Term1, "MAT", "mid", (good, "20+18"), (second, "8+6"), (absent, "ع+ع"));
        await ApprovedAsync(s, s.Term1, "SOC", "mid", (good, "20+28"), (second, "20+28"), (absent, "ع+ع"));
        await ApprovedAsync(s, s.Term1, "MAT", "end", (good, "20+18+36"), (second, "8+6+5"), (absent, "ع+ع+ع"));
        await ApprovedAsync(s, s.Term1, "SOC", "end", (good, "20+28"), (second, "20+28"), (absent, "ع+ع"));
        var next = (await PostAsync("/academic/years", new { code = "2099-2100", starts_on = Day(Today.AddDays(130)), ends_on = Day(Today.AddDays(400)), terms = Array.Empty<object>() }, s.Principal, HttpStatusCode.Created)).GetProperty("id").GetGuid();
        var url = $"/rollovers/{next}";
        // قبل النشر لا يُحسم أحد، ولا يُقال لأحد ما في كشف لم يُنشر
        var before = await GetAsync(url, s.Principal);
        Assert.Equal(3, before.GetProperty("counts").GetProperty("undecided").GetInt32());
        Assert.All((await GetAsync(url + "/students?undecided=true", s.Principal)).EnumerateArray(), x => Assert.Equal("no_result", x.GetProperty("reason").GetString()));

        await PublishAsync(s, s.Term1, "end");
        var preview = await GetAsync(url, s.Principal);
        Assert.Equal("""{"promoted":1,"repeated":0,"graduated":0,"leaving":0,"undecided":2}""", preview.GetProperty("counts").GetRawText());
        var waiting = (await GetAsync(url + "/students?undecided=true", s.Principal)).EnumerateArray().ToDictionary(x => x.GetProperty("id").GetGuid(), x => x.GetProperty("reason").GetString());
        Assert.Equal("retake", waiting[second.Id]);
        Assert.True(waiting.ContainsKey(absent.Id));

        // المدرسة تقرر، وقرارها يغلب النتيجة، وauto يعيده إليها
        async Task<string> DecideAsync(Guid student, string action) => (await PutAsync(url + "/students", new { items = new[] { new { student_id = student, action } } }, s.Principal)).GetProperty("counts").GetRawText();
        Assert.Equal("""{"promoted":2,"repeated":0,"graduated":0,"leaving":0,"undecided":1}""", await DecideAsync(second.Id, "promote"));
        Assert.Equal("""{"promoted":1,"repeated":1,"graduated":0,"leaving":0,"undecided":1}""", await DecideAsync(second.Id, "repeat"));
        Assert.Equal("""{"promoted":1,"repeated":0,"graduated":0,"leaving":0,"undecided":2}""", await DecideAsync(second.Id, "auto"));

        // ولا اعتماد وأحد ينتظر
        await Host.SisDb.ExecuteAsync($"UPDATE academic.academic_year SET ends_on = '{Day(Today.AddDays(90))}' WHERE tenant_id = '{s.School.TenantId}' AND status = 'open'");
        preview = await GetAsync(url, s.Principal);
        Assert.Equal("rollover_undecided", Code(await PostAsync(url + "/approve", new { counts = preview.GetProperty("counts") }, s.Principal, HttpStatusCode.Conflict)));
        await DecideAsync(second.Id, "repeat");
        preview = JsonSerializer.SerializeToElement(new { counts = JsonDocument.Parse(await DecideAsync(absent.Id, "leave")).RootElement });
        await PostAsync(url + "/approve", new { counts = preview.GetProperty("counts") }, s.Principal);

        // من لم تعد: شهادة قيدها تقول متى انتهى، وما زالت تصدر
        await PostAsync("/documents", new { student_id = absent.Id, kind = "enrollment" }, s.Principal, HttpStatusCode.Created);
    }

    [Fact]
    public async Task Secondary_has_a_cumulative_average_volunteer_hours_and_a_transcript()
    {
        var s = await SetupAsync("G11", ["MAT", "PHY"], lastTermOnly: true);
        var reem = await StudentAsync(s, "ريم عبدالله القحطاني");
        await ApprovedAsync(s, s.Term1, "MAT", "mid", (reem, "18+18"));
        await ApprovedAsync(s, s.Term1, "PHY", "mid", (reem, "20+17"));
        await ApprovedAsync(s, s.Term1, "MAT", "end", (reem, "18+18+36"));
        await ApprovedAsync(s, s.Term1, "PHY", "end", (reem, "20+17+37"));
        await PublishAsync(s, s.Term1, "end");
        var record = await PutAsync($"/students/{reem.Id}/prior-years", new { years = new[] { new { grade_order = 10, average = 80.5, excluded = false, school_name = "مدرسة سابقة" } } }, s.Deputy);
        var year = record.GetProperty("record").GetProperty("years")[0].GetProperty("average").GetDecimal();
        var cumulative = record.GetProperty("record").GetProperty("cumulative");
        // 20% للأولى و40% للثانية مما عُرف: ولم تكتمل الثالثة
        Assert.Equal(Math.Round(((80.5m * 20) + (year * 40)) / 60, 2, MidpointRounding.AwayFromZero), cumulative.GetProperty("value").GetDecimal());
        Assert.False(cumulative.GetProperty("complete").GetBoolean());

        await PutAsync($"/students/{reem.Id}/prior-years", new { years = new[] { new { grade_order = 10, average = 101, excluded = false } } }, s.Deputy, HttpStatusCode.BadRequest);
        await PutAsync($"/students/{reem.Id}/prior-years", new { years = new[] { new { grade_order = 10, average = 90, excluded = false } } }, s.MathTeacher, HttpStatusCode.Forbidden);
        await PostAsync($"/students/{reem.Id}/volunteer-work", new { activity = "إفطار صائم", done_on = Day(Today.AddDays(-20)), hours = 12.5 }, s.Deputy);
        record = await PostAsync($"/students/{reem.Id}/volunteer-work", new { activity = "تشجير", done_on = Day(Today.AddDays(-10)), hours = 40 }, s.Deputy);
        Assert.Equal((52.5m, 100m), (record.GetProperty("record").GetProperty("volunteer").GetProperty("hours").GetDecimal(), record.GetProperty("record").GetProperty("volunteer").GetProperty("score").GetDecimal()));

        var issued = await PostAsync("/documents", new { student_id = reem.Id, kind = "transcript" }, s.Deputy, HttpStatusCode.Created);
        await OpenAsync(await GetAsync($"/documents/{issued.GetProperty("id").GetGuid()}/link", s.Deputy));
        var code = await CodeOfAsync(issued.GetProperty("number").GetString()!, s);
        Assert.True((await CheckAsync(code, new { average = cumulative.GetProperty("value").GetDecimal() })).GetProperty("average").GetBoolean());

        // تصدير نور: ورقة لكل مادة، وورقة للسلوك والمواظبة
        using var response = await Flows.GetAsync(Api.Sis, $"/assessment/sections/{s.Section}/terms/{s.Term1}/noor", s.Deputy);
        using var book = new ClosedXML.Excel.XLWorkbook(new MemoryStream(await response.Content.ReadAsByteArrayAsync(Ct)));
        Assert.Equal(3, book.Worksheets.Count);
        Assert.Contains(book.Worksheet(1).CellsUsed(), c => c.GetString().StartsWith("ريم", StringComparison.Ordinal));
        using var absence = await Flows.GetAsync(Api.Sis, $"/attendance/sections/{s.Section}/terms/{s.Term1}/noor", s.Principal);
        Assert.Equal(HttpStatusCode.OK, absence.StatusCode);
        using var refused = await Flows.GetAsync(Api.Sis, $"/assessment/sections/{s.Section}/terms/{s.Term1}/noor", s.MathTeacher);
        Assert.Equal(HttpStatusCode.Forbidden, refused.StatusCode);
    }
}
