using System.Net;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;
using EduErp.Core.Notifications;
using EduErp.Platform;
using EduErp.Platform.Moyasar;
using EduErp.Sis.EInvoice;
using EduErp.Sis.Fees.Collection;
using EduErp.Sis.Fees.Collection.Gateway;
using RabbitMQ.Client;

namespace EduErp.Api.Tests;

/// <summary>
/// الشريحة 1ب، المرحلة 5: رقم سداد يُدفع في البنك ويُسجَّل، والاسترداد بطرقه الثلاث لا يزيد ولا يتكرر، وتصحيح مستند رفضته
/// الهيئة مع حفظ أثره، والمطابقة مع كشف البوابة في الاتجاهين، والتنبيه عند رفع الرسوم أثناء العام.
/// </summary>
public sealed class FeeCompletionTests(ApiHost host) : FeeTestBase(host)
{
    /// <summary>القسط الأول لطالب الخامس: 4,800 وكتب 575 بضريبتها.</summary>
    private const decimal FirstBill = 5375;

    private sealed record Family(Guid Guardian, string Phone, Guid Student, Guid Invoice, string Token);

    /// <summary>أسرة صدر قسطها الأول، ومدرسة اتصل حسابها عند البوابة.</summary>
    private async Task<(Setup School, Family Family, string Key)> OpenAsync(bool sadad = true, string? id = null)
    {
        var s = await SetupAsync(change: x => x["options"]!["auto_issue"] = false); // اختبار الإصدار الآلي بوقت مُزاح يمر على كل المدارس
        var phone = Flows.UniquePhone();
        var student = await StudentAsync(s, "سارة", "G5", Father(phone), id);
        await IssueAsync(s, First);
        var guardian = (await Host.SisDb.QueryAsync($"SELECT guardian_profile_id FROM student.guardian_link WHERE student_id = '{student}'", r => r.GetGuid(0))).Single();
        var key = $"sk_test_{Guid.NewGuid():N}";
        await Flows.ReadAsync(await Flows.PutAsync(Api.Sis, "/fees/gateway", new { secret_key = key }, s.Admin), HttpStatusCode.OK);
        if (sadad)
        {
            await Flows.ReadAsync(await Flows.PutAsync(Api.Sis, "/fees/gateway/sadad", new { enabled = true }, s.Admin), HttpStatusCode.OK);
        }

        await Service<MessageJob>().SendWaitingAsync(DateTimeOffset.UtcNow, s.School.TenantId, CancellationToken.None);
        var invoice = (await OnlyInvoiceAsync(s)).GetProperty("id").GetGuid();
        return (s, new Family(guardian, phone, student, invoice, await TokenAsync(invoice)), key);
    }

    private async Task<string> TokenAsync(Guid invoice) => (await Host.SisDb.QueryAsync($"SELECT token FROM fees.invoice_link WHERE invoice_id = '{invoice}'", r => r.GetString(0))).Single();

    private Task<JsonElement> AccountAsync(Setup s, Guid guardian) => GetAsync($"/fees/accounts/{guardian}", s.Admin);

    private Task<ReconciliationRun> ReconcileAsync(Setup s) => Service<Reconciliation>().RunAsync(new TenantId(s.School.TenantId), "manual", DateTimeOffset.UtcNow.AddSeconds(1), CancellationToken.None);

    private async Task CleanAsync(Setup s)
    {
        var run = await ReconcileAsync(s);
        Assert.True(run.DifferenceCount == 0, string.Join("\n", run.Differences));
    }

    private async Task<HttpResponseMessage> FormAsync(string path, params KeyValuePair<string, string>[] fields)
    {
        using var client = Host.Sis.CreateClient(new() { AllowAutoRedirect = false });
        using var form = new FormUrlEncodedContent(fields);
        return await client.PostAsync(new Uri(path, UriKind.Relative), form);
    }

    /// <summary>ولي الأمر يدفع رقم سداد من بنكه.</summary>
    private async Task BankAsync(string number) => Assert.Equal(HttpStatusCode.Redirect, (await FormAsync($"{TestGateway.Path}/bank", new KeyValuePair<string, string>("number", number))).StatusCode);

    private async Task PayCardAsync(string token)
    {
        var url = (await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/pay/{token}/checkout", new { }), HttpStatusCode.OK)).GetProperty("url").GetString()!;
        await FormAsync(new Uri(url).AbsolutePath, new("method", "mada"), new("outcome", "paid"));
        await Flows.PostAsync(Api.Sis, $"/pay/{token}/refresh", new { });
    }

    private async Task<string> SadadAsync(string token)
    {
        var bill = await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/pay/{token}/sadad", new { }), HttpStatusCode.OK);
        return bill.GetProperty("number").GetString()!;
    }

    /// <summary>إشعار دائن بمبلغ من الدراسية المدفوعة، فيصير رصيدًا.</summary>
    private async Task<Guid> CreditTuitionAsync(Setup s, Guid invoice, decimal amount)
    {
        var line = (await GetAsync($"/fees/invoices/{invoice}", s.Admin)).GetProperty("lines").EnumerateArray().First(l => Num(l, "tax_rate") == 0).GetProperty("id").GetGuid();
        return (await Flows.ReadAsync(await CreditAsync(s, invoice, new[] { new { invoice_line_id = line, amount } }), HttpStatusCode.Created)).GetProperty("id").GetGuid();
    }

    private Task<HttpResponseMessage> RefundAsync(Session user, Guid payment, decimal amount, string way, Guid? request = null) =>
        Flows.PostAsync(Api.Sis, $"/fees/payments/{payment}/refunds", new { request_id = request ?? Guid.NewGuid(), amount, way, reason = "رصيد زائد", reference = way == "bank_transfer" ? "TR-77" : null }, user);

    private async Task<Guid> PaymentAsync(Setup s) => (await Host.SisDb.QueryAsync($"SELECT id FROM fees.payment WHERE tenant_id = '{s.School.TenantId}' ORDER BY receipt_number DESC LIMIT 1", r => r.GetGuid(0))).Single();

    // ------------------------------------------------------------- سداد

    [Fact]
    public async Task A_SADAD_number_is_paid_at_the_bank_and_recorded_once_like_any_payment()
    {
        var (s, family, key) = await OpenAsync(sadad: false);
        Assert.Equal("sadad_not_enabled", await RefusedAsync(await Flows.PostAsync(Api.Sis, $"/pay/{family.Token}/sadad", new { })));
        await RegistrationTests.EventuallyAsync(() => GetAsync("/fees/gateway", s.Admin), g => g.GetProperty("notified").GetBoolean()); // ميسر أكدت عنواننا
        await Flows.ReadAsync(await Flows.PutAsync(Api.Sis, "/fees/gateway/sadad", new { enabled = true }, s.Admin), HttpStatusCode.OK);

        var page = await Flows.ReadAsync(await Flows.GetAsync(Api.Sis, $"/pay/{family.Token}"), HttpStatusCode.OK);
        Assert.True(page.GetProperty("can_pay_sadad").GetBoolean());
        var bills = await Task.WhenAll(Enumerable.Range(0, 3).Select(async _ => await (await Flows.PostAsync(Api.Sis, $"/pay/{family.Token}/sadad", new { })).Content.ReadAsStringAsync()));
        var number = await SadadAsync(family.Token);
        Assert.All(bills.Where(b => b.Contains("\"number\"", StringComparison.Ordinal)), b => Assert.Contains(number, b, StringComparison.Ordinal)); // رقم واحد لمن ضغط مرات
        Assert.Equal(1, await Host.SisDb.ScalarAsync($"SELECT count(*) FROM fees.checkout WHERE invoice_id = '{family.Invoice}' AND kind = 'sadad'"));

        var (_, _, guardian) = await Api.GuardianAsync(s.School, family.Phone);
        var mine = await GetAsync($"/my/invoices/{family.Invoice}", guardian);
        Assert.Equal((number, FirstBill), (mine.GetProperty("sadad").GetProperty("number").GetString(), Num(mine.GetProperty("sadad"), "amount")));
        Assert.Equal(number, (await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/fees/invoices/{family.Invoice}/sadad", new { }, s.Admin), HttpStatusCode.OK)).GetProperty("number").GetString());

        await BankAsync(number);
        var account = await AccountAsync(s, family.Guardian);
        Assert.Equal(0, Num(account, "outstanding"));
        var hook = (await Host.SisDb.QueryAsync($"SELECT hook_id FROM fees.gateway_account WHERE tenant_id = '{s.School.TenantId}'", r => r.GetGuid(0))).Single();
        var reference = (await Host.SisDb.QueryAsync($"SELECT gateway_ref FROM fees.payment WHERE tenant_id = '{s.School.TenantId}'", r => r.GetString(0))).Single();
        await Task.WhenAll(Enumerable.Range(0, 4).Select(_ => Flows.PostAsync(Api.Sis, $"/pay/gateway/{hook}", new { type = "payment_paid", data = new { id = reference } })));
        Assert.Equal(1, await Host.SisDb.ScalarAsync($"SELECT count(*) FROM fees.payment WHERE tenant_id = '{s.School.TenantId}' AND method = 'sadad'"));

        // عنوان لا نعرفه، وإشعار لا يُفهم، وإشعار كاذب بدفعة لم تقع
        Assert.Equal(HttpStatusCode.NotFound, (await Flows.PostAsync(Api.Sis, $"/pay/gateway/{Guid.NewGuid()}", new { type = "payment_paid" })).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await Flows.PostAsync(Api.Sis, $"/pay/gateway/{hook}", new { type = new { }, data = "x" })).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await Flows.PostAsync(Api.Sis, $"/pay/gateway/{hook}", new { type = "payment_paid", data = new { id = Guid.NewGuid() } })).StatusCode);
        Assert.Equal("invoice_settled", await RefusedAsync(await Flows.PostAsync(Api.Sis, $"/pay/{family.Token}/sadad", new { })));

        // سداد لا يُرد إلى البطاقة: تحويل
        await CreditTuitionAsync(s, family.Invoice, 500);
        Assert.Equal("refund_way_not_possible", await RefusedAsync(await RefundAsync(s.Admin, await PaymentAsync(s), 500, "gateway")));
        await Flows.ReadAsync(await RefundAsync(s.Admin, await PaymentAsync(s), 500, "bank_transfer"), HttpStatusCode.Created);
        Assert.NotEmpty(key);
        await CleanAsync(s);
    }

    [Fact]
    public async Task An_expired_number_gets_another_and_a_lost_notification_is_found_by_asking()
    {
        var (s, family, _) = await OpenAsync();
        var gateway = Service<TestGateway>();
        var first = await SadadAsync(family.Token);
        gateway.ExpireSadad(first);
        await Service<Checkouts>().CheckWaitingAsync(DateTimeOffset.UtcNow.AddHours(13), CancellationToken.None);
        var second = await SadadAsync(family.Token);
        Assert.NotEqual(first, second);

        // دُفع جزء في الخزينة: للباقي رقم بمبلغه
        var cashier = await CashierAsync(s);
        await PayCashAsync(cashier, family.Guardian, 1375);
        var third = await SadadAsync(family.Token);
        Assert.NotEqual(second, third);

        // دفع ولي الأمر الرقم القديم بمبلغه، وضاع الإشعار: كله يُسجَّل، وما زاد رصيد
        gateway.PaySilently(second);
        Assert.Equal(FirstBill - 1375, Num(await AccountAsync(s, family.Guardian), "outstanding"));
        Assert.True(await Service<Checkouts>().CheckWaitingAsync(DateTimeOffset.UtcNow.AddHours(13), CancellationToken.None) >= 1);
        var account = await AccountAsync(s, family.Guardian);
        Assert.Equal((0m, 1375m), (Num(account, "outstanding"), Num(account, "credit")));
        await CleanAsync(s);
    }

    private async Task<Session> CashierAsync(Setup s, decimal opening = 500, string role = "cashier")
    {
        var cashier = await Api.StaffAsync(s.Admin, role);
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, "/fees/till", new { opening_float = opening }, cashier), HttpStatusCode.Created);
        return cashier;
    }

    private async Task PayCashAsync(Session cashier, Guid guardian, decimal amount) =>
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, "/fees/payments", new { request_id = Guid.NewGuid(), guardian_id = guardian, amount, method = "cash" }, cashier), HttpStatusCode.Created);

    // ------------------------------------------------------------- الاسترداد

    [Fact]
    public async Task A_card_refund_is_never_more_than_the_credit_and_never_sent_twice_when_the_answer_is_lost()
    {
        var (s, family, _) = await OpenAsync();
        var gateway = Service<TestGateway>();
        await using var connection = await new ConnectionFactory { Uri = new Uri(Host.BrokerUri) }.CreateConnectionAsync();
        await using var channel = await connection.CreateChannelAsync();
        var queue = (await channel.QueueDeclareAsync()).QueueName;
        await channel.QueueBindAsync(queue, "sis.events", Contract.Messages["FeePaymentRefunded"].Address);

        await PayCardAsync(family.Token);
        var payment = await PaymentAsync(s);
        Assert.Equal("exceeds_credit", await RefusedAsync(await RefundAsync(s.Admin, payment, 1, "gateway"))); // ثمن فاتورة: لا رصيد قبل إشعارها الدائن
        await CreditTuitionAsync(s, family.Invoice, 1000);
        var refundable = await GetAsync($"/fees/accounts/{family.Guardian}/refundable", s.Admin);
        Assert.Equal(["gateway", "bank_transfer"], refundable.GetProperty("payments")[0].GetProperty("ways").EnumerateArray().Select(w => w.GetString()));

        // رُد المال وانقطع الجواب: معلّق، والمبلغ محجوز، وإعادة الطلب تعيد السند نفسه
        gateway.FailNextRefund("lost");
        var request = Guid.NewGuid();
        var refund = await Flows.ReadAsync(await RefundAsync(s.Admin, payment, 600, "gateway", request), HttpStatusCode.Created);
        Assert.Equal(("RF-2026-000001", "pending"), (refund.GetProperty("number").GetString(), refund.GetProperty("status").GetString()));
        Assert.Equal(400, Num(await AccountAsync(s, family.Guardian), "credit"));
        Assert.Equal(refund.GetProperty("id").GetGuid(), (await Flows.ReadAsync(await RefundAsync(s.Admin, payment, 600, "gateway", request), HttpStatusCode.Created)).GetProperty("id").GetGuid());
        Assert.Equal("request_reused", await RefusedAsync(await RefundAsync(s.Admin, payment, 100, "gateway", request)));
        Assert.Equal(HttpStatusCode.NotFound, (await Flows.GetAsync(Api.Sis, $"/fees/refunds/{refund.GetProperty("id").GetGuid()}/pdf", s.Admin)).StatusCode); // لا سند لما لم يخرج ماله
        await CleanAsync(s); // المعلّق ليس فرقًا
        var refunds = Service<Refunds>();
        await Task.WhenAll(Enumerable.Range(0, 4).Select(_ => refunds.SettleWaitingAsync(DateTimeOffset.UtcNow.AddMinutes(6), s.School.TenantId, CancellationToken.None)));
        var list = await GetAsync($"/fees/refunds?guardian_id={family.Guardian}", s.Admin);
        Assert.Equal(("succeeded", 600m), (list.GetProperty("items")[0].GetProperty("status").GetString(), Num(list, "total_amount")));
        Assert.Equal(1, await Host.SisDb.ScalarAsync($"SELECT sends FROM fees.refund WHERE tenant_id = '{s.School.TenantId}'"));

        // البوابة ترد من الدفعة مرة، وما بقي بتحويل
        Assert.Equal("refunded_to_card_before", await RefusedAsync(await RefundAsync(s.Admin, payment, 400, "gateway")));
        var both = await Task.WhenAll(RefundAsync(s.Admin, payment, 400, "bank_transfer"), RefundAsync(s.Admin, payment, 400, "bank_transfer"));
        Assert.Equal([HttpStatusCode.Created, HttpStatusCode.Conflict], both.Select(r => r.StatusCode).Order());
        Assert.Equal(0, Num(await AccountAsync(s, family.Guardian), "credit"));

        // الرسالة برقم السند ومبلغه، والحدث كعقده
        await Service<MessageJob>().SendWaitingAsync(DateTimeOffset.UtcNow, s.School.TenantId, CancellationToken.None);
        var sms = NotificationsModule.LastMessageTo(Host.Core.Services, family.Phone)!;
        Assert.Equal(("fees.refund", "RF-2026-000002"), (sms.Template, sms.Parameters["number"]));
        await EventAsync(channel, queue, s, "FeePaymentRefunded");
        var pdf = await (await Flows.GetAsync(Api.Sis, $"/fees/refunds/{refund.GetProperty("id").GetGuid()}/pdf", s.Admin)).Content.ReadAsByteArrayAsync();
        Assert.Equal("%PDF", Encoding.ASCII.GetString(pdf, 0, 4));

        var (_, _, guardian) = await Api.GuardianAsync(s.School, family.Phone);
        Assert.Equal(2, (await GetAsync("/my/payments", guardian)).GetProperty("items")[0].GetProperty("refunds").GetArrayLength());
        await CleanAsync(s);
    }

    private static async Task EventAsync(IChannel channel, string queue, Setup s, string type)
    {
        var deadline = DateTime.UtcNow.AddSeconds(20);
        while (DateTime.UtcNow < deadline)
        {
            if (await channel.BasicGetAsync(queue, autoAck: true) is not { } delivery)
            {
                await Task.Delay(100);
                continue;
            }

            var json = JsonNode.Parse(Encoding.UTF8.GetString(delivery.Body.Span))!;
            if ((string?)json["tenant_id"] == s.School.TenantId.ToString())
            {
                Assert.True(Contract.Messages[type].Validate(json, out var errors), $"{errors}\n{json.ToJsonString()}");
                return;
            }
        }

        Assert.Fail($"{type} was not published.");
    }

    [Fact]
    public async Task A_refund_the_gateway_refuses_or_never_makes_becomes_credit_again()
    {
        var (s, family, _) = await OpenAsync();
        var gateway = Service<TestGateway>();
        await PayCardAsync(family.Token);
        await CreditTuitionAsync(s, family.Invoice, 1000);
        var payment = await PaymentAsync(s);

        gateway.FailNextRefund("refused");
        var refused = await Flows.ReadAsync(await RefundAsync(s.Admin, payment, 1000, "gateway"), HttpStatusCode.Created);
        Assert.Equal(("failed", 1000m), (refused.GetProperty("status").GetString(), Num(await AccountAsync(s, family.Guardian), "credit")));

        // لم تفعل شيئًا مرتين: يُطلب مرتين لا أكثر، ثم يعود رصيدًا
        gateway.FailNextRefund("down");
        gateway.FailNextRefund("down");
        var stuck = await Flows.ReadAsync(await RefundAsync(s.Admin, payment, 1000, "gateway"), HttpStatusCode.Created);
        Assert.Equal(("pending", 0m), (stuck.GetProperty("status").GetString(), Num(await AccountAsync(s, family.Guardian), "credit")));
        var refunds = Service<Refunds>();
        Assert.Equal(0, await refunds.SettleWaitingAsync(DateTimeOffset.UtcNow.AddMinutes(6), s.School.TenantId, CancellationToken.None));
        Assert.Equal(1, await refunds.SettleWaitingAsync(DateTimeOffset.UtcNow.AddMinutes(12), s.School.TenantId, CancellationToken.None));
        Assert.Equal(1000, Num(await AccountAsync(s, family.Guardian), "credit"));
        Assert.Equal(["failed", "failed"], (await GetAsync("/fees/refunds", s.Admin)).GetProperty("items").EnumerateArray().Select(r => r.GetProperty("status").GetString()));
        var statement = await GetAsync($"/reports/statement/{family.Guardian}", s.Admin);
        Assert.DoesNotContain(statement.GetProperty("entries").EnumerateArray(), l => l.GetProperty("kind").GetString() == "refund"); // ما لم يخرج لا يظهر

        var done = await Flows.ReadAsync(await RefundAsync(s.Admin, payment, 1000, "gateway"), HttpStatusCode.Created);
        Assert.Equal(("RF-2026-000003", "succeeded"), (done.GetProperty("number").GetString(), done.GetProperty("status").GetString()));
        await CleanAsync(s);
    }

    [Fact]
    public async Task Cash_is_refunded_from_an_open_till_that_holds_it_and_the_till_closes_on_it()
    {
        var (s, family, _) = await OpenAsync();
        var cashier = await CashierAsync(s);
        await PayCashAsync(cashier, family.Guardian, FirstBill + 800);
        var payment = await PaymentAsync(s);
        Assert.Equal(HttpStatusCode.Forbidden, (await RefundAsync(cashier, payment, 800, "cash")).StatusCode); // المحصّل وحده لا يرد
        Assert.Equal("till_not_open", await RefusedAsync(await RefundAsync(s.Admin, payment, 800, "cash")));
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, "/fees/till", new { opening_float = 500 }, s.Admin), HttpStatusCode.Created);
        Assert.Equal("till_short", await RefusedAsync(await RefundAsync(s.Admin, payment, 800, "cash")));
        Assert.Equal("refund_way_not_possible", await RefusedAsync(await RefundAsync(s.Admin, payment, 800, "gateway")));

        var both = await Task.WhenAll(RefundAsync(s.Admin, payment, 450, "cash"), RefundAsync(s.Admin, payment, 450, "cash"));
        Assert.Equal([HttpStatusCode.Created, HttpStatusCode.Conflict], both.Select(r => r.StatusCode).Order());
        var till = await GetAsync("/fees/till", s.Admin);
        Assert.Equal((50m, 450m), (Num(till.GetProperty("open"), "expected_cash"), Num(till.GetProperty("open"), "refunded_cash")));
        var report = await GetAsync("/reports/cash", s.Admin);
        Assert.Equal((FirstBill + 800, 450m), (Num(report, "total"), Num(report, "refunded")));
        await CleanAsync(s);
    }

    // ------------------------------------------------------------- مستند رفضته الهيئة

    [Fact]
    public async Task A_rejected_invoice_is_corrected_from_the_student_file_and_sent_as_a_new_document()
    {
        const string Placeholder = "1000000008"; // هوية وهمية ترفضها الهيئة التجريبية
        var (s, family, _) = await OpenAsync(id: Placeholder);
        await Service<UploadQueue>().RunOnceAsync(CancellationToken.None);
        var invoice = await GetAsync($"/fees/invoices/{family.Invoice}", s.Admin);
        Assert.Equal("rejected", invoice.GetProperty("reporting").GetProperty("status").GetString());
        var note = await CreditTuitionAsync(s, family.Invoice, 100);
        await Service<UploadQueue>().RunOnceAsync(CancellationToken.None);

        var rejection = await GetAsync($"/fees/documents/{family.Invoice}/rejection", s.Admin);
        Assert.Contains(Placeholder, rejection.GetProperty("errors")[0].GetString(), StringComparison.Ordinal);
        Assert.DoesNotContain(rejection.GetProperty("fields").EnumerateArray(), f => f.GetProperty("changed").GetBoolean());

        var id = RegistrationTests.ValidId();
        var student = await GetAsync($"/students/{family.Student}", s.Admin);
        await Flows.ReadAsync(await Flows.PutAsync(Api.Sis, $"/students/{family.Student}", new
        {
            version = student.GetProperty("version").GetInt32(),
            legal_name = new { ar = "سارة محمد", en = "Sarah" },
            birth_date = "2014-03-14",
            gender = "female",
            nationality = "SA",
            id_type = "national_id",
            id_number = id,
        }, s.Admin), HttpStatusCode.OK);
        rejection = await GetAsync($"/fees/documents/{family.Invoice}/rejection", s.Admin);
        var changed = rejection.GetProperty("fields").EnumerateArray().Where(f => f.GetProperty("changed").GetBoolean()).ToDictionary(f => f.GetProperty("field").GetString()!, f => (f.GetProperty("sent").GetString(), f.GetProperty("now").GetString()));
        Assert.Equal((Placeholder, id), changed["citizen_id"]);
        Assert.Equal(("سارة", "سارة محمد"), changed["student_name"]);

        // ضغطتان معًا: إرسال واحد
        var cashier = await Api.StaffAsync(s.Admin, "cashier");
        Assert.Equal(HttpStatusCode.Forbidden, (await Flows.PostAsync(Api.Sis, $"/fees/documents/{family.Invoice}/resubmit", new { }, cashier)).StatusCode);
        var both = await Task.WhenAll(Enumerable.Range(0, 2).Select(_ => Flows.PostAsync(Api.Sis, $"/fees/documents/{family.Invoice}/resubmit", new { }, s.Admin)));
        Assert.Equal([HttpStatusCode.OK, HttpStatusCode.Conflict], both.Select(r => r.StatusCode).Order());
        await Service<UploadQueue>().RunOnceAsync(CancellationToken.None);

        var after = await GetAsync($"/fees/invoices/{family.Invoice}", s.Admin);
        Assert.Equal(("reported", 3L), (after.GetProperty("reporting").GetProperty("status").GetString(), after.GetProperty("reporting").GetProperty("counter").GetInt64()));
        Assert.Equal((invoice.GetProperty("number").GetString(), FirstBill, "سارة محمد"),
            (after.GetProperty("number").GetString(), Num(after, "total"), after.GetProperty("students")[0].GetProperty("name").GetProperty("ar").GetString()));

        // الإشعار الدائن مستند مستقل: لا يزال مرفوضًا ببياناته القديمة حتى يُصحح هو أيضًا
        rejection = await GetAsync($"/fees/documents/{note}/rejection", s.Admin);
        Assert.Equal(("credit_note", Placeholder), (rejection.GetProperty("kind").GetString(), rejection.GetProperty("fields").EnumerateArray().First(f => f.GetProperty("field").GetString() == "citizen_id").GetProperty("sent").GetString()));
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/fees/documents/{note}/resubmit", new { }, s.Admin), HttpStatusCode.OK);
        await Service<UploadQueue>().RunOnceAsync(CancellationToken.None);

        // السلسلة متصلة: المرفوضان في مكانهما بسببهما، والمصححان بعدهما
        var chain = await Host.SisDb.QueryAsync($"SELECT icv, status, superseded_at IS NOT NULL, invoice_hash, previous_hash FROM einvoice.zatca_document WHERE tenant_id = '{s.School.TenantId}' ORDER BY icv",
            r => (Icv: r.GetInt64(0), Status: r.GetString(1), Old: r.GetBoolean(2), Hash: r.GetString(3), Previous: r.GetString(4)));
        Assert.Equal([("rejected", true), ("rejected", true), ("reported", false), ("reported", false)], chain.Select(c => (c.Status, c.Old)));
        Assert.Equal(chain.SkipLast(1).Select(c => c.Hash), chain.Skip(1).Select(c => c.Previous));
        Assert.Equal(2, await Host.SisDb.ScalarAsync($"SELECT count(*) FROM fees.document_correction WHERE tenant_id = '{s.School.TenantId}' AND previous_snapshot::text LIKE '%{Placeholder}%' AND snapshot::text LIKE '%{id}%'"));
        Assert.Equal(0, (await GetAsync("/fees/invoices?filter=rejected", s.Admin)).GetProperty("total").GetInt32());
        Assert.Equal(0, (await GetAsync("/einvoice/status", s.Admin)).GetProperty("rejected_count").GetInt32());
        Assert.Equal(HttpStatusCode.NotFound, (await Flows.GetAsync(Api.Sis, $"/fees/documents/{family.Invoice}/rejection", s.Admin)).StatusCode);

        // وما عدا هذا التصحيح: الفاتورة الصادرة لا تتغير
        await Assert.ThrowsAnyAsync<Npgsql.PostgresException>(() => Host.SisDb.ExecuteAsync($"UPDATE fees.invoice SET snapshot = snapshot || '{{\"x\": 1}}' WHERE id = '{family.Invoice}'"));
        await CleanAsync(s);
    }

    // ------------------------------------------------------------- المطابقة مع كشف البوابة

    [Fact]
    public async Task What_the_gateway_has_and_we_do_not_shows_the_next_day_and_is_recorded_from_the_screen()
    {
        var (s, family, key) = await OpenAsync();
        var gateway = Service<TestGateway>();
        await PayCardAsync(family.Token);
        var payment = await PaymentAsync(s);
        var reference = (await Host.SisDb.QueryAsync($"SELECT gateway_ref FROM fees.payment WHERE id = '{payment}'", r => r.GetString(0))).Single();
        await CleanAsync(s);
        var day = (await GetAsync("/fees/reconciliation", s.Admin)).GetProperty("days")[0];
        Assert.Equal((1, FirstBill, 1, FirstBill, true), (day.GetProperty("their_payments").GetInt32(), Num(day, "their_amount"), day.GetProperty("our_payments").GetInt32(), Num(day, "our_amount"), day.GetProperty("matches").GetBoolean()));

        // رد من لوحة البوابة، ودفعة لا نعرفها
        gateway.RefundElsewhere(reference, 30000);
        var planted = gateway.PlantPayment(key, 12345);
        var run = await ReconcileAsync(s);
        Assert.Equal([("gateway_payment_unrecorded", planted), ("gateway_refund_unrecorded", "RC-2026-000001")], run.Differences.Select(d => (d.Kind, d.Subject)).Order());
        var status = await GetAsync("/fees/reconciliation", s.Admin);
        Assert.False(status.GetProperty("days")[0].GetProperty("matches").GetBoolean());
        Assert.Equal("عبدالله القحطاني", status.GetProperty("last").GetProperty("differences").EnumerateArray().First(d => d.GetProperty("kind").GetString() == "gateway_refund_unrecorded").GetProperty("guardian").GetProperty("ar").GetString());

        Task<HttpResponseMessage> Record(string found, Guid? guardian) => Flows.PostAsync(Api.Sis, $"/fees/reconciliation/gateway-payments/{found}/record", new { guardian_id = guardian }, s.Admin);
        Assert.Equal(HttpStatusCode.NotFound, (await Record(planted, null)).StatusCode);
        await Flows.ReadAsync(await Record(planted, family.Guardian), HttpStatusCode.OK);
        Assert.Equal(123.45m, Num(await AccountAsync(s, family.Guardian), "credit"));

        // رُد ثمن فاتورة لم يصدر إشعارها: الإشعار أولًا، ثم يُسجل السند
        Assert.Equal("exceeds_credit", await RefusedAsync(await Record(reference, null)));
        await CreditTuitionAsync(s, family.Invoice, 300);
        status = await Flows.ReadAsync(await Record(reference, null), HttpStatusCode.OK);
        Assert.Equal((0, true), (status.GetProperty("last").GetProperty("difference_count").GetInt32(), status.GetProperty("days")[0].GetProperty("matches").GetBoolean()));
        Assert.Equal(123.45m, Num(await AccountAsync(s, family.Guardian), "credit"));
        Assert.NotEqual(HttpStatusCode.OK, (await Record(reference, null)).StatusCode);
        Assert.NotEqual(HttpStatusCode.OK, (await Record(planted, family.Guardian)).StatusCode);

        await CleanAsync(s);
    }

    // ------------------------------------------------------------- رفع الرسوم أثناء العام

    [Fact]
    public async Task Raising_approved_fees_during_the_year_is_confirmed_first()
    {
        var s = await SetupAsync();
        static void Tuition(JsonObject setup, decimal amount) =>
            setup["grades"]!.AsArray().SelectMany(g => g!["amounts"]!.AsArray()).First(a => (string)a!["item_code"]! == "tuition")!["amount"] = amount;
        await Flows.ReadAsync(await SaveSetupAsync(s, approve: false, x => Tuition(x, 11000)), HttpStatusCode.OK); // الخفض لا يُسأل عنه
        Assert.Equal("fees_raised_midyear", await RefusedAsync(await SaveSetupAsync(s, approve: false, x => Tuition(x, 11001))));
        await Flows.ReadAsync(await SaveSetupAsync(s, approve: false, x =>
        {
            Tuition(x, 11001);
            x["confirm_raise"] = true;
        }), HttpStatusCode.OK);
    }
}
