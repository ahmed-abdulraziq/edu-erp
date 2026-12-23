using System.Net;
using System.Net.Http.Headers;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;
using ClosedXML.Excel;
using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Sis.EInvoice;
using EduErp.Sis.EInvoice.Zatca;
using EduErp.Sis.Fees.Billing;
using EduErp.Sis.Fees.Documents;
using Microsoft.Extensions.DependencyInjection;
using RabbitMQ.Client;

namespace EduErp.Api.Tests;

/// <summary>
/// الشريحة 1أ، المرحلة 3: إعداد الرسوم، وإصدار القسط بلا تكرار، وسلسلة فاتورة، والإشعار الدائن، والأرصدة الافتتاحية،
/// وما يراه ولي الأمر. كل اختبار ينشئ مدرسته.
/// </summary>
public sealed class FeeTests(ApiHost host)
{
    private readonly Flows _api = new(host);

    private const string First = "2026-09-15";
    private const string Second = "2027-01-17";

    private sealed record Setup(School School, Session Admin, Guid Year, Dictionary<string, Guid> Grades);

    private static readonly object Seller = new
    {
        registration_name = "مدارس النموذج الأهلية",
        vat_number = "399999999900003",
        commercial_registration = "1010010000",
        street = "طريق الملك فهد",
        building_number = "1234",
        district = "العليا",
        city = "الرياض",
        postal_zone = "12211",
    };

    private async Task<JsonElement> GetAsync(string url, Session session) => await Flows.ReadAsync(await Flows.GetAsync(_api.Sis, url, session), HttpStatusCode.OK);

    private static async Task<string> RefusedAsync(HttpResponseMessage response, HttpStatusCode status = HttpStatusCode.Conflict) =>
        RegistrationTests.Code(await Flows.ReadAsync(response, status));

    /// <summary>مدرسة بعام مفتوح ورسوم: دراسية 12,000 للخامس و15,000 للأول المتوسط و17,000 للثالث الثانوي، وكتب 500.</summary>
    private async Task<Setup> SetupAsync(bool approve = true, bool seller = true)
    {
        var school = await _api.CreateSchoolAsync();
        var (_, admin) = await _api.SchoolAdminAsync(school);
        var (year, grades) = await Academy.OpenYearAsync(_api, admin, "2026-2027");
        var s = new Setup(school, admin, year, grades);
        await RegistrationTests.EventuallyAsync(() => GetAsync("/fees/settings", admin), x => x.GetProperty("configured").GetBoolean());
        await Flows.ReadAsync(await SaveSetupAsync(s, approve), HttpStatusCode.OK);
        if (seller)
        {
            var status = await Flows.ReadAsync(await Flows.PutAsync(_api.Sis, "/einvoice/seller", Seller, admin), HttpStatusCode.OK);
            Assert.Equal(JsonValueKind.Null, status.GetProperty("problem").ValueKind);
        }

        return s;
    }

    private async Task<HttpResponseMessage> SaveSetupAsync(Setup s, bool approve, Action<JsonObject>? change = null)
    {
        var setup = JsonNode.Parse((await GetAsync($"/fees/years/{s.Year}/setup", s.Admin)).GetRawText())!.AsObject();
        setup["approve"] = approve;
        if ((string)setup["status"]! == "template")
        {
            JsonArray Amounts(decimal tuition) => [new JsonObject { ["item_code"] = "tuition", ["amount"] = tuition }, new JsonObject { ["item_code"] = "books", ["amount"] = 500 }];
            setup["grades"] = new JsonArray(
                new JsonObject { ["grade_id"] = s.Grades["G5"].ToString(), ["amounts"] = Amounts(12000) },
                new JsonObject { ["grade_id"] = s.Grades["G7"].ToString(), ["amounts"] = Amounts(15000) },
                new JsonObject { ["grade_id"] = s.Grades["G12"].ToString(), ["amounts"] = Amounts(17000) });
        }

        change?.Invoke(setup);
        return await Flows.PutAsync(_api.Sis, $"/fees/years/{s.Year}/setup", setup, s.Admin);
    }

    private static object Father(string phone, string name = "عبدالله القحطاني") => new
    {
        name = new { ar = name },
        phone,
        relationship = "father",
        is_financially_responsible = true,
        is_authorized_pickup = true,
        is_primary_contact = true,
    };

    private async Task<Guid> StudentAsync(Setup s, string name, string grade, object? guardian, string? id = null)
    {
        id ??= RegistrationTests.ValidId();
        var saudi = id.StartsWith('1');
        var created = await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, "/students", new
        {
            legal_name = new { ar = name, en = "Student" },
            birth_date = "2014-03-14",
            gender = "female",
            nationality = saudi ? "SA" : "EG",
            id_type = saudi ? "national_id" : "iqama",
            id_number = id,
            grade_id = s.Grades[grade],
            guardians = guardian is null ? new[] { new { name = new { ar = "بلا مسؤولية" }, phone = Flows.UniquePhone(), relationship = "mother", is_financially_responsible = false, is_authorized_pickup = true, is_primary_contact = true } } : (object)new[] { guardian },
        }, s.Admin), HttpStatusCode.Created);
        return created.GetProperty("id").GetGuid();
    }

    private Task<JsonElement> PreviewAsync(Setup s, string due) => GetAsync($"/fees/years/{s.Year}/issuing/preview?due_on={due}", s.Admin);

    private async Task<JsonElement> IssueAsync(Setup s, string due)
    {
        var preview = await PreviewAsync(s, due);
        return await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, $"/fees/years/{s.Year}/issuing",
            new { due_on = due, invoices = preview.GetProperty("invoices").GetInt32(), total = preview.GetProperty("total").GetDecimal() }, s.Admin), HttpStatusCode.OK);
    }

    private async Task<JsonElement> OnlyInvoiceAsync(Setup s, string? q = null)
    {
        var page = await GetAsync($"/fees/invoices?year_id={s.Year}" + (q is null ? "" : $"&q={Uri.EscapeDataString(q)}"), s.Admin);
        var item = Assert.Single(page.GetProperty("items").EnumerateArray());
        return await GetAsync($"/fees/invoices/{item.GetProperty("id").GetGuid()}", s.Admin);
    }

    private Task<HttpResponseMessage> CreditAsync(Setup s, Guid invoice, object lines, string reason = "correction", bool release = false, Guid? request = null, string? note = null) =>
        Flows.PostAsync(_api.Sis, $"/fees/invoices/{invoice}/credit-notes", new { request_id = request ?? Guid.NewGuid(), reason_code = reason, note, lines, release }, s.Admin);

    private T Service<T>() where T : notnull => host.Sis.Services.GetRequiredService<T>();

    private static decimal Num(JsonElement e, string name) => e.GetProperty(name).GetDecimal();

    // ------------------------------------------------------------- الإعداد

    [Fact]
    public async Task The_fee_setup_starts_from_the_template_and_protects_what_was_issued()
    {
        var s = await SetupAsync();
        var setup = await GetAsync($"/fees/years/{s.Year}/setup", s.Admin);
        Assert.Equal("approved", setup.GetProperty("status").GetString());
        Assert.Equal(["termly", "single", "monthly"], setup.GetProperty("plans").EnumerateArray().Select(p => p.GetProperty("code").GetString()).OrderBy(c => c switch { "termly" => 0, "single" => 1, _ => 2 }));
        Assert.Equal(30, Num(setup.GetProperty("options"), "discount_cap_percent"));
        Assert.Equal("education", setup.GetProperty("items")[0].GetProperty("tax_category").GetString());
        Assert.All(setup.GetProperty("items").EnumerateArray().Skip(1), i => Assert.Equal("standard", i.GetProperty("tax_category").GetString()));

        // إصدار قديم يُرفض، ونسب لا تكمل 100 تُرفض
        Assert.Equal("version_conflict", await RefusedAsync(await SaveSetupAsync(s, true, x => x["version"] = (int)x["version"]! - 1)));
        await Flows.ReadAsync(await SaveSetupAsync(s, true, x => x["plans"]![0]!["installments"]![0]!["percent"] = 41), HttpStatusCode.BadRequest);

        await StudentAsync(s, "سارة", "G5", Father(Flows.UniquePhone()));
        await IssueAsync(s, First);

        // خطة صدر منها قسط لا يتغير قسطها الصادر، والمبلغ الجديد يسري على القادم وحده
        Assert.Equal("installment_already_issued", await RefusedAsync(await SaveSetupAsync(s, true, x => PlanOf(x, "termly")["installments"]![0]!["due_on"] = "2026-09-20")));
        await Flows.ReadAsync(await SaveSetupAsync(s, true, x => GradeOf(x, s.Grades["G5"])["amounts"]![0]!["amount"] = 14000), HttpStatusCode.OK);
        Assert.Equal(4800 + 575, Num(await OnlyInvoiceAsync(s), "total"));
        Assert.Equal((14000 * 0.3m), Num(await PreviewAsync(s, Second), "total"));
        Assert.Equal("fee_item_in_use", await RefusedAsync(await SaveSetupAsync(s, true, x =>
        {
            x["items"]!.AsArray().RemoveAt(1);
            foreach (var g in x["grades"]!.AsArray().Where(g => g!["amounts"]!.AsArray().Count > 1))
            {
                g!["amounts"]!.AsArray().RemoveAt(1);
            }
        })));

        static JsonNode PlanOf(JsonObject x, string code) => x["plans"]!.AsArray().First(p => (string)p!["code"]! == code)!;
        static JsonNode GradeOf(JsonObject x, Guid grade) => x["grades"]!.AsArray().First(g => (string)g!["grade_id"]! == grade.ToString())!;
    }

    // ------------------------------------------------------------- الإصدار

    [Fact]
    public async Task One_invoice_per_guardian_with_sibling_discount_and_never_a_second_one()
    {
        var s = await SetupAsync();
        var phone = Flows.UniquePhone();
        await StudentAsync(s, "ريم الصغرى", "G5", Father(phone));
        await StudentAsync(s, "محمد الكبير", "G12", Father(phone));
        await StudentAsync(s, "سارة الوسطى", "G7", Father(phone));
        await StudentAsync(s, "أحمد المقيم", "G5", Father(Flows.UniquePhone(), "أحمد يوسف"), RegistrationTests.ValidId('2'));
        await StudentAsync(s, "بلا مسؤول", "G5", null);
        await StudentAsync(s, "صف بلا رسوم", "G1", Father(Flows.UniquePhone()));

        var preview = await PreviewAsync(s, First);
        Assert.Equal((2, 4), (preview.GetProperty("invoices").GetInt32(), preview.GetProperty("students").GetInt32()));
        Assert.Equal(["no_payer", "no_structure"], preview.GetProperty("blocked").EnumerateArray().Select(b => b.GetProperty("reason").GetString()!).Order());

        // الأسرة: 6,800 و6,000 بخصم 10% و4,800 بخصم 15%، وكتب 500 لكل منهم بضريبتها. والمقيم: 15% على الدراسية أيضًا
        const decimal Family = 6800 + 5400 + 4080 + (3 * 575);
        const decimal Resident = (4800 * 1.15m) + 575;
        Assert.Equal(Family + Resident, Num(preview, "total"));

        // ما تغيّر بعد المعاينة لا يصدر
        var issue = $"/fees/years/{s.Year}/issuing";
        Assert.Equal("preview_outdated", await RefusedAsync(await Flows.PostAsync(_api.Sis, issue, new { due_on = First, invoices = 1, total = Family }, s.Admin)));

        // طلبان معًا: واحد يصدر، والثاني يجد القسط مفوترًا
        var body = new { due_on = First, invoices = 2, total = Family + Resident };
        var results = await Task.WhenAll(Flows.PostAsync(_api.Sis, issue, body, s.Admin), Flows.PostAsync(_api.Sis, issue, body, s.Admin));
        var issued = new List<int>();
        foreach (var r in results)
        {
            issued.Add((await Flows.ReadAsync(r, HttpStatusCode.OK)).GetProperty("invoices").GetInt32());
        }

        Assert.Equal([0, 2], issued.Order());
        Assert.Equal(0, (await IssueAsync(s, First)).GetProperty("invoices").GetInt32());
        Assert.Equal(2, (await GetAsync($"/fees/invoices?year_id={s.Year}", s.Admin)).GetProperty("total").GetInt32());

        var family = await OnlyInvoiceAsync(s, "القحطاني");
        Assert.Equal(["محمد الكبير", "سارة الوسطى", "ريم الصغرى"], family.GetProperty("students").EnumerateArray().Select(x => x.GetProperty("name").GetProperty("ar").GetString()));
        Assert.Equal((19100m, 1320m, 225m, Family), (Num(family, "subtotal"), Num(family, "discount"), Num(family, "tax"), Num(family, "total")));
        Assert.StartsWith("FEE-2026-", family.GetProperty("number").GetString(), StringComparison.Ordinal);

        // الشاشة: القسط الأول كله صدر إلا الموقوفين، وما بعده لم يصدر
        var overview = await GetAsync(issue, s.Admin);
        Assert.Equal(Second, overview.GetProperty("next_due_on").GetString());
        var batch = overview.GetProperty("batches").EnumerateArray().First(b => b.GetProperty("due_on").GetString() == First);
        Assert.Equal((6, 4), (batch.GetProperty("students").GetInt32(), batch.GetProperty("billed").GetInt32()));
        Assert.Equal(2, Assert.Single(overview.GetProperty("runs").EnumerateArray()).GetProperty("invoice_count").GetInt32());
    }

    [Fact]
    public async Task The_scheduled_job_issues_once_inside_the_window_from_six_in_the_morning()
    {
        var s = await SetupAsync();
        await StudentAsync(s, "سارة", "G5", Father(Flows.UniquePhone()));
        var job = Service<IssueJob>();
        async Task<long> CountAsync() => await host.SisDb.ScalarAsync($"SELECT count(*) FROM fees.invoice WHERE tenant_id = '{s.School.TenantId}'");

        await job.RunOnceAsync(new DateTimeOffset(2027, 1, 2, 9, 0, 0, TimeSpan.FromHours(3)), CancellationToken.None); // قبل المدة بيوم
        await job.RunOnceAsync(new DateTimeOffset(2027, 1, 3, 5, 59, 0, TimeSpan.FromHours(3)), CancellationToken.None); // قبل السادسة
        Assert.Equal(0, await CountAsync());
        await job.RunOnceAsync(new DateTimeOffset(2027, 1, 3, 6, 1, 0, TimeSpan.FromHours(3)), CancellationToken.None);
        Assert.Equal(1, await CountAsync());

        // طالب سُجّل بعد الإصدار يصدر له في اليوم التالي، ولا تتكرر الأولى
        await StudentAsync(s, "ريم", "G5", Father(Flows.UniquePhone()));
        await job.RunOnceAsync(new DateTimeOffset(2027, 1, 3, 12, 0, 0, TimeSpan.FromHours(3)), CancellationToken.None);
        Assert.Equal(1, await CountAsync());
        await job.RunOnceAsync(new DateTimeOffset(2027, 1, 4, 6, 1, 0, TimeSpan.FromHours(3)), CancellationToken.None);
        Assert.Equal(2, await CountAsync());
        Assert.Equal(2, await host.SisDb.ScalarAsync($"SELECT count(*) FROM fees.issue_run WHERE tenant_id = '{s.School.TenantId}' AND trigger = 'scheduled'"));
    }

    [Fact]
    public async Task Nothing_is_issued_before_approval_and_seller_details()
    {
        var s = await SetupAsync(approve: false, seller: false);
        await StudentAsync(s, "سارة", "G5", Father(Flows.UniquePhone()));
        var url = $"/fees/years/{s.Year}/issuing";
        var preview = await PreviewAsync(s, First);
        Assert.Equal((false, "seller_missing"), (preview.GetProperty("fees_approved").GetBoolean(), preview.GetProperty("e_invoice_problem").GetString()));
        Assert.Equal("einvoice_seller_missing", await RefusedAsync(await Flows.PostAsync(_api.Sis, url, new { due_on = First, invoices = 1, total = 1 }, s.Admin)));
        await Flows.ReadAsync(await Flows.PutAsync(_api.Sis, "/einvoice/seller", new { registration_name = "م", vat_number = "123" }, s.Admin), HttpStatusCode.BadRequest);
        await Flows.ReadAsync(await Flows.PutAsync(_api.Sis, "/einvoice/seller", Seller, s.Admin), HttpStatusCode.OK);
        Assert.Equal("fees_not_approved", await RefusedAsync(await Flows.PostAsync(_api.Sis, url, new { due_on = First, invoices = 1, total = 1 }, s.Admin)));

        // المسجّل لا يرى الرسوم، والمحصّل يراها ولا يصدرها
        var registrar = await _api.StaffAsync(s.Admin, "registrar");
        Assert.Equal(HttpStatusCode.Forbidden, (await Flows.PostAsync(_api.Sis, url, new { due_on = First, invoices = 1, total = 1 }, registrar)).StatusCode);
        var cashier = await _api.StaffAsync(s.Admin, "cashier");
        Assert.Equal(HttpStatusCode.OK, (await Flows.GetAsync(_api.Sis, "/fees/invoices", cashier)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await Flows.PostAsync(_api.Sis, url, new { due_on = First, invoices = 1, total = 1 }, cashier)).StatusCode);
    }

    // ------------------------------------------------------------- فاتورة

    [Fact]
    public async Task Every_invoice_and_credit_note_is_signed_into_one_chain_and_reported()
    {
        var s = await SetupAsync();
        string[] sisters = [RegistrationTests.ValidId(), RegistrationTests.ValidId()];
        for (var i = 0; i < 3; i++)
        {
            var father = Father(Flows.UniquePhone(), $"ولي {i}");
            await StudentAsync(s, $"طالبة {i}", "G5", father, i == 1 ? sisters[0] : null);
            if (i == 1)
            {
                await StudentAsync(s, "أختها الكبرى", "G7", father, sisters[1]);
            }
        }

        await IssueAsync(s, First);
        var invoice = (await GetAsync("/fees/invoices?q=" + Uri.EscapeDataString("ولي 1"), s.Admin)).GetProperty("items")[0].GetProperty("id").GetGuid();
        var books = (await GetAsync($"/fees/invoices/{invoice}", s.Admin)).GetProperty("lines").EnumerateArray().First(l => Num(l, "tax_rate") == 15);
        await Flows.ReadAsync(await CreditAsync(s, invoice, new[] { new { invoice_line_id = books.GetProperty("id").GetGuid(), amount = 100 } }), HttpStatusCode.Created);

        var documents = await host.SisDb.QueryAsync($"SELECT z.icv, z.invoice_hash, z.previous_hash, z.document_type, f.xml_gzip FROM einvoice.zatca_document z JOIN einvoice.document_file f USING (tenant_id, icv) WHERE tenant_id = '{s.School.TenantId}' ORDER BY icv",
            r => (Icv: r.GetInt64(0), Hash: r.GetString(1), Previous: r.GetString(2), Type: r.GetString(3), Xml: EInvoicing.Decompress(r.GetFieldValue<byte[]>(4))));
        Assert.Equal([1, 2, 3, 4], documents.Select(d => d.Icv));
        Assert.Equal(["invoice", "invoice", "invoice", "credit_note"], documents.Select(d => d.Type));
        Assert.Equal([SimplifiedInvoice.FirstPreviousHash, .. documents.SkipLast(1).Select(d => d.Hash)], documents.Select(d => d.Previous));
        Assert.All(documents, d => Assert.Equal(d.Hash, ZatcaSigner.InvoiceHash(ZatcaSigner.Load(d.Xml))));

        // خانة المشتري لهوية واحدة (واجهة الهيئة ترفض غير ذلك)، وفي فاتورة الأختين يحمل كل سطر معفى هوية طالبته
        Assert.All(documents.Where(d => d.Type == "invoice"), d => Assert.Single(System.Text.RegularExpressions.Regex.Matches(d.Xml, "schemeID=\"NAT\"")));
        Assert.Single(documents, d => sisters.All(id => d.Xml.Contains($"هوية الطالب {id}</cbc:Name>", StringComparison.Ordinal)));

        // مستندات صدرت من الخدمة نفسها تمر بأداة الهيئة الرسمية مع عيّنات الأنواع (scripts/einvoice-check.sh)
        var output = Path.Combine(EInvoiceTests.RepoRoot(), "artifacts", "einvoice", "issued");
        Directory.CreateDirectory(output);
        foreach (var d in documents)
        {
            await File.WriteAllTextAsync(Path.Combine(output, $"{d.Icv:00}-{d.Type}.xml"), d.Xml);
        }

        var certificate = await host.SisDb.QueryAsync($"SELECT certificate FROM einvoice.signing_unit WHERE tenant_id = '{s.School.TenantId}'", r => r.GetFieldValue<byte[]>(0));
        await File.WriteAllTextAsync(Path.Combine(output, "test-certificate.pem"),
            new string(System.Security.Cryptography.PemEncoding.Write("CERTIFICATE", certificate[0])));

        await Service<UploadQueue>().RunOnceAsync(CancellationToken.None);
        var status = await GetAsync("/einvoice/status", s.Admin);
        Assert.Equal((0, 4, 0), (status.GetProperty("pending_count").GetInt32(), status.GetProperty("reported_count").GetInt32(), status.GetProperty("rejected_count").GetInt32()));
        Assert.Equal("reported", (await GetAsync($"/fees/invoices/{invoice}", s.Admin)).GetProperty("reporting").GetProperty("status").GetString());

        // المفتاح والسر لا يُحفظان مقروءين، والملف الأصلي يُنزَّل كما وُقّع
        Assert.Equal(0, await host.SisDb.ScalarAsync($"SELECT count(*) FROM einvoice.signing_unit WHERE tenant_id = '{s.School.TenantId}' AND encode(private_key_enc, 'escape') LIKE '%MIG%'"));
        var xml = await Flows.GetAsync(_api.Sis, $"/einvoice/documents/{invoice}/xml", s.Admin);
        Assert.Contains(await xml.Content.ReadAsStringAsync(), documents.Select(d => d.Xml));
    }

    [Fact]
    public async Task A_failing_gateway_is_retried_later_and_a_rejection_is_shown()
    {
        var s = await SetupAsync();
        await StudentAsync(s, "سارة", "G5", Father(Flows.UniquePhone()));
        await StudentAsync(s, "ريم", "G5", Father(Flows.UniquePhone()));
        await IssueAsync(s, First);
        var answers = new Queue<SubmissionResult>(
        [
            new(SubmissionResult.Retry, "{}", "HTTP 503"),
            new(SubmissionResult.Rejected, "{\"reportingStatus\":\"NOT_REPORTED\"}", "BR-KSA-49: missing"),
        ]);
        using var queue = new UploadQueue(Service<TenantDataSource>(), Service<SigningUnits>(), new ScriptedGateways(answers),
            Microsoft.Extensions.Options.Options.Create(new EInvoiceOptions { Environment = "stub" }), Microsoft.Extensions.Logging.Abstractions.NullLogger<UploadQueue>.Instance);

        // الأول تعثر فتوقفت الدفعة، ولا شيء ضاع
        await queue.RunTenantAsync(new TenantId(s.School.TenantId), CancellationToken.None);
        Assert.Equal(2, await PendingAsync());
        Assert.Equal("HTTP 503", (await host.SisDb.QueryAsync($"SELECT last_error FROM einvoice.zatca_document WHERE tenant_id = '{s.School.TenantId}' AND icv = 1 AND next_attempt_at > now() + interval '30 seconds'", r => r.GetString(0))).Single());

        // حان موعد الإعادة: الأول يُرفض، والثاني يُبلَّغ
        await host.SisDb.ExecuteAsync($"UPDATE einvoice.zatca_document SET next_attempt_at = now() WHERE tenant_id = '{s.School.TenantId}'");
        await queue.RunTenantAsync(new TenantId(s.School.TenantId), CancellationToken.None);
        Assert.Equal(0, await PendingAsync());
        var rejected = Assert.Single((await GetAsync("/fees/invoices?filter=rejected", s.Admin)).GetProperty("items").EnumerateArray());
        var detail = await GetAsync($"/fees/invoices/{rejected.GetProperty("id").GetGuid()}", s.Admin);
        Assert.StartsWith("BR-KSA-49", detail.GetProperty("reporting").GetProperty("error").GetString(), StringComparison.Ordinal);

        Task<long> PendingAsync() => host.SisDb.ScalarAsync($"SELECT count(*) FROM einvoice.zatca_document WHERE tenant_id = '{s.School.TenantId}' AND status = 'pending'");
    }

    private sealed class ScriptedGateways(Queue<SubmissionResult> answers) : IZatcaGateways, IZatcaGateway
    {
        public IZatcaGateway For(string environment) => this;

        public Task<ZatcaCredential> RequestComplianceAsync(string csrPem, string otp, CancellationToken ct) => throw new NotSupportedException();

        public Task CheckComplianceAsync(ZatcaCredential compliance, OutgoingDocument document, CancellationToken ct) => throw new NotSupportedException();

        public Task<ZatcaCredential> RequestProductionAsync(ZatcaCredential compliance, CancellationToken ct) => throw new NotSupportedException();

        public Task<SubmissionResult> ReportAsync(string token, string secret, OutgoingDocument document, CancellationToken ct) =>
            Task.FromResult(answers.Count > 0 ? answers.Dequeue() : new SubmissionResult(SubmissionResult.Reported, "{}", null));
    }

    // ------------------------------------------------------------- الإشعار الدائن

    [Fact]
    public async Task A_credit_note_corrects_an_issued_invoice_and_a_full_one_frees_the_installment()
    {
        var s = await SetupAsync();
        var student = await StudentAsync(s, "سارة", "G5", Father(Flows.UniquePhone()));
        await IssueAsync(s, First);
        var invoice = await OnlyInvoiceAsync(s);
        var id = invoice.GetProperty("id").GetGuid();
        var lines = invoice.GetProperty("lines").EnumerateArray().ToDictionary(l => Num(l, "tax_rate"), l => l.GetProperty("id").GetGuid());

        // ما لا معنى له يُرفض: أكثر من السطر، وسبب الانسحاب من هنا، و«آخر» بلا بيان
        Assert.Equal("exceeds_line", await RefusedAsync(await CreditAsync(s, id, new[] { new { invoice_line_id = lines[15], amount = 500.01 } })));
        Assert.Equal(HttpStatusCode.BadRequest, (await CreditAsync(s, id, new[] { new { invoice_line_id = lines[15], amount = 1 } }, "withdrawal_prorate")).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await CreditAsync(s, id, new[] { new { invoice_line_id = lines[15], amount = 1 } }, "other")).StatusCode);

        // ثلاثة أثلاث من الكتب: 75 ضريبة لا تنقص هللة ولا تزيد. وتكرار الطلب يعيد الإشعار نفسه
        var request = Guid.NewGuid();
        var one = await Flows.ReadAsync(await CreditAsync(s, id, new[] { new { invoice_line_id = lines[15], amount = 166.67 } }, request: request), HttpStatusCode.Created);
        var again = await Flows.ReadAsync(await CreditAsync(s, id, new[] { new { invoice_line_id = lines[15], amount = 166.67 } }, request: request), HttpStatusCode.Created);
        Assert.Equal(one.GetProperty("id").GetGuid(), again.GetProperty("id").GetGuid());
        await Flows.ReadAsync(await CreditAsync(s, id, new[] { new { invoice_line_id = lines[15], amount = 166.67 } }), HttpStatusCode.Created);
        var last = await Flows.ReadAsync(await CreditAsync(s, id, new[] { new { invoice_line_id = lines[15], amount = 166.66 } }), HttpStatusCode.Created);
        Assert.Equal((25m, 25m), (Num(one, "tax"), Num(last, "tax")));
        Assert.Equal(4800, Num(await GetAsync($"/fees/invoices/{id}", s.Admin), "outstanding"));

        // إعادة الإصدار: لا تُطلب وعلى الطالب باقٍ، ثم تُعاد الفاتورة كلها فيصدر له القسط من جديد بخصمه
        Assert.Equal("release_needs_full_credit", await RefusedAsync(await CreditAsync(s, id, new[] { new { invoice_line_id = lines[0], amount = 100 } }, release: true)));
        Assert.Equal(0, (await PreviewAsync(s, First)).GetProperty("invoices").GetInt32());
        await Flows.ReadAsync(await CreditAsync(s, id, new[] { new { invoice_line_id = lines[0], amount = 4800 } }, "discount_granted", release: true), HttpStatusCode.Created);
        await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, $"/students/{student}/fees/discounts", new { type_code = "staff" }, s.Admin), HttpStatusCode.OK);
        Assert.Equal(1, (await IssueAsync(s, First)).GetProperty("invoices").GetInt32());
        var page = await GetAsync($"/fees/invoices?year_id={s.Year}", s.Admin);
        Assert.Equal(2, page.GetProperty("total").GetInt32());
        Assert.Equal(2400 + 575, Num(page, "outstanding"));
        Assert.Equal(4, (await GetAsync($"/fees/credit-notes?year_id={s.Year}", s.Admin)).GetArrayLength());
    }

    [Fact]
    public async Task Invoice_and_credit_note_events_match_their_contract()
    {
        await using var connection = await new ConnectionFactory { Uri = new Uri(host.BrokerUri) }.CreateConnectionAsync();
        await using var channel = await connection.CreateChannelAsync();
        var capture = (await channel.QueueDeclareAsync($"contract.{Guid.NewGuid():N}", durable: false, exclusive: true, autoDelete: true)).QueueName;
        await channel.QueueBindAsync(capture, "sis.events", "fee-invoice.#");
        var s = await SetupAsync();
        await StudentAsync(s, "سارة", "G5", Father(Flows.UniquePhone()));
        await IssueAsync(s, First);
        var invoice = await OnlyInvoiceAsync(s);
        await Flows.ReadAsync(await CreditAsync(s, invoice.GetProperty("id").GetGuid(), new[] { new { invoice_line_id = invoice.GetProperty("lines")[0].GetProperty("id").GetGuid(), amount = 10 } }), HttpStatusCode.Created);

        var seen = new List<(string Type, int Version)>();
        var deadline = DateTime.UtcNow.AddSeconds(20);
        while (seen.Count < 2 && DateTime.UtcNow < deadline)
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
            var message = Contract.Messages[type];
            Assert.Equal(message.Address, delivery.RoutingKey);
            Assert.True(message.Validate(json, out var errors), $"{type}: {errors}\n{json.ToJsonString()}");
            seen.Add((type, (int)json["aggregate"]!["version"]!));
        }

        Assert.Equal([("FeeInvoiceIssued", 1), ("FeeCreditNoteIssued", 2)], seen);
    }

    // ------------------------------------------------------------- رسوم الطالب

    [Fact]
    public async Task A_student_plan_and_discounts_show_what_will_be_invoiced()
    {
        var s = await SetupAsync();
        var student = await StudentAsync(s, "سارة", "G5", Father(Flows.UniquePhone()));
        var fees = await GetAsync($"/students/{student}/fees", s.Admin);
        Assert.Equal(12000 + 575, Num(fees, "year_total"));
        Assert.Equal(3, fees.GetProperty("installments").GetArrayLength());

        // المنحة قيمتها في قرارها، وغيرها قيمته من الإعداد
        var grant = $"/students/{student}/fees/discounts";
        Assert.Equal(HttpStatusCode.BadRequest, (await Flows.PostAsync(_api.Sis, grant, new { type_code = "scholarship" }, s.Admin)).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await Flows.PostAsync(_api.Sis, grant, new { type_code = "merit", value = 50 }, s.Admin)).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await Flows.PostAsync(_api.Sis, grant, new { type_code = "sibling_2" }, s.Admin)).StatusCode);
        var granted = await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, grant, new { type_code = "scholarship", value = 25 }, s.Admin), HttpStatusCode.OK);
        Assert.Equal(9000 + 575, Num(granted, "year_total"));
        Assert.Equal("discount_already_granted", await RefusedAsync(await Flows.PostAsync(_api.Sis, grant, new { type_code = "scholarship", value = 30 }, s.Admin)));
        using (var request = new HttpRequestMessage(HttpMethod.Delete, $"{grant}/{granted.GetProperty("discounts")[0].GetProperty("id").GetGuid()}"))
        {
            request.Headers.Authorization = new("Bearer", s.Admin.AccessToken);
            Assert.Equal(12000 + 575, Num(await Flows.ReadAsync(await _api.Sis.SendAsync(request), HttpStatusCode.OK), "year_total"));
        }

        var monthly = fees.GetProperty("plans").EnumerateArray().First(p => p.GetProperty("name").GetProperty("en").GetString() == "Monthly").GetProperty("id").GetGuid();
        var changed = await Flows.ReadAsync(await Flows.PutAsync(_api.Sis, $"/students/{student}/fees/plan", new { plan_id = monthly }, s.Admin), HttpStatusCode.OK);
        Assert.Equal(10, changed.GetProperty("installments").GetArrayLength());
        Assert.Equal(12000 + 575, Num(changed, "year_total"));

        await IssueAsync(s, First);
        Assert.Equal(1200 + 575, Num(await OnlyInvoiceAsync(s), "total"));
        Assert.Equal("installment_already_issued", await RefusedAsync(await Flows.PutAsync(_api.Sis, $"/students/{student}/fees/plan", new { plan_id = (Guid?)null }, s.Admin)));
        var after = await GetAsync($"/students/{student}/fees", s.Admin);
        Assert.True(after.GetProperty("plan_locked").GetBoolean());
        Assert.StartsWith("FEE-", after.GetProperty("installments")[0].GetProperty("invoice_number").GetString(), StringComparison.Ordinal);
    }

    // ------------------------------------------------------------- الأرصدة الافتتاحية

    private async Task<HttpResponseMessage> UploadAsync(string url, Session session, IEnumerable<object[]> rows, string? dueOn = null)
    {
        using var workbook = new XLWorkbook();
        var sheet = workbook.AddWorksheet("Sheet1");
        var line = 1;
        foreach (var row in rows.Prepend(["رقم الطالب", "الاسم", "الرصيد"]))
        {
            for (var i = 0; i < row.Length; i++)
            {
                sheet.Cell(line, i + 1).Value = row[i] is double n ? n : (string)row[i];
            }

            line++;
        }

        using var stream = new MemoryStream();
        workbook.SaveAs(stream);
        using var content = new MultipartFormDataContent();
        var part = new ByteArrayContent(stream.ToArray());
        part.Headers.ContentType = new MediaTypeHeaderValue("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
        content.Add(part, "file", "balances.xlsx");
        if (dueOn is not null)
        {
            content.Add(new StringContent(dueOn), "due_on");
        }

        using var request = new HttpRequestMessage(HttpMethod.Post, url) { Content = content };
        request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", session.AccessToken);
        return await _api.Sis.SendAsync(request);
    }

    [Fact]
    public async Task Opening_balances_are_checked_then_issued_once_and_are_not_reported()
    {
        var s = await SetupAsync();
        var phone = Flows.UniquePhone();
        foreach (var name in new[] { "سارة", "ريم" })
        {
            await StudentAsync(s, name, "G5", Father(phone));
        }

        var other = await StudentAsync(s, "أحمد", "G7", Father(Flows.UniquePhone()));
        var numbers = await host.SisDb.QueryAsync($"SELECT student_number FROM student.student WHERE tenant_id = '{s.School.TenantId}' ORDER BY student_number", r => r.GetString(0));

        var check = await Flows.ReadAsync(await UploadAsync("/fees/opening-balances/check", s.Admin,
            [[numbers[0], "", 1500.5], [numbers[1], "", "٢٬٠٠٠"], ["999999", "", 10.0], [numbers[2], "", "ألف"], [numbers[0], "", 5.0]]), HttpStatusCode.OK);
        Assert.Equal([(4, "student_unknown"), (5, "amount_invalid"), (6, "student_twice")],
            check.GetProperty("issues").EnumerateArray().Select(i => (i.GetProperty("row").GetInt32(), i.GetProperty("code").GetString()!)));
        Assert.Equal("import_has_errors", await RefusedAsync(await UploadAsync("/fees/opening-balances", s.Admin, [[numbers[0], "", 1500.5], ["999999", "", 10.0]])));

        object[][] rows = [[numbers[0], "", 1500.5], [numbers[1], "", "٢٬٠٠٠"], [numbers[2], "", 0.0]];
        var issued = await Flows.ReadAsync(await UploadAsync("/fees/opening-balances", s.Admin, rows, "2027-01-31"), HttpStatusCode.OK);
        Assert.Equal((1, 1, 3500.5m), (issued.GetProperty("issued").GetInt32(), issued.GetProperty("skipped").GetInt32(), Num(issued, "total")));
        Assert.Equal("import_has_errors", await RefusedAsync(await UploadAsync("/fees/opening-balances", s.Admin, rows)));

        var invoice = await OnlyInvoiceAsync(s);
        Assert.Equal((true, 0m, 3500.5m, "2027-01-31"), (invoice.GetProperty("is_opening_balance").GetBoolean(), Num(invoice, "tax"), Num(invoice, "outstanding"), invoice.GetProperty("due_on").GetString()));
        Assert.Equal(JsonValueKind.Null, invoice.GetProperty("reporting").ValueKind);
        Assert.Equal(0, await host.SisDb.ScalarAsync($"SELECT count(*) FROM einvoice.zatca_document WHERE tenant_id = '{s.School.TenantId}'"));

        // لا يمنع القسط، ويُصحَّح بإشعار دائن بلا مستند ضريبي
        await Flows.ReadAsync(await CreditAsync(s, invoice.GetProperty("id").GetGuid(), new[] { new { invoice_line_id = invoice.GetProperty("lines")[0].GetProperty("id").GetGuid(), amount = 100 } }), HttpStatusCode.Created);
        Assert.Equal(2, (await IssueAsync(s, First)).GetProperty("invoices").GetInt32());
        Assert.Equal(2, await host.SisDb.ScalarAsync($"SELECT count(*) FROM einvoice.zatca_document WHERE tenant_id = '{s.School.TenantId}'"));
        Assert.NotEqual(Guid.Empty, other);

        var template = await Flows.GetAsync(_api.Sis, "/fees/opening-balances/template?locale=ar", s.Admin);
        using var book = new XLWorkbook(await template.Content.ReadAsStreamAsync());
        Assert.Contains(book.Worksheets.First().CellsUsed(), c => c.GetString() == numbers[2]);
    }

    // ------------------------------------------------------------- ولي الأمر

    [Fact]
    public async Task A_guardian_sees_and_opens_only_their_own_invoices()
    {
        var s = await SetupAsync();
        var phone = Flows.UniquePhone();
        await StudentAsync(s, "سارة", "G5", Father(phone));
        await StudentAsync(s, "أحمد", "G7", Father(Flows.UniquePhone(), "أسرة أخرى"));
        await IssueAsync(s, First);
        var (_, _, guardian) = await _api.GuardianAsync(s.School, phone);

        var mine = await GetAsync("/my/invoices", guardian);
        var item = Assert.Single(mine.GetProperty("items").EnumerateArray());
        Assert.Equal(4800 + 575, Num(mine, "outstanding"));
        Assert.Contains("هـ", item.GetProperty("due_on_hijri").GetProperty("ar").GetString(), StringComparison.Ordinal);
        var id = item.GetProperty("id").GetGuid();
        var detail = await GetAsync($"/my/invoices/{id}", guardian);
        Assert.Equal(9, Tlv.Decode(detail.GetProperty("qr").GetString()!).Count);

        var foreign = (await GetAsync("/fees/invoices?q=" + Uri.EscapeDataString("أسرة أخرى"), s.Admin)).GetProperty("items")[0].GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.NotFound, (await Flows.GetAsync(_api.Sis, $"/my/invoices/{foreign}", guardian)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await Flows.PostAsync(_api.Sis, $"/my/invoices/{foreign}/link", new { }, guardian)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await Flows.GetAsync(_api.Sis, $"/fees/invoices/{id}", guardian)).StatusCode);

        // الرابط يفتح بلا دخول، والمعدّل أو المنتهي لا يفتح
        var link = (await Flows.ReadAsync(await Flows.PostAsync(_api.Sis, $"/my/invoices/{id}/link", new { }, guardian), HttpStatusCode.OK)).GetProperty("path").GetString()!;
        var pdf = await Flows.GetAsync(_api.Sis, "/" + link);
        Assert.Equal(("application/pdf", HttpStatusCode.OK), (pdf.Content.Headers.ContentType!.MediaType, pdf.StatusCode));
        Assert.StartsWith("%PDF", Encoding.ASCII.GetString((await pdf.Content.ReadAsByteArrayAsync())[..8]), StringComparison.Ordinal);
        var tampered = link[..^3] + (link[^3] == 'A' ? 'B' : 'A') + link[^2..];
        Assert.Equal(HttpStatusCode.NotFound, (await Flows.GetAsync(_api.Sis, "/" + tampered)).StatusCode);
        var expired = DocumentToken.Create(Service<Platform.Security.FieldCipher>(), s.School.TenantId, Guid.NewGuid(), id, DateTimeOffset.UtcNow.AddSeconds(-1));
        Assert.Equal(HttpStatusCode.NotFound, (await Flows.GetAsync(_api.Sis, $"/documents/{expired}")).StatusCode);
    }

    // ------------------------------------------------------------- المستند

    [Fact]
    public void The_document_is_bilingual_with_both_calendars_and_spans_pages()
    {
        Assert.Equal("4 ربيع الآخر 1448هـ", DualDate.HijriText(new DateOnly(2026, 9, 15)));
        using var document = new FeeDocument();
        DocumentLine Line(string ar, string en, string student, decimal amount, decimal discount, string code, decimal rate) =>
            new(new(ar, en), new(student, null), "26-000123", amount, discount, code, rate, Math.Round((amount - discount) * rate / 100, 2));
        List<DocumentLine> lines =
        [
            Line("الرسوم الدراسية", "Tuition", "محمد عبدالله القحطاني", 6800, 0, "VAT_EDU_CITIZEN", 0),
            Line("الكتب", "Books", "محمد عبدالله القحطاني", 1100, 0, "VAT_STANDARD", 15),
            Line("الرسوم الدراسية", "Tuition", "سارة عبدالله القحطاني", 6000, 600, "VAT_EDU_CITIZEN", 0),
            Line("الرسوم الدراسية", "Tuition", "ريم عبدالله القحطاني", 4800, 720, "VAT_EDU_CITIZEN", 0),
        ];
        var seller = new Sis.Contracts.SellerDetails("شركة مدارس النموذج الأهلية (ذ.م.م)", "399999999900003", "1010010000", "طريق الملك فهد", "1234", "العليا", "الرياض", "12211");
        var qr = Convert.ToBase64String(new byte[380]);
        var invoice = new DocumentModel(DocumentModel.Invoice, "FEE-2026-000318", new DateTimeOffset(2026, 9, 1, 3, 0, 0, TimeSpan.Zero), new DateOnly(2026, 9, 15), "SAR", seller,
            new("عبدالله محمد القحطاني", "Abdullah Al-Qahtani"), lines, qr);
        var credit = invoice with { Kind = DocumentModel.CreditNote, Number = "CN-2026-000004", DueOn = null, CorrectedNumber = "FEE-2026-000318", Reason = "خصم مُنح بعد الإصدار: قرار التفوق رقم 14", Lines = [lines[0] with { Amount = 340 }] };

        var output = Path.Combine(EInvoiceTests.RepoRoot(), "artifacts", "einvoice", "pdf");
        Directory.CreateDirectory(output);
        File.WriteAllBytes(Path.Combine(output, "invoice.pdf"), document.Render(invoice));
        File.WriteAllBytes(Path.Combine(output, "invoice.png"), document.RenderImage(invoice));
        File.WriteAllBytes(Path.Combine(output, "credit-note.png"), document.RenderImage(credit));

        Assert.Equal(1, Pages(document.Render(invoice)));
        Assert.Equal(1, Pages(document.Render(invoice with { Lines = [.. Enumerable.Repeat(lines[0], 9)] })));
        Assert.Equal(2, Pages(document.Render(invoice with { Lines = [.. Enumerable.Repeat(lines[0], 14)] })));
        Assert.Equal(3, Pages(document.Render(invoice with { Lines = [.. Enumerable.Repeat(lines[0], 40)] })));

        static int Pages(byte[] pdf) => System.Text.RegularExpressions.Regex.Count(Encoding.Latin1.GetString(pdf), @"/Type\s*/Page\b");
    }
}
