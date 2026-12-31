using System.Collections.Concurrent;
using System.Diagnostics;
using System.Globalization;
using System.Net;
using System.Net.Http.Headers;
using System.Text;
using System.Text.Json;
using System.Text.Json.Nodes;
using EduErp.Core.Notifications;
using EduErp.Platform;
using EduErp.Platform.Moyasar;
using EduErp.Sis.Fees.Collection;
using EduErp.Sis.Fees.Collection.Gateway;
using RabbitMQ.Client;

namespace EduErp.Api.Tests;

/// <summary>
/// الشريحة 1أ، المرحلة 4: الخزينة والإيصال والتوزيع والتوازي، والدفع الإلكتروني من الطرف إلى الطرف، والتذكير بوقت مُزاح،
/// والانسحاب بأرقام القواعد، والمطابقة التي تكشف فرقًا مزروعًا.
/// </summary>
public sealed class CollectionTests(ApiHost host) : FeeTestBase(host)
{
    /// <summary>أسرة بطالب في الخامس: القسط الأول 4,800 وكتب 575 بضريبتها.</summary>
    private const decimal FirstBill = 5375;

    private sealed record Family(Guid Guardian, string Phone, Guid Student);

    private async Task<Family> FamilyAsync(Setup s, string name = "سارة", string? enrolledOn = null)
    {
        var phone = Flows.UniquePhone();
        var student = await StudentAsync(s, name, "G5", Father(phone), enrolledOn: enrolledOn);
        var guardian = await Host.SisDb.QueryAsync($"SELECT guardian_profile_id FROM student.guardian_link WHERE student_id = '{student}'", r => r.GetGuid(0));
        return new Family(guardian[0], phone, student);
    }

    private async Task<Session> CashierAsync(Setup s, decimal opening = 500)
    {
        var cashier = await Api.StaffAsync(s.Admin, "cashier");
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, "/fees/till", new { opening_float = opening }, cashier), HttpStatusCode.Created);
        return cashier;
    }

    private Task<HttpResponseMessage> PayAsync(Session cashier, Guid guardian, decimal amount, string method = "cash", Guid? invoice = null, Guid? request = null, string? reference = null) =>
        Flows.PostAsync(Api.Sis, "/fees/payments", new { request_id = request ?? Guid.NewGuid(), guardian_id = guardian, amount, method, invoice_id = invoice, reference }, cashier);

    private Task<JsonElement> AccountAsync(Setup s, Guid guardian) => GetAsync($"/fees/accounts/{guardian}", s.Admin);

    private Task<ReconciliationRun> ReconcileAsync(Setup s, DateTimeOffset? now = null) =>
        Service<Reconciliation>().RunAsync(new TenantId(s.School.TenantId), "manual", now ?? DateTimeOffset.UtcNow, CancellationToken.None);

    private async Task CleanAsync(Setup s)
    {
        var run = await ReconcileAsync(s);
        Assert.True(run.DifferenceCount == 0, string.Join("\n", run.Differences));
    }

    // ------------------------------------------------------------- الخزينة والإيصال والتوزيع

    [Fact]
    public async Task A_till_collects_oldest_first_keeps_the_rest_as_credit_and_closes_against_its_receipts()
    {
        var s = await SetupAsync();
        var family = await FamilyAsync(s);
        await IssueAsync(s, First);
        await IssueAsync(s, Second);
        var cashier = await Api.StaffAsync(s.Admin, "cashier");
        Assert.Equal("till_not_open", await RefusedAsync(await PayAsync(cashier, family.Guardian, 100)));
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, "/fees/till", new { opening_float = 500 }, cashier), HttpStatusCode.Created);
        Assert.Equal("till_already_open", await RefusedAsync(await Flows.PostAsync(Api.Sis, "/fees/till", new { opening_float = 500 }, cashier)));

        var found = await GetAsync("/fees/accounts?q=" + Uri.EscapeDataString("سارة"), cashier);
        Assert.Equal(family.Guardian, Assert.Single(found.EnumerateArray()).GetProperty("guardian_id").GetGuid());
        // قسط صدر بعد موعده يستحق يوم صدوره، فنقدّم موعد الأول في القاعدة ليصير متأخرًا
        await Host.SisDb.ExecuteAsync($"SET session_replication_role = replica; UPDATE fees.invoice SET due_on = '{First}' WHERE tenant_id = '{s.School.TenantId}' AND installment_seq = 1");
        var account = await AccountAsync(s, family.Guardian);
        Assert.Equal((FirstBill + 3600, FirstBill), (Num(account, "outstanding"), Num(account, "overdue"))); // الثاني لم يستحق بعد
        var invoices = account.GetProperty("invoices").EnumerateArray().Select(i => i.GetProperty("id").GetGuid()).ToList();

        // الأقدم أولًا، وطلب مكرر يعيد الإيصال نفسه
        var request = Guid.NewGuid();
        var paid = await Flows.ReadAsync(await PayAsync(cashier, family.Guardian, 6000, request: request), HttpStatusCode.Created);
        Assert.Equal("RC-2026-000001", paid.GetProperty("receipt_number").GetString());
        Assert.Equal([(invoices[0], FirstBill), (invoices[1], 625)], paid.GetProperty("allocations").EnumerateArray().Select(a => (a.GetProperty("invoice_id").GetGuid(), Num(a, "amount"))));
        var again = await PayAsync(cashier, family.Guardian, 6000, request: request);
        Assert.Equal("RC-2026-000001", JsonDocument.Parse(await again.Content.ReadAsStringAsync()).RootElement.GetProperty("receipt_number").GetString());

        // الدفع الزائد رصيد دائن
        Assert.Equal(HttpStatusCode.BadRequest, (await PayAsync(cashier, family.Guardian, 100, "bank_transfer")).StatusCode); // بلا مرجع
        await Flows.ReadAsync(await PayAsync(cashier, family.Guardian, 3000, "mada"), HttpStatusCode.Created);
        await Flows.ReadAsync(await PayAsync(cashier, family.Guardian, 100, "bank_transfer", reference: "FT-77"), HttpStatusCode.Created);
        account = await AccountAsync(s, family.Guardian);
        Assert.Equal((0m, 125m), (Num(account, "outstanding"), Num(account, "credit")));

        var till = (await GetAsync("/fees/till", cashier)).GetProperty("open");
        Assert.Equal((9100m, 3, "RC-2026-000001", "RC-2026-000003", 6500m),
            (Num(till, "total"), till.GetProperty("receipts").GetInt32(), till.GetProperty("first_receipt").GetString(), till.GetProperty("last_receipt").GetString(), Num(till, "expected_cash")));
        Assert.Equal(["cash", "mada", "bank_transfer"], till.GetProperty("methods").EnumerateArray().Select(m => m.GetProperty("method").GetString()));

        var summary = await GetAsync("/fees/summary", cashier);
        Assert.Equal((2, 3600m, 3600m, 0m), (summary.GetProperty("installment").GetProperty("seq").GetInt32(), Num(summary.GetProperty("installment"), "billed"),
            Num(summary.GetProperty("installment"), "collected"), Num(summary, "overdue")));

        // النقص يحتاج تفسيرًا، وبعد الإقفال لا دفعة
        Assert.Equal("difference_needs_note", await RefusedAsync(await Flows.PostAsync(Api.Sis, "/fees/till/close", new { counted_cash = 6490 }, cashier)));
        var closed = await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, "/fees/till/close", new { counted_cash = 6490, note = "ورقة ناقصة" }, cashier), HttpStatusCode.OK);
        Assert.Equal(-10, Num(closed, "difference"));
        Assert.Equal("till_not_open", await RefusedAsync(await PayAsync(cashier, family.Guardian, 100)));

        var pdf = await Flows.GetAsync(Api.Sis, $"/fees/payments/{paid.GetProperty("id").GetGuid()}/pdf", cashier);
        Assert.StartsWith("%PDF", Encoding.ASCII.GetString((await pdf.Content.ReadAsByteArrayAsync())[..8]), StringComparison.Ordinal);
        await CleanAsync(s);

        // المسجّل لا يحصّل، والمحصّل لا يدير البوابة
        var registrar = await Api.StaffAsync(s.Admin, "registrar");
        Assert.Equal(HttpStatusCode.Forbidden, (await PayAsync(registrar, family.Guardian, 100)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await Flows.GetAsync(Api.Sis, "/fees/gateway", cashier)).StatusCode);
    }

    [Fact]
    public async Task A_named_invoice_is_paid_first_and_credit_goes_to_the_next_invoice_or_is_handed_back()
    {
        var s = await SetupAsync();
        var family = await FamilyAsync(s);
        var cashier = await CashierAsync(s);
        await Flows.ReadAsync(await PayAsync(cashier, family.Guardian, 1000), HttpStatusCode.Created); // قبل أي فاتورة: رصيد كله
        await IssueAsync(s, First);
        var account = await AccountAsync(s, family.Guardian);
        Assert.Equal((FirstBill - 1000, 0m), (Num(account, "outstanding"), Num(account, "credit"))); // خُصم من الفاتورة التالية آليًا

        await IssueAsync(s, Second);
        account = await AccountAsync(s, family.Guardian);
        var second = account.GetProperty("invoices")[1].GetProperty("id").GetGuid();
        var paid = await Flows.ReadAsync(await PayAsync(cashier, family.Guardian, 3700, invoice: second), HttpStatusCode.Created);
        Assert.Equal([100m, 3600m], paid.GetProperty("allocations").EnumerateArray().Select(a => Num(a, "amount")).Order());

        // إشعار دائن على فاتورة مسددة يحرّر مالها إلى الأقدم المفتوحة، وما زاد رصيد
        var invoice = await GetAsync($"/fees/invoices/{second}", s.Admin);
        await Flows.ReadAsync(await CreditAsync(s, second, new[] { new { invoice_line_id = invoice.GetProperty("lines")[0].GetProperty("id").GetGuid(), amount = 3600 } }), HttpStatusCode.Created);
        account = await AccountAsync(s, family.Guardian);
        Assert.Equal((FirstBill - 1100 - 3600, 0m), (Num(account, "outstanding"), Num(account, "credit")));
        await Flows.ReadAsync(await PayAsync(cashier, family.Guardian, 1000), HttpStatusCode.Created);
        account = await AccountAsync(s, family.Guardian);
        Assert.Equal((0m, 325m), (Num(account, "outstanding"), Num(account, "credit")));

        // الرصيد يُرد من الدفعة التي بقي منها، ولا يزيد عليه
        var refundable = await GetAsync($"/fees/accounts/{family.Guardian}/refundable", s.Admin);
        Assert.Equal(325m, Num(refundable, "credit"));
        var receipt = Assert.Single(refundable.GetProperty("payments").EnumerateArray());
        Assert.Equal(["cash", "bank_transfer"], receipt.GetProperty("ways").EnumerateArray().Select(w => w.GetString()));
        var url = $"/fees/payments/{receipt.GetProperty("payment_id").GetGuid()}/refunds";
        object Refund(decimal amount, Guid request) => new { request_id = request, amount, way = "bank_transfer", reason = "رصيد زائد", reference = "TR-1" };
        var request = Guid.NewGuid();
        Assert.Equal("exceeds_credit", await RefusedAsync(await Flows.PostAsync(Api.Sis, url, Refund(326, Guid.NewGuid()), s.Admin)));
        for (var i = 0; i < 2; i++)
        {
            var refund = await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, url, Refund(325, request), s.Admin), HttpStatusCode.Created);
            Assert.Equal(("RF-2026-000001", "succeeded"), (refund.GetProperty("number").GetString(), refund.GetProperty("status").GetString()));
            Assert.Equal(0, Num(await AccountAsync(s, family.Guardian), "credit"));
        }

        Assert.Equal(HttpStatusCode.Forbidden, (await Flows.PostAsync(Api.Sis, url, Refund(1, Guid.NewGuid()), cashier)).StatusCode);
        await CleanAsync(s);
    }

    [Fact]
    public async Task Payments_at_the_same_moment_keep_the_numbering_and_never_overpay_an_invoice()
    {
        var s = await SetupAsync();
        var families = new List<Family>();
        foreach (var i in Enumerable.Range(0, 3))
        {
            families.Add(await FamilyAsync(s, $"طالبة {i}"));
        }

        await IssueAsync(s, First);
        var cashiers = await Task.WhenAll(Enumerable.Range(0, 3).Select(_ => CashierAsync(s, 0)));

        // 45 دفعة من ثلاثة محصّلين لثلاث أسر، ومعها إصدار القسط الثاني وإشعار دائن
        var invoice = await OnlyInvoiceAsync(s, "طالبة 0");
        var credit = CreditAsync(s, invoice.GetProperty("id").GetGuid(), new[] { new { invoice_line_id = invoice.GetProperty("lines")[0].GetProperty("id").GetGuid(), amount = 1000 } });
        var issue = IssueAsync(s, Second);
        var payments = await Task.WhenAll(Enumerable.Range(0, 45).Select(i => PayAsync(cashiers[i % 3], families[i / 3 % 3].Guardian, 400 + i)));
        Assert.All(payments, p => Assert.Equal(HttpStatusCode.Created, p.StatusCode));
        Assert.Equal(HttpStatusCode.Created, (await credit).StatusCode);
        await issue;

        var numbers = await Host.SisDb.QueryAsync($"SELECT receipt_number FROM fees.payment WHERE tenant_id = '{s.School.TenantId}' ORDER BY 1", r => r.GetString(0));
        Assert.Equal(Enumerable.Range(1, 45).Select(i => string.Create(CultureInfo.InvariantCulture, $"RC-2026-{i:000000}")), numbers);
        Assert.Equal(0, await Host.SisDb.ScalarAsync($"SELECT count(*) FROM fees.v_invoice_balance WHERE tenant_id = '{s.School.TenantId}' AND outstanding < 0"));
        Assert.Equal(0, await Host.SisDb.ScalarAsync($"SELECT count(*) FROM fees.guardian_balance WHERE tenant_id = '{s.School.TenantId}' AND outstanding > 0 AND credit > 0"));
        await CleanAsync(s);

        // الطلب نفسه من نافذتين معًا: دفعة واحدة
        var request = Guid.NewGuid();
        var twice = await Task.WhenAll(PayAsync(cashiers[0], families[0].Guardian, 50, request: request), PayAsync(cashiers[0], families[0].Guardian, 50, request: request));
        var receipts = await Task.WhenAll(twice.Select(async r => JsonDocument.Parse(await r.Content.ReadAsStringAsync()).RootElement.GetProperty("receipt_number").GetString()));
        Assert.Equal(["RC-2026-000046", "RC-2026-000046"], receipts);
    }

    [Fact]
    public async Task FeePaymentReceived_is_published_as_its_contract_says()
    {
        var s = await SetupAsync();
        var family = await FamilyAsync(s);
        await IssueAsync(s, First);
        var cashier = await CashierAsync(s);
        await using var connection = await new ConnectionFactory { Uri = new Uri(Host.BrokerUri) }.CreateConnectionAsync();
        await using var channel = await connection.CreateChannelAsync();
        var queue = (await channel.QueueDeclareAsync()).QueueName;
        await channel.QueueBindAsync(queue, "sis.events", Contract.Messages["FeePaymentReceived"].Address);
        await Flows.ReadAsync(await PayAsync(cashier, family.Guardian, 6000), HttpStatusCode.Created);

        var deadline = DateTime.UtcNow.AddSeconds(20);
        while (DateTime.UtcNow < deadline)
        {
            if (await channel.BasicGetAsync(queue, autoAck: true) is not { } delivery)
            {
                await Task.Delay(100);
                continue;
            }

            var json = JsonNode.Parse(Encoding.UTF8.GetString(delivery.Body.Span))!;
            if ((string?)json["tenant_id"] != s.School.TenantId.ToString())
            {
                continue;
            }

            Assert.True(Contract.Messages["FeePaymentReceived"].Validate(json, out var errors), $"{errors}\n{json.ToJsonString()}");
            Assert.Contains("RC-2026-000001", json.ToJsonString(), StringComparison.Ordinal);
            return;
        }

        Assert.Fail("FeePaymentReceived was not published.");
    }

    // ------------------------------------------------------------- الدفع الإلكتروني

    private async Task<string> ConnectAsync(Setup s)
    {
        var key = $"sk_test_{Guid.NewGuid():N}";
        var connected = await Flows.ReadAsync(await Flows.PutAsync(Api.Sis, "/fees/gateway", new { secret_key = key }, s.Admin), HttpStatusCode.OK);
        Assert.Equal((true, key[^4..]), (connected.GetProperty("connected").GetBoolean(), connected.GetProperty("key_hint").GetString()));
        return key;
    }

    private async Task<string> TokenAsync(Guid invoice) =>
        (await Host.SisDb.QueryAsync($"SELECT token FROM fees.invoice_link WHERE invoice_id = '{invoice}'", r => r.GetString(0))).Single();

    /// <summary>ولي الأمر يدفع في صفحة البوابة التجريبية.</summary>
    private async Task<HttpResponseMessage> PayPageAsync(string url, string outcome = "paid", string method = "mada")
    {
        using var client = Host.Sis.CreateClient(new() { AllowAutoRedirect = false });
        using var form = new FormUrlEncodedContent([new("method", method), new("outcome", outcome)]);
        return await client.PostAsync(new Uri(new Uri(url).AbsolutePath, UriKind.Relative), form);
    }

    private async Task<Guid> CheckoutAsync(Guid invoice) =>
        (await Host.SisDb.QueryAsync($"SELECT id FROM fees.checkout WHERE invoice_id = '{invoice}' ORDER BY created_at DESC LIMIT 1", r => r.GetGuid(0))).Single();

    [Fact]
    public async Task A_guardian_pays_from_the_message_link_and_a_repeated_notification_changes_nothing()
    {
        var s = await SetupAsync();
        var family = await FamilyAsync(s, "سارة عبدالله القحطاني");
        await IssueAsync(s, First);
        var invoice = (await OnlyInvoiceAsync(s)).GetProperty("id").GetGuid();
        await Service<MessageJob>().SendWaitingAsync(DateTimeOffset.UtcNow, s.School.TenantId, CancellationToken.None);
        var sms = NotificationsModule.LastMessageTo(Host.Core.Services, family.Phone)!;
        Assert.Equal("fees.invoice_issued", sms.Template);
        var link = new Uri(sms.Parameters["link"]);
        Assert.StartsWith("http://portal.test/pay/", link.ToString(), StringComparison.Ordinal);
        var token = link.Segments[^1];

        // بلا بوابة: الصفحة تعرض المبلغ ولا تدفع
        var page = await Flows.ReadAsync(await Flows.GetAsync(Api.Sis, $"/pay/{token}"), HttpStatusCode.OK);
        Assert.Equal((FirstBill, false, "سارة"), (Num(page, "outstanding"), page.GetProperty("can_pay_online").GetBoolean(), page.GetProperty("students")[0].GetProperty("ar").GetString()));
        Assert.DoesNotContain("القحطاني", page.GetRawText(), StringComparison.Ordinal);
        Assert.Equal("gateway_not_connected", await RefusedAsync(await Flows.PostAsync(Api.Sis, $"/pay/{token}/checkout", new { })));
        Assert.Equal("gateway_key_rejected", await RefusedAsync(await Flows.PutAsync(Api.Sis, "/fees/gateway", new { secret_key = "sk_live_" + Guid.NewGuid().ToString("N") }, s.Admin)));
        await ConnectAsync(s);
        Assert.Equal(0, await Host.SisDb.ScalarAsync($"SELECT count(*) FROM fees.gateway_account WHERE tenant_id = '{s.School.TenantId}' AND encode(secret_key_enc, 'escape') LIKE '%sk_test%'"));

        // الرابط إذن: يبقى قالبه في التتبع لا قيمته
        var spans = new ConcurrentQueue<Activity>();
        using (var listener = new ActivityListener
        {
            ShouldListenTo = source => source.Name == "Microsoft.AspNetCore",
            Sample = (ref ActivityCreationOptions<ActivityContext> _) => ActivitySamplingResult.AllDataAndRecorded,
            ActivityStopped = spans.Enqueue,
        })
        {
            ActivitySource.AddActivityListener(listener);
            await Flows.ReadAsync(await Flows.GetAsync(Api.Sis, $"/pay/{token}"), HttpStatusCode.OK);
            await RegistrationTests.EventuallyAsync(() => Task.FromResult(JsonSerializer.SerializeToElement(spans.Any(a => (string?)a.GetTagItem("url.path") == "/pay/{token}"))), x => x.GetBoolean());
        }

        Assert.DoesNotContain(spans, a => a.TagObjects.Any(tag => tag.Value is string v && v.Contains(token, StringComparison.Ordinal)));

        // اشتراك المدرسة في «قراءة فقط»: الفاتورة تُعرض، ولا دفعة جديدة، ولا يُقال لولي الأمر سبب
        Task State(string state) => Host.SisDb.ExecuteAsync($"UPDATE ref.entitlement SET lifecycle_state = '{state}' WHERE tenant_id = '{s.School.TenantId}'");
        await State("read_only");
        Assert.False((await Flows.ReadAsync(await Flows.GetAsync(Api.Sis, $"/pay/{token}"), HttpStatusCode.OK)).GetProperty("can_pay_online").GetBoolean());
        Assert.Equal("service_paused", await RefusedAsync(await Flows.PostAsync(Api.Sis, $"/pay/{token}/checkout", new { }), HttpStatusCode.Forbidden));
        Assert.Equal("service_paused", await RefusedAsync(await Flows.PostAsync(Api.Sis, $"/pay/{token}/sadad", new { }), HttpStatusCode.Forbidden));
        await State("active");

        // صفحة واحدة لمن ضغط مرتين
        var url = (await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/pay/{token}/checkout", new { }), HttpStatusCode.OK)).GetProperty("url").GetString()!;
        Assert.Equal(url, (await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/pay/{token}/checkout", new { }), HttpStatusCode.OK)).GetProperty("url").GetString());
        var checkout = await CheckoutAsync(invoice);

        // إشعار قبل الدفع، أو مرفوضة: لا شيء يُسجَّل
        var notify = $"/pay/notifications/{checkout}";
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, notify, new { status = "paid", amount = 1 }), HttpStatusCode.OK);
        await PayPageAsync(url, "failed");
        await Flows.PostAsync(Api.Sis, notify, new { status = "paid" });
        Assert.Equal(FirstBill, Num(await AccountAsync(s, family.Guardian), "outstanding"));

        var back = await PayPageAsync(url);
        Assert.StartsWith(link.ToString(), back.Headers.Location!.ToString(), StringComparison.Ordinal);
        await Task.WhenAll(Enumerable.Range(0, 6).Select(_ => Flows.PostAsync(Api.Sis, notify, new { status = "paid" })));

        page = await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/pay/{token}/refresh", new { }), HttpStatusCode.OK);
        Assert.Equal(0, Num(page, "outstanding"));
        var receipt = Assert.Single(page.GetProperty("payments").EnumerateArray());
        Assert.Equal(("RC-2026-000001", "mada", FirstBill), (receipt.GetProperty("receipt_number").GetString(), receipt.GetProperty("method").GetString(), Num(receipt, "amount")));
        Assert.Equal(1, await Host.SisDb.ScalarAsync($"SELECT count(*) FROM fees.payment WHERE tenant_id = '{s.School.TenantId}'"));
        Assert.Equal(9, await Host.SisDb.ScalarAsync($"SELECT notifications FROM fees.checkout WHERE id = '{checkout}'"));
        Assert.Equal("invoice_settled", await RefusedAsync(await Flows.PostAsync(Api.Sis, $"/pay/{token}/checkout", new { })));

        await Service<MessageJob>().SendWaitingAsync(DateTimeOffset.UtcNow, s.School.TenantId, CancellationToken.None);
        Assert.Equal("fees.receipt", NotificationsModule.LastMessageTo(Host.Core.Services, family.Phone)!.Template);
        Assert.Equal(HttpStatusCode.NotFound, (await Flows.GetAsync(Api.Sis, "/pay/AAAAAAAAAAAAAAAAAAAAAA")).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await Flows.PostAsync(Api.Sis, $"/pay/notifications/{Guid.NewGuid()}", new { })).StatusCode);
        await CleanAsync(s);
    }

    [Fact]
    public async Task A_guardian_pays_in_the_app_only_their_own_invoice_and_sees_the_receipt()
    {
        var s = await SetupAsync();
        var family = await FamilyAsync(s);
        await FamilyAsync(s, "أسرة أخرى");
        await IssueAsync(s, First);
        await ConnectAsync(s);
        var (_, _, guardian) = await Api.GuardianAsync(s.School, family.Phone);
        var mine = (await GetAsync("/my/invoices", guardian)).GetProperty("items")[0].GetProperty("id").GetGuid();
        var foreign = (await OnlyInvoiceAsync(s, "أسرة أخرى")).GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.NotFound, (await Flows.PostAsync(Api.Sis, $"/my/invoices/{foreign}/checkout", new { }, guardian)).StatusCode);

        var url = (await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/my/invoices/{mine}/checkout", new { }, guardian), HttpStatusCode.OK)).GetProperty("url").GetString()!;
        await PayPageAsync(url, method: "applepay");
        var detail = await GetAsync($"/my/invoices/{mine}", guardian);
        Assert.Equal(0, Num(detail.GetProperty("invoice"), "outstanding"));
        var payment = Assert.Single(detail.GetProperty("invoice").GetProperty("payments").EnumerateArray());
        Assert.Equal(("RC-2026-000001", "apple_pay"), (payment.GetProperty("receipt_number").GetString(), payment.GetProperty("method").GetString()));
    }

    [Fact]
    public async Task Less_than_one_riyal_is_paid_at_the_school_because_the_gateway_refuses_it()
    {
        var s = await SetupAsync();
        var family = await FamilyAsync(s);
        await IssueAsync(s, First);
        await ConnectAsync(s);
        await Flows.ReadAsync(await PayAsync(await CashierAsync(s), family.Guardian, FirstBill - 0.50m), HttpStatusCode.Created);
        var token = await TokenAsync((await OnlyInvoiceAsync(s)).GetProperty("id").GetGuid());
        var problem = await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/pay/{token}/checkout", new { }), HttpStatusCode.Conflict);
        Assert.Contains("amount_below_minimum", problem.ToString(), StringComparison.Ordinal);
    }

    // ------------------------------------------------------------- الرسائل والتذكير

    private Task<List<(string Template, string Channel)>> SentAsync(Setup s) =>
        Host.CoreDb.QueryAsync($"SELECT template_code, channel::text FROM notify.message WHERE tenant_id = '{s.School.TenantId}' AND template_code LIKE 'fees.%' ORDER BY id",
            r => (r.GetString(0), r.GetString(1)));

    [Fact]
    public async Task Reminders_go_out_before_on_and_after_the_due_day_and_stop_when_it_is_paid()
    {
        var s = await SetupAsync();
        var family = await FamilyAsync(s);
        await IssueAsync(s, Second);
        var job = Service<MessageJob>();
        var tenant = s.School.TenantId;
        async Task<int> OnAsync(int day, int hour = 10) => await job.RemindAsync(new DateTimeOffset(2027, 1, day, hour, 0, 0, TimeSpan.FromHours(3)), tenant, CancellationToken.None);
        async Task<List<string>> KeysAsync() => await Host.SisDb.QueryAsync($"""
            SELECT template_code || ':' || status FROM fees.guardian_message WHERE tenant_id = '{tenant}' AND template_code LIKE 'fees.reminder%' ORDER BY id
            """, r => r.GetString(0));

        // الاستحقاق 17 يناير، والمدد 3 قبله ويومه و7 بعده
        Assert.Equal(0, await OnAsync(13));
        Assert.Equal(0, await OnAsync(14, 8)); // قبل التاسعة
        Assert.Equal(1, await OnAsync(14));
        Assert.Equal(0, await OnAsync(14, 15)); // مرة في اليوم
        Assert.Equal(0, await OnAsync(15)); // يستدرك أمس، وقد أُرسل
        await job.SendWaitingAsync(DateTimeOffset.UtcNow, tenant, CancellationToken.None);
        var sms = NotificationsModule.LastMessageTo(Host.Core.Services, family.Phone)!;
        Assert.Equal(("fees.reminder_before", "3,600.00", "2027-01-17"), (sms.Template, sms.Parameters["amount"], sms.Parameters["due_on"]));

        Assert.Equal(1, await OnAsync(18)); // توقفت الخدمة يوم الاستحقاق: يُستدرك
        var cashier = await CashierAsync(s);
        await Flows.ReadAsync(await PayAsync(cashier, family.Guardian, 3600), HttpStatusCode.Created); // سُدد قبل إرسال التذكير
        await job.SendWaitingAsync(DateTimeOffset.UtcNow, tenant, CancellationToken.None);
        Assert.Equal(0, await OnAsync(24)); // مسددة: لا تذكير بعدها
        Assert.Equal(["fees.reminder_before:sent", "fees.reminder_due:skipped"], await KeysAsync());

        Assert.Equal(["fees.invoice_issued", "fees.receipt", "fees.reminder_before"], (await SentAsync(s)).Select(m => m.Template).Distinct().Order());
        Assert.Equal(["in_app", "sms"], (await SentAsync(s)).Select(m => m.Channel).Distinct().Order());
    }

    [Fact]
    public async Task The_school_changes_its_reminder_days_and_an_overdue_invoice_is_reminded_once()
    {
        var s = await SetupAsync(change: x =>
        {
            x["options"]!["reminder_days_before"] = 5;
            x["options"]!["reminder_on_due_day"] = false;
            x["options"]!["reminder_days_after"] = 10;
        });
        await FamilyAsync(s);
        await IssueAsync(s, Second);
        var job = Service<MessageJob>();
        var days = new List<int>();
        for (var day = 1; day <= 31; day++)
        {
            if (await job.RemindAsync(new DateTimeOffset(2027, 1, day, 9, 30, 0, TimeSpan.FromHours(3)), s.School.TenantId, CancellationToken.None) > 0)
            {
                days.Add(day);
            }
        }

        Assert.Equal([12, 27], days);
    }

    private static readonly string[] Channels = ["in_app", "sms"];

    [Fact]
    public async Task The_core_sends_once_per_key_respects_muted_messages_and_never_stores_the_link()
    {
        var school = await Api.CreateSchoolAsync();
        var (phone, profile, _) = await Api.GuardianAsync(school);
        var service = await Api.ServiceAsync("core.notifications.send");
        async Task<HttpResponseMessage> SendAsync(string key, Session session, object? body = null)
        {
            using var request = new HttpRequestMessage(HttpMethod.Post, "/notifications")
            {
                Content = System.Net.Http.Json.JsonContent.Create(body ?? new
                {
                    tenant_id = school.TenantId,
                    template_code = "fees.invoice_issued",
                    category = "fees",
                    recipients = new[] { new { profile_id = profile } },
                    channels = Channels,
                    variables = new { school = "مدرسة", school_en = "School", number = "FEE-1", amount = "10.00", due_on = "2027-01-01" },
                    link = "http://portal.test/pay/secret-token",
                }),
            };
            request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", session.AccessToken);
            request.Headers.Add("Idempotency-Key", key);
            return await Api.Core.SendAsync(request);
        }

        var key = Guid.NewGuid().ToString();
        var first = await Flows.ReadAsync(await SendAsync(key, service), HttpStatusCode.Accepted);
        var repeated = await Flows.ReadAsync(await SendAsync(key, service), HttpStatusCode.Accepted);
        Assert.Equal(2, first.GetProperty("message_ids").GetArrayLength());
        Assert.Equal(first.GetProperty("message_ids").EnumerateArray().Select(i => i.GetGuid()).Order(), repeated.GetProperty("message_ids").EnumerateArray().Select(i => i.GetGuid()).Order());
        Assert.Equal("http://portal.test/pay/secret-token", NotificationsModule.LastMessageTo(Host.Core.Services, phone)!.Parameters["link"]);
        var log = await Host.CoreDb.QueryAsync($"SELECT payload::text FROM notify.message WHERE tenant_id = '{school.TenantId}' AND template_code = 'fees.invoice_issued'", r => r.GetString(0));
        Assert.Equal(2, log.Count);
        Assert.DoesNotContain("secret-token", string.Concat(log), StringComparison.Ordinal);

        await Host.CoreDb.ExecuteAsync($"""
            INSERT INTO notify.preference (person_id, category, channel, enabled) SELECT person_id, 'fees', 'sms', false FROM identity.profile WHERE id = '{profile}'
            """);
        var muted = await Flows.ReadAsync(await SendAsync(Guid.NewGuid().ToString(), service), HttpStatusCode.Accepted);
        Assert.Equal(1, await Host.CoreDb.ScalarAsync($"SELECT count(*) FROM notify.message WHERE tenant_id = '{school.TenantId}' AND channel = 'in_app' AND idempotency_key IS NOT NULL AND id = ANY(ARRAY[{string.Join(',', muted.GetProperty("message_ids").EnumerateArray().Select(i => $"'{i.GetGuid()}'"))}]::uuid[])"));
        Assert.Equal(HttpStatusCode.Forbidden, (await SendAsync(key, await Api.ServiceAsync())).StatusCode); // رمز بلا هذا النطاق
        Assert.Equal(HttpStatusCode.BadRequest, (await SendAsync("short", service)).StatusCode);
    }

    // ------------------------------------------------------------- الانسحاب

    /// <summary>أرقام لوحة التصميم: السنوي 18,700، والقسط الأول 40% مع الكتب 8,140، والمستحق عن شهر من عشرة 1,870.</summary>
    private Task<Setup> BoardSchoolAsync(string policy) => SetupAsync(startsOn: "2026-08-22", endsOn: "2027-06-08", change: x =>
    {
        x["options"]!["withdrawal_policy"] = policy;
        x["items"]!.AsArray().First(i => (string)i!["code"]! == "books")!["tax_category"] = "education";
        var grade = x["grades"]!.AsArray().First(g => g!["amounts"]!.AsArray().Any(a => (decimal)a!["amount"]! == 12000));
        grade!["amounts"]![0]!["amount"] = 17600;
        grade["amounts"]![1]!["amount"] = 1100;
    });

    private static object Leave(string date, string policy) => new { effective_date = date, reason_code = "relocation", fee_policy = policy };

    [Fact]
    public async Task Leaving_with_proration_charges_the_months_on_every_item_and_credits_the_rest()
    {
        var s = await BoardSchoolAsync("prorate_credit");
        var family = await FamilyAsync(s, enrolledOn: "2026-08-22");
        var cashier = await CashierAsync(s);
        await IssueAsync(s, First);
        await Flows.ReadAsync(await PayAsync(cashier, family.Guardian, 8140), HttpStatusCode.Created);

        var preview = await GetAsync($"/students/{family.Student}/leaving-fees?effective_date=2026-09-12", s.Admin);
        Assert.Equal(("prorate_credit", 1, 10), (preview.GetProperty("policy").GetString(), preview.GetProperty("months").GetInt32(), preview.GetProperty("total_months").GetInt32()));
        var items = preview.GetProperty("items").EnumerateArray().Select(i => (Num(i, "yearly"), Num(i, "billed"), Num(i, "due"), Num(i, "credit"))).ToList();
        Assert.Equal([(17600m, 7040m, 1760m, 5280m), (1100m, 1100m, 110m, 990m)], items);
        Assert.Equal((18700m, 8140m, 1870m, 6270m), (items.Sum(i => i.Item1), items.Sum(i => i.Item2), items.Sum(i => i.Item3), items.Sum(i => i.Item4)));
        var account = preview.GetProperty("account");
        Assert.Equal((8140m, 0m, 6270m), (Num(account, "paid"), Num(account, "outstanding_after"), Num(account, "credit_after")));
        Assert.Equal([2, 3], preview.GetProperty("canceled").EnumerateArray().Select(c => c.GetProperty("seq").GetInt32()));

        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/students/{family.Student}/withdrawal", Leave("2026-09-12", "prorate_credit"), s.Admin), HttpStatusCode.OK);
        var after = await AccountAsync(s, family.Guardian);
        Assert.Equal((0m, 6270m), (Num(after, "outstanding"), Num(after, "credit"))); // للأسرة، ويُرد خارج النظام
        var note = Assert.Single((await OnlyInvoiceAsync(s)).GetProperty("credit_notes").EnumerateArray());
        Assert.Equal(("withdrawal_prorate", 6270m), (note.GetProperty("reason_code").GetString(), Num(note, "total")));

        // لا يصدر له قسط بعدها
        var next = await PreviewAsync(s, Second);
        Assert.Equal(0, next.GetProperty("invoices").GetInt32());
        await CleanAsync(s);
    }

    [Fact]
    public async Task Leaving_with_cancellation_keeps_what_was_issued_and_an_exception_needs_finance()
    {
        var s = await BoardSchoolAsync("cancel_unissued");
        var family = await FamilyAsync(s, enrolledOn: "2026-08-22");
        var other = await FamilyAsync(s, "ريم", "2026-08-22");
        await IssueAsync(s, First);
        var registrar = await Api.StaffAsync(s.Admin, "registrar");
        Assert.Equal("policy_needs_finance", await RefusedAsync(await Flows.PostAsync(Api.Sis, $"/students/{family.Student}/withdrawal", Leave("2026-09-12", "prorate_credit"), registrar)));
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/students/{family.Student}/withdrawal", Leave("2026-09-12", "cancel_unissued"), registrar), HttpStatusCode.OK);
        var account = await AccountAsync(s, family.Guardian);
        Assert.Equal((8140m, 0m), (Num(account, "outstanding"), Num(account, "credit"))); // ما صدر يبقى مستحقًا
        Assert.Equal(1, (await PreviewAsync(s, Second)).GetProperty("invoices").GetInt32()); // الأسرة الأخرى وحدها

        // النقل بسياسة الاستثناء من المالية: غير المسدد يُلغى من الفاتورة، ولا رصيد
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/students/{other.Student}/transfer", new { effective_date = "2026-12-01", fee_policy = "prorate_credit" }, s.Admin), HttpStatusCode.OK);
        account = await AccountAsync(s, other.Guardian);
        Assert.Equal((7040m + 440m, 0m), (Num(account, "outstanding"), Num(account, "credit"))); // الدراسية فُوترت بقدر المستحق، والكتب 1,100 صارت 440
        await CleanAsync(s);
    }

    [Fact]
    public async Task Leaving_with_proration_after_more_months_than_were_invoiced_issues_a_final_invoice()
    {
        var s = await BoardSchoolAsync("prorate_credit");
        var family = await FamilyAsync(s, enrolledOn: "2026-08-22");
        await IssueAsync(s, First);

        // خمسة أشهر من عشرة: الدراسية 8,800 فُوتر منها 7,040، والكتب 550 فُوترت 1,100
        var preview = await GetAsync($"/students/{family.Student}/leaving-fees?effective_date=2026-12-22", s.Admin);
        var items = preview.GetProperty("items").EnumerateArray().Select(i => (Num(i, "billed"), Num(i, "due"), Num(i, "credit"), Num(i, "invoice"))).ToList();
        Assert.Equal([(7040m, 8800m, 0m, 1760m), (1100m, 550m, 550m, 0m)], items);
        var final = preview.GetProperty("final_invoice");
        Assert.Equal((1760m, 0m, 1760m, null), (Num(final, "subtotal"), Num(final, "tax"), Num(final, "total"), final.GetProperty("problem").GetString())); // مواطن: بنسبة الصفر
        Assert.Equal(8140m - 550m + 1760m, Num(preview.GetProperty("account"), "outstanding_after"));

        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/students/{family.Student}/withdrawal", Leave("2026-12-22", "prorate_credit"), s.Admin), HttpStatusCode.OK);
        Assert.Equal((9350m, 0m), (Num(await AccountAsync(s, family.Guardian), "outstanding"), 0m)); // 8,800 + 550
        var invoice = (await GetAsync("/fees/invoices", s.Admin)).GetProperty("items").EnumerateArray().Single(i => i.GetProperty("is_final").GetBoolean());
        Assert.Equal((1760m, 2), (Num(invoice, "total"), invoice.GetProperty("installment_seq").GetInt32()));
        var detail = await GetAsync($"/fees/invoices/{invoice.GetProperty("id").GetGuid()}", s.Admin);
        Assert.Equal(JsonValueKind.Object, detail.GetProperty("reporting").ValueKind); // مستندها الضريبي في السلسلة

        // خرج: لا قسط بعدها، ولا تُحسب الختامية قسطًا جاريًا، ولا يُعاد إصدارها
        Assert.Equal(0, (await PreviewAsync(s, Second)).GetProperty("invoices").GetInt32());
        Assert.Equal(1, (await GetAsync("/fees/summary", s.Admin)).GetProperty("installment").GetProperty("seq").GetInt32());
        var lines = detail.GetProperty("lines").EnumerateArray().Select(l => new { invoice_line_id = l.GetProperty("id").GetGuid(), amount = 1760m }).ToArray();
        Assert.Equal("final_not_reissued", await RefusedAsync(await Flows.PostAsync(Api.Sis, $"/fees/invoices/{invoice.GetProperty("id").GetGuid()}/credit-notes",
            new { request_id = Guid.NewGuid(), reason_code = "correction", note = "x", lines, release = true }, s.Admin)));
        await CleanAsync(s);
    }

    [Fact]
    public async Task A_final_invoice_charges_the_first_month_before_any_installment_and_never_what_a_credit_note_waived()
    {
        var s = await BoardSchoolAsync("prorate_credit");
        var early = await FamilyAsync(s, enrolledOn: "2026-08-22");
        var before = await FamilyAsync(s, "ريم", "2026-08-20");
        var waived = await FamilyAsync(s, "سارة", "2026-08-22");
        var none = await GetAsync($"/students/{before.Student}/leaving-fees?effective_date=2026-08-21", s.Admin); // قبل أن يبدأ العام
        Assert.Equal((0, JsonValueKind.Null), (none.GetProperty("months").GetInt32(), none.GetProperty("final_invoice").ValueKind));
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/students/{before.Student}/withdrawal", Leave("2026-08-21", "prorate_credit"), s.Admin), HttpStatusCode.OK);
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/students/{early.Student}/withdrawal", Leave("2026-09-10", "prorate_credit"), s.Admin), HttpStatusCode.OK);
        var final = await OnlyInvoiceAsync(s);
        Assert.Equal((1870m, true), (Num(final, "total"), final.GetProperty("is_final").GetBoolean())); // شهر من كل بند

        // إعفاء من الدراسية بإشعار بعد القسط الأول: ما أُعفي منه لا يعود في الختامية
        await IssueAsync(s, First);
        var invoice = (await GetAsync("/fees/invoices", s.Admin)).GetProperty("items").EnumerateArray().Single(i => !i.GetProperty("is_final").GetBoolean());
        var tuition = (await GetAsync($"/fees/invoices/{invoice.GetProperty("id").GetGuid()}", s.Admin)).GetProperty("lines").EnumerateArray().Single(l => Num(l, "amount") == 7040);
        await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/fees/invoices/{invoice.GetProperty("id").GetGuid()}/credit-notes",
            new { request_id = Guid.NewGuid(), reason_code = "discount_granted", note = "إعفاء", lines = new[] { new { invoice_line_id = tuition.GetProperty("id").GetGuid(), amount = 1000 } }, release = false }, s.Admin), HttpStatusCode.Created);
        var preview = await GetAsync($"/students/{waived.Student}/leaving-fees?effective_date=2026-12-01", s.Admin); // أربعة أشهر = 7,040
        Assert.Equal(JsonValueKind.Null, preview.GetProperty("final_invoice").ValueKind);
        await CleanAsync(s);
    }

    [Theory]
    [InlineData("2026-08-22", "2027-06-08", "2026-08-21", 0, 10)] // قبل بداية العام
    [InlineData("2026-08-22", "2027-06-08", "2026-09-12", 1, 10)] // اللوحة
    [InlineData("2026-08-22", "2027-06-08", "2026-09-21", 1, 10)]
    [InlineData("2026-08-22", "2027-06-08", "2026-09-22", 2, 10)] // أول يوم من الشهر الثاني يُحسب كاملًا
    [InlineData("2026-08-22", "2027-06-08", "2027-06-08", 10, 10)]
    [InlineData("2026-08-31", "2027-06-30", "2027-02-28", 7, 10)] // نهاية شهر قصير
    [InlineData("2026-08-23", "2027-06-10", "2026-08-23", 1, 10)]
    public void Months_are_counted_from_the_first_day_of_the_year(string start, string end, string date, int elapsed, int total)
    {
        static DateOnly D(string v) => DateOnly.ParseExact(v, "yyyy-MM-dd", CultureInfo.InvariantCulture);
        var months = LeavingFees.Months(D(start), D(end), D(date));
        Assert.Equal((elapsed, total), (months.Elapsed, months.Total));
    }

    // ------------------------------------------------------------- المطابقة اليومية

    [Fact]
    public async Task The_daily_reconciliation_finds_a_planted_difference_and_raises_the_alert()
    {
        var s = await SetupAsync();
        var family = await FamilyAsync(s);
        await IssueAsync(s, First);
        var cashier = await CashierAsync(s);
        var paid = await Flows.ReadAsync(await PayAsync(cashier, family.Guardian, 1000), HttpStatusCode.Created);
        var job = Service<Reconciliation>();
        var tenant = s.School.TenantId;
        long alerts = 0;
        using var listener = new System.Diagnostics.Metrics.MeterListener
        {
            InstrumentPublished = (instrument, l) =>
            {
                if (instrument.Name == "edu.fees.reconciliation.differences")
                {
                    l.EnableMeasurementEvents(instrument);
                }
            },
        };
        listener.SetMeasurementEventCallback<long>((_, value, _, _) => Interlocked.Add(ref alerts, value));
        listener.Start();

        // مرة في اليوم من الثانية صباحًا، وبلا فرق
        Assert.Equal(0, await job.RunDueAsync(new DateTimeOffset(2026, 12, 24, 1, 59, 0, TimeSpan.FromHours(3)), tenant, CancellationToken.None));
        Assert.Equal(1, await job.RunDueAsync(new DateTimeOffset(2026, 12, 24, 2, 1, 0, TimeSpan.FromHours(3)), tenant, CancellationToken.None));
        Assert.Equal(0, await job.RunDueAsync(new DateTimeOffset(2026, 12, 24, 5, 0, 0, TimeSpan.FromHours(3)), tenant, CancellationToken.None));
        var last = (await GetAsync("/fees/reconciliation", cashier)).GetProperty("last");
        Assert.Equal((0, "2026-12-24", FirstBill - 1000), (last.GetProperty("difference_count").GetInt32(), last.GetProperty("local_day").GetString(), Num(last, "outstanding")));

        // أرقام الشهادات وطلبات القبول ليست من المالية، وما تُرك بعد فقدان المنطقة موثق: لا فرق
        await Host.SisDb.ExecuteAsync($"""
            INSERT INTO platform.document_series (tenant_id, code, year, next_number) VALUES ('{tenant}', 'DOC', 2026, 5), ('{tenant}', 'ADM', 2026, 3);
            UPDATE platform.document_series SET next_number = 10001, skipped = int8multirange(int8range(next_number, 10001)) WHERE tenant_id = '{tenant}' AND code = 'RC';
            """);
        Assert.Equal(0, (await ReconcileAsync(s)).DifferenceCount);
        await Host.SisDb.ExecuteAsync($"UPDATE platform.document_series SET next_number = 2, skipped = DEFAULT WHERE tenant_id = '{tenant}' AND code = 'RC'");

        // فرق مزروع مباشرة في القاعدة: رصيد محفوظ، ورقم إيصال مفقود
        await Host.SisDb.ExecuteAsync($"UPDATE fees.guardian_balance SET billed = billed + 50 WHERE guardian_profile_id = '{family.Guardian}'");
        await Host.SisDb.ExecuteAsync($"UPDATE platform.document_series SET next_number = next_number + 1 WHERE tenant_id = '{tenant}' AND code = 'RC'");
        var before = Interlocked.Read(ref alerts);
        var run = (await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, "/fees/reconciliation", new { }, s.Admin), HttpStatusCode.OK)).GetProperty("last");
        Assert.Equal(["guardian_balance", "number_gap"], run.GetProperty("differences").EnumerateArray().Select(d => d.GetProperty("kind").GetString()!).Order());
        Assert.Equal("2", run.GetProperty("differences").EnumerateArray().First(d => d.GetProperty("kind").GetString() == "number_gap").GetProperty("detail").GetString());
        Assert.True(Interlocked.Read(ref alerts) >= before + 2);
        Assert.Equal(2, (await GetAsync("/fees/reconciliation", cashier)).GetProperty("last").GetProperty("differences").GetArrayLength());
        Assert.Equal(HttpStatusCode.Forbidden, (await Flows.PostAsync(Api.Sis, "/fees/reconciliation", new { }, cashier)).StatusCode);
        Assert.NotEqual(Guid.Empty, paid.GetProperty("id").GetGuid());
    }

    [Fact]
    public async Task Gateway_payments_are_matched_both_ways_and_a_lost_notification_is_recovered()
    {
        var s = await SetupAsync();
        var family = await FamilyAsync(s);
        await IssueAsync(s, First);
        var key = await ConnectAsync(s);
        var invoice = (await OnlyInvoiceAsync(s)).GetProperty("id").GetGuid();
        var token = await TokenAsync(invoice);
        var gateway = Service<TestGateway>();

        // الإشعار ضاع: السؤال الدوري يجد الدفعة
        var url = (await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/pay/{token}/checkout", new { }), HttpStatusCode.OK)).GetProperty("url").GetString()!;
        gateway.Mute(new Uri(url).Segments[^1]);
        await PayPageAsync(url);
        Assert.Equal(FirstBill, Num(await AccountAsync(s, family.Guardian), "outstanding"));
        Assert.True(await Service<Checkouts>().CheckWaitingAsync(DateTimeOffset.UtcNow.AddMinutes(3), CancellationToken.None) >= 1);
        Assert.Equal(0, Num(await AccountAsync(s, family.Guardian), "outstanding"));

        // وضاع إشعار أخرى، والمطابقة تسجلها قبل أن تعدّها فرقًا
        await IssueAsync(s, Second);
        var second = await TokenAsync((await AccountAsync(s, family.Guardian)).GetProperty("invoices").EnumerateArray().First(i => Num(i, "outstanding") > 0).GetProperty("id").GetGuid());
        url = (await Flows.ReadAsync(await Flows.PostAsync(Api.Sis, $"/pay/{second}/checkout", new { }), HttpStatusCode.OK)).GetProperty("url").GetString()!;
        gateway.Mute(new Uri(url).Segments[^1]);
        await PayPageAsync(url);
        var run = await ReconcileAsync(s);
        Assert.True(run.DifferenceCount == 0, string.Join("\n", run.Differences));
        Assert.Equal(2, run.GatewayPayments);
        Assert.Equal(0, Num(await AccountAsync(s, family.Guardian), "outstanding"));

        // دفعة عند البوابة لا نعرفها، وإيصال عندنا لا تعرفه
        var planted = gateway.PlantPayment(key, 12345);
        gateway.Forget(new Uri(url).Segments[^1]);
        run = await ReconcileAsync(s, DateTimeOffset.UtcNow.AddSeconds(1));
        Assert.Equal([("gateway_payment_unrecorded", planted), ("receipt_not_at_gateway", "RC-2026-000002")], run.Differences.Select(d => (d.Kind, d.Subject)).Order());
        Assert.Equal(123.45m, run.Differences.First(d => d.Kind == "gateway_payment_unrecorded").Expected);
    }
}
