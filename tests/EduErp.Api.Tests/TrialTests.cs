using System.Net;
using System.Text;
using System.Text.Json;
using EduErp.Core.Commerce.Billing;
using EduErp.Core.Notifications;
using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Sis.Fees.Collection;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Api.Tests;

/// <summary>
/// الشريحة 1ب، المرحلة 7: في التجربة لا مستند حقيقي ولا رسالة لولي أمر، وعند الاشتراك تبقى البيانات وتُحذف مستنداتها، من داخل المنتج ودون لوحتنا.
/// </summary>
public sealed class TrialTests(ApiHost host) : FeeTestBase(host)
{
    private const string Terms = "2026-12-draft";

    private static CancellationToken Ct => CancellationToken.None;

    private async Task<Setup> SignedUpAsync(bool ready = true, string? startsOn = null)
    {
        var (school, principal) = await new SignupTests.Visitor(Host).SignedUpAsync();
        await RegistrationTests.EventuallyAsync(() => Host.SisDb.ScalarAsync($"SELECT count(*) FROM lifecycle.trial WHERE tenant_id = '{school.TenantId}'"), n => n == 1);
        return await SetupAsync(school, principal, approve: ready, seller: ready, startsOn: startsOn);
    }

    private Task<long> SisAsync(string sql) => Host.SisDb.ScalarAsync(sql);

    private Task<long> CoreAsync(string sql) => Host.CoreDb.ScalarAsync(sql);

    private T Core<T>() where T : notnull => Host.Core.Services.GetRequiredService<T>();

    private async Task<JsonElement> CoreCallAsync(HttpMethod method, string url, Session who, object? body = null, HttpStatusCode status = HttpStatusCode.OK) => await Flows.ReadAsync(
        method == HttpMethod.Get ? await Flows.GetAsync(Api.Core, url, who) : method == HttpMethod.Put ? await Flows.PutAsync(Api.Core, url, body ?? new { }, who) : await Flows.PostAsync(Api.Core, url, body ?? new { }, who), status);

    private Task<JsonElement> DetailsAsync(Setup s) => CoreCallAsync(HttpMethod.Put, "/subscription/details", s.Admin, BillingTests.Party("شركة الأفق للتعليم", null, "4030099999"));

    private Task<JsonElement> OrderAsync(Setup s, string plan = "sis-complete", int students = 420, int years = 1, int installments = 1, string terms = Terms, HttpStatusCode status = HttpStatusCode.Created) =>
        CoreCallAsync(HttpMethod.Post, "/subscription/order", s.Admin, new { plan, students, term_years = years, installments, terms_version = terms }, status);

    /// <summary>تطبيق البنك: يسدد الرقم، والبوابة تخبرنا.</summary>
    private async Task PayNumberAsync(string number)
    {
        using var bank = await Api.Core.PostAsync("/dev/moyasar/bank", new FormUrlEncodedContent([new("number", number)]), Ct);
        Assert.True(bank.IsSuccessStatusCode, $"{bank.StatusCode} {number}");
        await Core<Collection>().SweepAsync(DateTimeOffset.UtcNow, Ct);
    }

    private static string Sadad(JsonElement page) => page.GetProperty("order").GetProperty("sadad").GetProperty("number").GetString()!;

    private async Task ClearedAsync(Setup s) => Assert.Equal(1, await RegistrationTests.EventuallyAsync(() => SisAsync($"SELECT count(*) FROM lifecycle.trial WHERE tenant_id = '{s.School.TenantId}' AND cleared_at IS NOT NULL"), n => n == 1));

    private async Task<string> PayTokenAsync(Setup s, Guid invoice)
    {
        var url = (await GetAsync($"/fees/invoices/{invoice}/pay-link", s.Admin)).GetProperty("url").GetString()!;
        Assert.StartsWith("http://portal.test/pay/", url, StringComparison.Ordinal);
        return url[(url.LastIndexOf('/') + 1)..];
    }

    private static bool[] Done(JsonElement guide) => [.. guide.GetProperty("steps").EnumerateArray().Select(s => s.GetProperty("done").GetBoolean())];

    private static async Task<string> PdfTextAsync(HttpResponseMessage response)
    {
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        var file = Path.Combine(Path.GetTempPath(), $"{Guid.NewGuid():N}.pdf");
        await File.WriteAllBytesAsync(file, await response.Content.ReadAsByteArrayAsync(Ct), Ct);
        try
        {
            using var run = System.Diagnostics.Process.Start(new System.Diagnostics.ProcessStartInfo("pdftotext", ["-raw", file, "-"]) { RedirectStandardOutput = true, StandardOutputEncoding = Encoding.UTF8 })!;
            var text = await run.StandardOutput.ReadToEndAsync(Ct);
            await run.WaitForExitAsync(Ct);
            return text;
        }
        finally
        {
            File.Delete(file);
        }
    }

    // ---------------------------------------------------------------- من التجربة إلى الاشتراك

    [Fact]
    public async Task A_school_tries_everything_subscribes_alone_and_keeps_its_data_without_the_trial_documents()
    {
        var s = await SignedUpAsync();
        var tenant = s.School.TenantId;
        var phone = Flows.UniquePhone();
        var sara = await StudentAsync(s, "سارة", "G5", Father(phone));
        await StudentAsync(s, "أحمد", "G7", Father(Flows.UniquePhone()));
        var numbers = await Host.SisDb.QueryAsync($"SELECT student_number FROM student.student WHERE tenant_id = '{tenant}' ORDER BY 1", r => r.GetString(0));
        await Flows.ReadAsync(await UploadAsync("/fees/opening-balances", s.Admin, [[numbers[0], "", 1500.0]], "2027-01-31"), HttpStatusCode.OK);
        await Flows.ReadAsync(await UploadAsync("/fees/opening-balances", s.Admin, [[numbers[1], "", 900.0]], "2027-01-31"), HttpStatusCode.OK);
        var opening = (await GetAsync($"/fees/invoices?year_id={s.Year}", s.Admin)).GetProperty("items").EnumerateArray().OrderBy(i => i.GetProperty("number").GetString()).Select(i => i.GetProperty("id").GetGuid()).ToList();
        async Task Credit(Guid invoice, decimal amount)
        {
            var line = (await GetAsync($"/fees/invoices/{invoice}", s.Admin)).GetProperty("lines")[0].GetProperty("id").GetGuid();
            await Flows.ReadAsync(await CreditAsync(s, invoice, new[] { new { invoice_line_id = line, amount } }), HttpStatusCode.Created);
        }

        await Credit(opening[0], 1500); // خطأ أُلغي كله: يُحذف مع إشعاره
        await Credit(opening[1], 100);  // وما خُفض يبقى بخفضه
        Assert.Equal(2, (await IssueAsync(s, First)).GetProperty("invoices").GetInt32());

        // الفاتورة موقّعة من محاكاتنا، ولا بيئة هيئة لها، ومطبوع عليها أنها تجريبية
        Assert.Equal(1, await SisAsync($"SELECT count(DISTINCT environment) FROM einvoice.zatca_document WHERE tenant_id = '{tenant}' AND environment = 'stub'"));
        var bill = (await GetAsync($"/fees/invoices?year_id={s.Year}&q={numbers[0]}", s.Admin)).GetProperty("items").EnumerateArray().First(i => !i.GetProperty("is_opening_balance").GetBoolean()).GetProperty("id").GetGuid();
        Assert.Contains("TRIAL", await PdfTextAsync(await Flows.GetAsync(Api.Sis, $"/fees/invoices/{bill}/pdf", s.Admin)), StringComparison.Ordinal);

        // صفحة الدفع كما يراها ولي الأمر، والدفع بضغطة بلا بوابة: ضغطتان دفعة واحدة
        var token = await PayTokenAsync(s, bill);
        var page = await Flows.ReadAsync(await Api.Sis.GetAsync($"/pay/{token}", Ct), HttpStatusCode.OK);
        Assert.Equal((true, 5375m, false), (page.GetProperty("trial").GetBoolean(), Num(page, "outstanding"), page.GetProperty("can_pay_online").GetBoolean()));
        var paid = await Task.WhenAll(Api.Sis.PostAsync($"/pay/{token}/trial", null, Ct), Api.Sis.PostAsync($"/pay/{token}/trial", null, Ct));
        foreach (var answer in paid)
        {
            Assert.Equal(0m, Num(await Flows.ReadAsync(answer, HttpStatusCode.OK), "outstanding"));
        }

        Assert.Equal(1, await SisAsync($"SELECT count(*) FROM fees.payment WHERE tenant_id = '{tenant}' AND gateway = 'trial'"));
        var certificate = await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, "/documents", new { student_id = sara, kind = "enrollment", visible_to_guardian = false }, s.Admin), HttpStatusCode.Created);
        var code = (await Host.SisDb.QueryAsync($"SELECT verify_code FROM documents.document WHERE tenant_id = '{tenant}'", r => r.GetString(0))).Single();
        Assert.Equal("trial", (await Flows.ReadAsync(await Api.Sis.GetAsync($"/verify/{code}", Ct), HttpStatusCode.OK)).GetProperty("status").GetString());
        var link = await GetAsync($"/documents/{certificate.GetProperty("id").GetGuid()}/link", s.Admin);
        Assert.Contains("TRIAL", await PdfTextAsync(await Api.Sis.GetAsync(link.GetProperty("path").GetString(), Ct)), StringComparison.Ordinal);

        var guide = await GetAsync("/start-guide", s.Admin);
        Assert.Equal([true, true, true, true, true, true, false], Done(guide));
        Assert.Equal((2, 1, 1), (guide.GetProperty("documents").GetProperty("invoices").GetInt32(), guide.GetProperty("documents").GetProperty("payments").GetInt32(), guide.GetProperty("documents").GetProperty("documents").GetInt32()));
        Assert.Equal("guide_open", await RefusedAsync(await Flows.PostAsync(Api.Sis, "/start-guide/close", new { }, s.Admin)));

        // الاشتراك من داخل المنتج: السعر، ثم بيانات الفاتورة، ثم رقم سداد
        await Api.PlatformSellerAsync();
        var order = await CoreCallAsync(HttpMethod.Get, "/subscription/order", s.Admin);
        Assert.Equal((JsonValueKind.Null, 420, JsonValueKind.Null), (order.GetProperty("obstacle").ValueKind, order.GetProperty("expected").GetInt32(), order.GetProperty("details").ValueKind));
        var offers = (await CoreCallAsync(HttpMethod.Get, "/subscription/offers?students=420&term_years=1&installments=1", s.Admin)).EnumerateArray().ToDictionary(o => o.GetProperty("plan").GetString()!, o => o.GetProperty("quote").GetProperty("net").GetDecimal());
        Assert.Equal((12600m, 18900m), (offers["sis-essentials"], offers["sis-complete"]));
        Assert.Equal("billing_details_missing", RegistrationTests.Code(await OrderAsync(s, status: HttpStatusCode.Conflict)));
        await DetailsAsync(s);
        Assert.Equal("terms_changed", RegistrationTests.Code(await OrderAsync(s, terms: "2025-01", status: HttpStatusCode.Conflict)));
        var placed = await OrderAsync(s);
        Assert.Equal(21735m, placed.GetProperty("order").GetProperty("amount").GetDecimal());
        Assert.Equal(0, await CoreAsync($"SELECT count(*) FROM commerce.contract c JOIN commerce.subscription s ON s.contract_id = c.id JOIN commerce.subscription_coverage v ON v.subscription_id = s.id WHERE v.tenant_id = '{tenant}'"));
        Assert.True((await GetAsync("/start-guide", s.Admin)).GetProperty("trial").GetBoolean()); // الطلب وحده لا يغيّر شيئًا

        await PayNumberAsync(Sadad(placed));
        var subscription = await CoreCallAsync(HttpMethod.Get, "/subscription", s.Admin);
        Assert.Equal("active", subscription.GetProperty("stage").GetProperty("state").GetString());
        await Core<Clearance>().RunAsync(DateTimeOffset.UtcNow, Ct);
        var tax = Assert.Single((await CoreCallAsync(HttpMethod.Get, "/subscription", s.Admin)).GetProperty("invoices").EnumerateArray());
        Assert.Equal(("paid", 21735m, 21735m), (tax.GetProperty("status").GetString(), tax.GetProperty("total").GetDecimal(), tax.GetProperty("paid").GetDecimal()));
        await ClearedAsync(s);

        // بقيت البيانات، وذهبت المستندات، وبقي من الرصيد الافتتاحي ما لم يُلغَ برقم أول السلسلة
        Assert.Equal(2, await SisAsync($"SELECT count(*) FROM student.student WHERE tenant_id = '{tenant}' AND status = 'enrolled'"));
        Assert.Equal(3, await SisAsync($"SELECT count(*) FROM fees.fee_structure WHERE tenant_id = '{tenant}' AND status = 'approved'"));
        foreach (var gone in new[] { "fees.payment", "fees.allocation", "einvoice.zatca_document", "einvoice.signing_unit", "documents.document", "fees.gateway_account", "fees.billed_installment" })
        {
            Assert.True(await SisAsync($"SELECT count(*) FROM {gone} WHERE tenant_id = '{tenant}'") == 0, gone);
        }

        var left = Assert.Single((await GetAsync($"/fees/invoices?year_id={s.Year}", s.Admin)).GetProperty("items").EnumerateArray());
        Assert.Equal((opening[1], true, 800m), (left.GetProperty("id").GetGuid(), left.GetProperty("is_opening_balance").GetBoolean(), Num(left, "outstanding")));
        Assert.EndsWith("-000001", left.GetProperty("number").GetString(), StringComparison.Ordinal);
        Assert.Equal(HttpStatusCode.NotFound, (await Api.Sis.GetAsync($"/pay/{token}", Ct)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await Api.Sis.GetAsync($"/verify/{code}", Ct)).StatusCode);

        // لا مستند حقيقي قبل ربط فاتورة من جديد، وبعده يبدأ الترقيم بعد ما بقي، والمطابقة نظيفة
        guide = await GetAsync("/start-guide", s.Admin);
        Assert.Equal(["einvoice", "gateway", "students", "invoice"], guide.GetProperty("steps").EnumerateArray().Select(x => x.GetProperty("code").GetString()));
        Assert.Equal((false, 420, false), (guide.GetProperty("trial").GetBoolean(), guide.GetProperty("student_limit").GetInt32(), Done(guide).Any(d => d)));
        Assert.True(guide.GetProperty("documents").GetProperty("invoices").GetInt32() >= 2);
        var preview = await PreviewAsync(s, First);
        Assert.Equal("einvoice_not_registered", await RefusedAsync(await Flows.PostAsync(Api.Sis, $"/fees/years/{s.Year}/issuing", new { due_on = First, invoices = preview.GetProperty("invoices").GetInt32(), total = Num(preview, "total") }, s.Admin)));
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, "/einvoice/registration", new { otp = "123456" }, s.Admin), HttpStatusCode.OK);
        Assert.Equal(2, (await IssueAsync(s, First)).GetProperty("invoices").GetInt32());
        var issued = (await GetAsync($"/fees/invoices?year_id={s.Year}", s.Admin)).GetProperty("items").EnumerateArray().Select(i => i.GetProperty("number").GetString()![^6..]).Order();
        Assert.Equal(["000001", "000002", "000003"], issued);
        Assert.DoesNotContain("TRIAL", await PdfTextAsync(await Flows.GetAsync(Api.Sis, $"/fees/invoices/{left.GetProperty("id").GetGuid()}/pdf", s.Admin)), StringComparison.Ordinal);
        var run = await Service<Reconciliation>().RunAsync(new TenantId(tenant), "manual", DateTimeOffset.UtcNow, Ct);
        Assert.True(run.DifferenceCount == 0, string.Join("\n", run.Differences));
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, "/start-guide/close", new { }, s.Admin), HttpStatusCode.NoContent);
        Assert.True((await GetAsync("/start-guide", s.Admin)).GetProperty("is_closed").GetBoolean());

        // الحدث نفسه مرة أخرى، أو نداء مباشر: لا يحذف شيئًا حقيقيًا
        Assert.Equal(3, await SisAsync($"SELECT count(*) FROM fees.invoice WHERE tenant_id = '{tenant}'"));
        await using (var tx = await Service<TenantDataSource>().BeginAsync(new TenantId(tenant), Ct))
        {
            Assert.Null((await tx.Command("SELECT lifecycle.clear_trial($1)::text", tenant).ListAsync(r => r.Str(0), Ct))[0]);
            await tx.CommitAsync(Ct);
        }

        Assert.Equal(3, await SisAsync($"SELECT count(*) FROM fees.invoice WHERE tenant_id = '{tenant}'"));
    }

    // ---------------------------------------------------------------- لا رسالة

    [Fact]
    public async Task No_message_reaches_a_guardian_during_the_trial_and_the_principal_sees_her_own()
    {
        var visitor = new SignupTests.Visitor(Host);
        var (school, principal) = await visitor.SignedUpAsync();
        await RegistrationTests.EventuallyAsync(() => SisAsync($"SELECT count(*) FROM lifecycle.trial WHERE tenant_id = '{school.TenantId}'"), n => n == 1);
        var s = await SetupAsync(school, principal);
        var guardian = Flows.UniquePhone();
        await StudentAsync(s, "سارة", "G5", Father(guardian));
        await StudentAsync(s, "ليان", "G5", Father(visitor.Phone, "هند العتيبي")); // المديرة وليَّ أمر، لترى ما سيرونه
        await IssueAsync(s, First);

        var request = new { request_id = Guid.NewGuid(), content = new { title = "تقديم الانصراف", text = "ينتهي الدوام اليوم الحادية عشرة", audience = "all", audience_ids = Array.Empty<Guid>(), both_guardians = false }, sms = "all", accepted_cost = 0 };
        var id = (await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, "/messages", request, principal), HttpStatusCode.Created)).GetProperty("id").GetGuid();
        var report = await RegistrationTests.EventuallyAsync(() => GetAsync($"/messages/{id}", principal), m => m.GetProperty("finished_at").ValueKind != JsonValueKind.Null);
        Assert.Equal("messages.school", (await RegistrationTests.EventuallyAsync(() => Task.FromResult(NotificationsModule.LastMessageTo(Host.Core.Services, visitor.Phone)), m => m?.Template == "messages.school"))!.Template);
        Assert.Null(NotificationsModule.LastMessageTo(Host.Core.Services, guardian));
        Assert.True(report.GetProperty("reach").GetProperty("missed").GetInt32() >= 1);
        var note = (await GetAsync($"/messages/{id}/recipients", principal)).GetProperty("items").EnumerateArray().Select(i => i.GetProperty("note")).Where(n => n.ValueKind == JsonValueKind.String).Select(n => n.GetString());
        Assert.Contains("trial", note);

        // ما كُتب في السجل: موقوفة، لا مرسلة
        await RegistrationTests.EventuallyAsync(() => CoreAsync($"SELECT count(*) FROM notify.message WHERE tenant_id = '{school.TenantId}' AND status = 'suppressed' AND error = 'trial'"), n => n >= 2);
        Assert.Equal(0, await CoreAsync($"""
            SELECT count(*) FROM notify.message m WHERE m.tenant_id = '{school.TenantId}' AND m.status IN ('sent', 'delivered') AND m.recipient_person_id IS NOT NULL
              AND NOT EXISTS (SELECT 1 FROM identity.profile p WHERE p.person_id = m.recipient_person_id AND p.tenant_id = m.tenant_id AND p.kind = 'staff')
            """));

        // ولا يدخل ولي الأمر تطبيقًا لمدرسة تجرّب، والمديرة تدخله
        using (var otp = await Flows.PostAsync(Api.Core, "/auth/otp", new { phone = guardian }))
        {
            Assert.Equal(HttpStatusCode.Accepted, otp.StatusCode);
        }

        Assert.Null(NotificationsModule.LastMessageTo(Host.Core.Services, guardian));
        var asGuardian = await Api.GuardianSignInAsync(visitor.Phone);
        Assert.Equal(1, (await GetAsync("/my/children", asGuardian)).GetArrayLength());
    }

    [Fact]
    public async Task A_message_waiting_when_the_school_subscribes_is_never_sent_later()
    {
        var s = await SignedUpAsync();
        var guardian = Flows.UniquePhone();
        await StudentAsync(s, "سارة", "G5", Father(guardian));
        await IssueAsync(s, First);
        await Host.SisDb.ExecuteAsync($"UPDATE fees.guardian_message SET status = 'waiting', finished_at = NULL WHERE tenant_id = '{s.School.TenantId}'");
        await Api.GoLiveAsync(s.School.TenantId);
        Assert.Equal(0, await SisAsync($"SELECT count(*) FROM fees.guardian_message WHERE tenant_id = '{s.School.TenantId}'"));

        // وما حجزه المرسل قبل الحذف بلحظة لا يعرف حال المدرسة، فيُعاد لا يُرسل
        var notifier = Host.Sis.Services.GetRequiredService<Sis.Contracts.IProfileNotifier>();
        var profile = (await Host.SisDb.QueryAsync($"SELECT guardian_profile_id FROM student.guardian_link WHERE tenant_id = '{s.School.TenantId}'", r => r.GetGuid(0)))[0];
        var notice = new Sis.Contracts.ProfileNotice(profile, "fees.invoice_issued", "fees", new Dictionary<string, string>(), null);
        await Assert.ThrowsAsync<HttpRequestException>(() => notifier.SendAsync(s.School.TenantId, notice, $"trial-late:{Guid.NewGuid():N}", Ct));
        Assert.Null(NotificationsModule.LastMessageTo(Host.Core.Services, guardian));
    }

    // ---------------------------------------------------------------- الحدود

    [Fact]
    public async Task The_trial_takes_a_hundred_students_by_any_way_in_and_the_subscription_lifts_it()
    {
        var s = await SignedUpAsync(ready: false);
        string Name(int i) => string.Concat(i.ToString("D3", System.Globalization.CultureInfo.InvariantCulture).Select(d => (char)('ا' + d - '0')));
        object[] Row(int i) => [$"طالبة {Name(i)}", RegistrationTests.ValidId(), "سعودية", i == 100 ? "غير معروف" : "2016-03-14", "أنثى", "الخامس الابتدائي", "", $"ولي أمر {Name(i)}", "أب", "0" + Flows.UniquePhone()[4..]];
        string[] headers = ["اسم الطالب", "رقم الهوية", "الجنسية", "تاريخ الميلاد", "الجنس", "الصف", "الفصل", "ولي الأمر", "القرابة", "الجوال"];
        Task<HttpResponseMessage> Upload(int count) => UploadAsync("/imports/students", s.Admin, Enumerable.Range(0, count).Select(Row), headers: headers);

        var refused = await Flows.ReadAsync(await Upload(101), HttpStatusCode.Conflict);
        Assert.Equal(("trial_student_limit", 100, 0, 101), (RegistrationTests.Code(refused), refused.GetProperty("limit").GetInt32(), refused.GetProperty("enrolled").GetInt32(), refused.GetProperty("adding").GetInt32()));

        // ملفان كل منهما ضمن الحد وحده: من يُعتمد ثانيًا يُرفض، ولا يُنشأ لأهله شيء في النواة
        var (first, second) = (await Flows.ReadAsync(await Upload(97), HttpStatusCode.Created), await Flows.ReadAsync(await Upload(50), HttpStatusCode.Created));
        Assert.Equal(HttpStatusCode.OK, (await Flows.PostAsync(Api.Sis, $"/imports/students/{first.GetProperty("id").GetGuid()}/commit", new { }, s.Admin)).StatusCode);
        var people = await CoreAsync($"SELECT count(*) FROM identity.profile WHERE tenant_id = '{s.School.TenantId}'");
        Assert.Equal("trial_student_limit", await RefusedAsync(await Flows.PostAsync(Api.Sis, $"/imports/students/{second.GetProperty("id").GetGuid()}/commit", new { }, s.Admin)));
        Assert.Equal(people, await CoreAsync($"SELECT count(*) FROM identity.profile WHERE tenant_id = '{s.School.TenantId}'"));

        // ثلاثة أماكن وستة طلاب في اللحظة نفسها
        Task<HttpResponseMessage> Register(int i) => Flows.PostAsync(Api.Sis, "/students", new
        {
            legal_name = new { ar = $"طالبة إضافية {i}" },
            birth_date = "2016-03-14",
            gender = "female",
            nationality = "SA",
            id_type = "national_id",
            id_number = RegistrationTests.ValidId(),
            grade_id = s.Grades["G5"],
            guardians = new[] { Father(Flows.UniquePhone()) },
        }, s.Admin);
        var six = await Task.WhenAll(Enumerable.Range(0, 6).Select(Register));
        Assert.Equal(3, six.Count(r => r.StatusCode == HttpStatusCode.Created));
        foreach (var answer in six.Where(r => r.StatusCode != HttpStatusCode.Created))
        {
            Assert.Equal("trial_student_limit", await RefusedAsync(answer));
        }

        Assert.Equal(100, await SisAsync($"SELECT count(*) FROM student.enrollment WHERE tenant_id = '{s.School.TenantId}' AND ended_on IS NULL"));
        await Api.GoLiveAsync(s.School.TenantId);
        await Flows.ReadAsync(await Register(7), HttpStatusCode.Created);
    }

    [Fact]
    public async Task Real_money_and_real_signing_wait_for_the_subscription()
    {
        var s = await SignedUpAsync();
        Assert.Equal("trial_test_key_only", await RefusedAsync(await Flows.PutAsync(Api.Sis, "/fees/gateway", new { secret_key = "sk_" + "live_0123456789abcdef" }, s.Admin)));
        var gateway = await Flows.ReadAsync(await Flows.PutAsync(Api.Sis, "/fees/gateway", new { secret_key = "sk_test_" + Guid.NewGuid().ToString("N") }, s.Admin), HttpStatusCode.OK);
        Assert.True(gateway.GetProperty("trial").GetBoolean());
        var status = await GetAsync("/einvoice/status", s.Admin);
        Assert.Equal(("stub", true), (status.GetProperty("environment").GetString(), status.GetProperty("trial").GetBoolean()));

        await StudentAsync(s, "سارة", "G5", Father(Flows.UniquePhone()));
        await IssueAsync(s, First);
        var token = await PayTokenAsync(s, (await OnlyInvoiceAsync(s)).GetProperty("id").GetGuid());
        await Api.GoLiveAsync(s.School.TenantId);
        Assert.False((await GetAsync("/fees/gateway", s.Admin)).GetProperty("connected").GetBoolean());
        Assert.Equal(HttpStatusCode.NotFound, (await Api.Sis.PostAsync($"/pay/{token}/trial", null, Ct)).StatusCode);

        // فاتورة حقيقية لا تُدفع دفعة تجريبية
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, "/einvoice/registration", new { otp = "123456" }, s.Admin), HttpStatusCode.OK);
        await IssueAsync(s, First);
        var real = await PayTokenAsync(s, (await OnlyInvoiceAsync(s)).GetProperty("id").GetGuid());
        Assert.Equal("not_a_trial", await RefusedAsync(await Api.Sis.PostAsync($"/pay/{real}/trial", null, Ct)));
    }

    [Fact]
    public async Task Documents_being_issued_at_the_moment_of_subscribing_are_trial_and_removed_or_wait_and_are_refused()
    {
        var s = await SignedUpAsync();
        for (var i = 0; i < 6; i++)
        {
            await StudentAsync(s, $"طالبة {i}", "G5", Father(Flows.UniquePhone()));
        }

        var student = (await Host.SisDb.QueryAsync($"SELECT id FROM student.student WHERE tenant_id = '{s.School.TenantId}' LIMIT 1", r => r.GetGuid(0)))[0];
        var preview = await PreviewAsync(s, First);
        var work = Task.WhenAll(Enumerable.Range(0, 12).Select(async i =>
        {
            await Task.Delay(i * 15, Ct);
            using var response = i % 3 == 0
                ? await Flows.PostAsync(Api.Sis, $"/fees/years/{s.Year}/issuing", new { due_on = First, invoices = preview.GetProperty("invoices").GetInt32(), total = Num(preview, "total") }, s.Admin)
                : await Flows.PostAsync(Api.Sis, "/documents", new { student_id = student, kind = "enrollment", visible_to_guardian = false }, s.Admin);
            Assert.True(response.StatusCode is HttpStatusCode.OK or HttpStatusCode.Created or HttpStatusCode.Conflict, response.StatusCode.ToString());
        }));
        await Api.GoLiveAsync(s.School.TenantId);
        await work;

        // ما بقي صدر كله بعد الاشتراك: لا ختم تجربة، ولا فاتورة بلا ربط حقيقي، والترقيم من واحد بلا فجوة
        Assert.Equal(0, await SisAsync($"SELECT count(*) FROM documents.document WHERE tenant_id = '{s.School.TenantId}' AND (snapshot ->> 'trial')::boolean"));
        Assert.Equal(0, await SisAsync($"SELECT count(*) FROM fees.invoice WHERE tenant_id = '{s.School.TenantId}'"));
        Assert.Equal(0, await SisAsync($"SELECT count(*) - coalesce(max(right(number, 6)::int), 0) FROM documents.document WHERE tenant_id = '{s.School.TenantId}'"));
    }

    // ---------------------------------------------------------------- الطلب والدفع

    [Fact]
    public async Task An_order_is_paid_once_at_the_price_we_calculate_and_makes_one_contract()
    {
        await Api.PlatformSellerAsync();
        var s = await SignedUpAsync(ready: false);
        await DetailsAsync(s);
        var old = Sadad(await OrderAsync(s, "sis-essentials", 150));
        var page = await OrderAsync(s, "sis-complete", 600, installments: 2);
        Assert.Equal(15122.5m, page.GetProperty("order").GetProperty("amount").GetDecimal()); // نصف 30,245: السعر منا، والطلب يحمل الخطة والعدد وحدهما
        Assert.Equal(1, await CoreAsync($"SELECT count(*) FROM commerce.saas_order WHERE school_id = '{s.School.TenantId}' AND status = 'open'"));

        // بالبطاقة، ثم سُدد رقم الطلب القديم أيضًا: عقد واحد، والزائد يُسجَّل لفاتورته ولا يضيع
        var url = (await CoreCallAsync(HttpMethod.Post, "/subscription/order/card", s.Admin, new { save_card = false })).GetProperty("url").GetString()!;
        await BillingTests.PayPageAsync(Host, url, save: false);
        await PayNumberAsync(old);
        Assert.Equal(1, await CoreAsync($"SELECT count(*) FROM commerce.contract c JOIN commerce.subscription_coverage v ON v.tenant_id = '{s.School.TenantId}' JOIN commerce.subscription b ON b.id = v.subscription_id AND b.customer_account_id = c.customer_account_id"));
        Assert.Equal(2, await CoreAsync($"SELECT count(*) FROM commerce.saas_order WHERE school_id = '{s.School.TenantId}' AND status = 'paid'"));
        Assert.Equal(2, await CoreAsync($"SELECT count(*) FROM commerce.saas_payment p JOIN commerce.saas_checkout c ON c.id = p.checkout_id JOIN commerce.saas_order o ON o.id = c.order_id WHERE o.school_id = '{s.School.TenantId}'"));
        await Core<Clearance>().RunAsync(DateTimeOffset.UtcNow, Ct);
        var view = await CoreCallAsync(HttpMethod.Get, "/subscription", s.Admin);
        Assert.Equal(("active", "sis-complete"), (view.GetProperty("stage").GetProperty("state").GetString(), view.GetProperty("plan").GetString()));

        // عقد قائم: لا طلب ثانٍ من هنا
        Assert.Equal("contracted", (await CoreCallAsync(HttpMethod.Get, "/subscription/order", s.Admin)).GetProperty("obstacle").GetString());
        Assert.Equal("contracted", RegistrationTests.Code(await OrderAsync(s, status: HttpStatusCode.Conflict)));
        await CoreCallAsync(HttpMethod.Post, "/subscription/order/card", s.Admin, new { save_card = false }, HttpStatusCode.NotFound);

        // موظف بلا إذن الاشتراك لا يراه ولا يطلبه
        var teacher = await Api.StaffAsync(s.Admin, "registrar");
        await CoreCallAsync(HttpMethod.Get, "/subscription/order", teacher, null, HttpStatusCode.Forbidden);
        await CoreCallAsync(HttpMethod.Post, "/subscription/order", teacher, new { plan = "sis-complete", students = 1, term_years = 1, installments = 1, terms_version = Terms }, HttpStatusCode.Forbidden);
    }

    [Fact]
    public async Task A_trial_that_ended_still_subscribes_and_an_order_paid_after_we_signed_goes_to_that_invoice()
    {
        await Api.PlatformSellerAsync();
        var s = await SignedUpAsync(ready: false);
        await DetailsAsync(s);
        var number = Sadad(await OrderAsync(s, students: 150));
        var later = DateTimeOffset.UtcNow.AddDays(31);
        var id = (await Host.CoreDb.QueryAsync($"SELECT subscription_id FROM commerce.subscription_coverage WHERE tenant_id = '{s.School.TenantId}'", r => r.GetGuid(0)))[0];
        await Core<BillingEngine>().RunOneAsync(id, new TenantId(s.School.TenantId), later, Ct);
        Assert.Equal("read_only", (await CoreCallAsync(HttpMethod.Get, "/subscription", s.Admin)).GetProperty("stage").GetProperty("state").GetString());

        // وقّعنا معهم عقدًا، ثم سددوا رقم طلبهم: المال على فاتورة العقد
        var op = await Api.OperatorAsync();
        await CoreCallAsync(HttpMethod.Post, $"/ops/schools/{s.School.TenantId}/contract", op, new { plan = "sis-complete", students = 150, starts_on = DateOnly.FromDateTime(DateTime.UtcNow.AddHours(3)), term_years = 1, installments = 1, assisted_setup = false, document_ref = "عقد" }, HttpStatusCode.Created);
        await Core<Clearance>().RunAsync(DateTimeOffset.UtcNow, Ct);
        await PayNumberAsync(number);
        var view = await CoreCallAsync(HttpMethod.Get, "/subscription", s.Admin);
        var bill = Assert.Single(view.GetProperty("invoices").EnumerateArray());
        Assert.Equal(("active", "paid", 10350m), (view.GetProperty("stage").GetProperty("state").GetString(), bill.GetProperty("status").GetString(), bill.GetProperty("paid").GetDecimal()));
        await ClearedAsync(s);
    }
}
