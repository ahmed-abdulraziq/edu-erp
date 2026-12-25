using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using System.Text.RegularExpressions;
using EduErp.Core.Commerce.Billing;
using EduErp.Core.Notifications;
using EduErp.Platform;
using EduErp.Platform.Moyasar;
using EduErp.Platform.Zatca;
using Microsoft.Extensions.DependencyInjection;

namespace EduErp.Api.Tests;

/// <summary>
/// الشريحة 1ب، المرحلة 6: اشتراك المدرسة من العقد حتى الانتهاء. المحرك يأخذ يومه من الاختبار، فالسنة تمر في ثوانٍ، وكل دور يُشغَّل مرتين:
/// ما يُفوتر مرتين يظهر في أي اختبار هنا.
/// </summary>
public sealed partial class BillingTests(ApiHost host)
{
    private Flows Api { get; } = new(host);


    private static DateOnly Today => DateOnly.FromDateTime(DateTime.UtcNow.AddHours(3));

    private static DateTimeOffset At(DateOnly day, int hour = 9) => new(day, new TimeOnly(hour, 0), TimeSpan.FromHours(3));

    private T Core<T>() where T : notnull => host.Core.Services.GetRequiredService<T>();

    private sealed record Client(School School, Session Admin, string AdminEmail, Guid Subscription)
    {
        public Guid Tenant => School.TenantId;
    }

    public static object Party(string name = "شركة منصة المدارس", string? vat = "399999999900003", string registration = "1010010000") => new
    {
        name,
        vat_number = vat,
        commercial_registration = registration,
        street = "طريق الملك فهد",
        building_number = "1234",
        district = "العليا",
        city = "الرياض",
        postal_zone = "12211",
    };

    private Task SellerAsync() => Api.PlatformSellerAsync();

    private async Task<JsonElement> OpsAsync(HttpMethod method, string url, object? body = null, HttpStatusCode status = HttpStatusCode.OK)
    {
        var op = await Api.OperatorAsync();
        return await Flows.ReadAsync(method == HttpMethod.Get ? await Flows.GetAsync(Api.Core, url, op)
            : method == HttpMethod.Put ? await Flows.PutAsync(Api.Core, url, body!, op) : await Flows.PostAsync(Api.Core, url, body!, op), status);
    }

    private async Task<JsonElement> SchoolGetAsync(Client c, HttpStatusCode status = HttpStatusCode.OK) => await Flows.ReadAsync(await Flows.GetAsync(Api.Core, "/subscription", c.Admin), status);

    private static object Terms(decimal students, string plan = "sis-complete", int installments = 1, int years = 1, bool setup = false, string? discount = null, decimal? percent = null, string? reason = null, string? approvedBy = null, DateOnly? start = null) =>
        new { plan, students, starts_on = start ?? Today, term_years = years, installments, assisted_setup = setup, discount_kind = discount, discount_percent = percent, discount_reason = reason, approved_by = approvedBy, document_ref = "عقد 1" };

    private async Task<Client> SchoolAsync()
    {
        await SellerAsync();
        var school = await Api.CreateSchoolAsync(live: false);
        var (email, admin) = await Api.SchoolAdminAsync(school);
        await OpsAsync(HttpMethod.Put, $"/ops/schools/{school.TenantId}/billing-details", Party("مدارس النور الأهلية", null, "4030099999"));
        var id = await host.CoreDb.QueryAsync($"SELECT subscription_id FROM commerce.subscription_coverage WHERE tenant_id = '{school.TenantId}'", r => r.GetGuid(0));
        return new Client(school, admin, email, id.Single());
    }

    private async Task<Client> SignedAsync(object terms)
    {
        var c = await SchoolAsync();
        await OpsAsync(HttpMethod.Post, $"/ops/schools/{c.Tenant}/contract", terms, HttpStatusCode.Created);
        await ClearAsync();
        return c;
    }

    private Task<int> ClearAsync(DateTimeOffset? now = null) => Core<Clearance>().RunAsync(now ?? DateTimeOffset.UtcNow, CancellationToken.None);

    /// <summary>دور يوم كامل، مرتين.</summary>
    private async Task DayAsync(Client c, DateOnly day)
    {
        for (var i = 0; i < 2; i++)
        {
            await Core<BillingEngine>().RunOneAsync(c.Subscription, new TenantId(c.Tenant), At(day, 9 + i), CancellationToken.None);
            await ClearAsync(At(day, 9 + i));
        }
    }

    private Task CountedAsync(Client c, DateOnly day, int students) =>
        host.CoreDb.ExecuteAsync($"INSERT INTO commerce.usage_snapshot (tenant_id, metric, measured_on, value, reported_by) VALUES ('{c.Tenant}', 'enrolled_students', '{day:yyyy-MM-dd}', {students}, 'sis') ON CONFLICT (tenant_id, metric, measured_on) DO UPDATE SET value = EXCLUDED.value");

    private async Task<string> StateAsync(Client c) =>
        (await host.CoreDb.QueryAsync($"SELECT state::text || ':' || state_reason FROM commerce.subscription WHERE id = '{c.Subscription}'", r => r.GetString(0))).Single();

    private async Task<List<(string Reason, decimal Net, decimal Left)>> BillsAsync(Client c) => await host.CoreDb.QueryAsync($"""
        SELECT i.reason, i.subtotal_amount, i.outstanding FROM commerce.saas_invoice i JOIN commerce.subscription s ON s.customer_account_id = i.customer_account_id WHERE s.id = '{c.Subscription}' ORDER BY i.issued_at, i.number
        """, r => (r.GetString(0), r.GetDecimal(1), r.GetDecimal(2)));

    private async Task<Guid> BillAsync(Client c, string reason = "installment", int skip = 0) => (await host.CoreDb.QueryAsync($"""
        SELECT i.id FROM commerce.saas_invoice i JOIN commerce.subscription s ON s.customer_account_id = i.customer_account_id WHERE s.id = '{c.Subscription}' AND i.reason = '{reason}' ORDER BY i.issued_at DESC, i.number DESC
        """, r => r.GetGuid(0)))[skip];

    /// <summary>سداد كامل ما بقي، في يوم يختاره الاختبار.</summary>
    private async Task PaidAsync(Client c, DateOnly day)
    {
        foreach (var (id, left) in await host.CoreDb.QueryAsync($"""
            SELECT i.id, i.outstanding FROM commerce.saas_invoice i JOIN commerce.subscription s ON s.customer_account_id = i.customer_account_id WHERE s.id = '{c.Subscription}' AND i.outstanding > 0 AND i.e_invoice_status = 'cleared'
            """, r => (r.GetGuid(0), r.GetDecimal(1))))
        {
            await using var tx = await Core<EduErp.Platform.Data.OpsDataSource>().BeginWithoutTenantAsync(CancellationToken.None);
            Assert.True(await Invoices.PayAsync(tx, id, left, "transfer", "bank", $"TT-{Guid.NewGuid():N}", null, null, null, null, At(day), At(day), CancellationToken.None));
            await tx.CommitAsync(CancellationToken.None);
        }
    }

    // ---------------------------------------------------------------- السعر والعقد

    /// <summary>أمثلة نموذج التسعير المعتمد، رقمًا رقمًا.</summary>
    [Theory]
    [InlineData(150, 6000, 9000)]
    [InlineData(400, 12000, 18000)]
    [InlineData(600, 17500, 26300)]
    [InlineData(1200, 32500, 49100)]
    [InlineData(3000, 70000, 105500)]
    public async Task Quotes_match_the_approved_price_list(int students, decimal essentials, decimal complete)
    {
        var school = await Api.CreateSchoolAsync(live: false);
        foreach (var (plan, net) in new[] { ("sis-essentials", essentials), ("sis-complete", complete) })
        {
            var quote = await OpsAsync(HttpMethod.Post, $"/ops/schools/{school.TenantId}/contract/quote", Terms(students, plan));
            Assert.Equal((net, net * 0.15m, net * 1.15m), (quote.GetProperty("net").GetDecimal(), quote.GetProperty("tax").GetDecimal(), quote.GetProperty("total").GetDecimal()));
        }
    }

    [Fact]
    public async Task Quotes_apply_term_pilot_negotiated_and_setup_and_split_two_installments()
    {
        var school = await Api.CreateSchoolAsync(live: false);
        async Task<JsonElement> Quote(object terms) => await OpsAsync(HttpMethod.Post, $"/ops/schools/{school.TenantId}/contract/quote", terms);
        Assert.Equal(26300m * 0.95m, (await Quote(Terms(600, years: 2))).GetProperty("net").GetDecimal());
        Assert.Equal(26300m * 0.90m, (await Quote(Terms(600, years: 3))).GetProperty("net").GetDecimal());
        Assert.Equal(0, (await Quote(Terms(600, discount: "pilot"))).GetProperty("net").GetDecimal());
        var two = await Quote(Terms(600, installments: 2, setup: true, discount: "negotiated", percent: 12, reason: "عميل مبكر"));
        var nets = two.GetProperty("invoices").EnumerateArray().Select(i => i.GetProperty("net").GetDecimal()).ToList();
        Assert.Equal([11572m + 2500m, 11572m], nets);
        Assert.Equal(two.GetProperty("total").GetDecimal(), two.GetProperty("invoices").EnumerateArray().Sum(i => i.GetProperty("total").GetDecimal()));

        // فوق صلاحية المبيعات: باسم من وافق
        var refused = await OpsAsync(HttpMethod.Post, $"/ops/schools/{school.TenantId}/contract/quote", Terms(600, discount: "negotiated", percent: 20, reason: "عميل كبير"), HttpStatusCode.BadRequest);
        Assert.True(refused.GetProperty("errors").TryGetProperty("approved_by", out _));
        Assert.Equal(21040m, (await Quote(Terms(600, discount: "negotiated", percent: 20, reason: "عميل كبير", approvedBy: "المدير العام"))).GetProperty("net").GetDecimal());
    }

    [Fact]
    public async Task Contract_turns_the_trial_into_a_subscription_with_a_cleared_tax_invoice_the_school_can_open()
    {
        var c = await SchoolAsync();
        await host.CoreDb.ExecuteAsync($"UPDATE commerce.customer_account SET billing_address = '{{}}' WHERE id = (SELECT customer_account_id FROM commerce.subscription WHERE id = '{c.Subscription}')");
        Assert.Equal("billing_details_missing", (await OpsAsync(HttpMethod.Post, $"/ops/schools/{c.Tenant}/contract", Terms(600), HttpStatusCode.Conflict)).GetProperty("code").GetString());
        await OpsAsync(HttpMethod.Put, $"/ops/schools/{c.Tenant}/billing-details", Party("مدارس النور الأهلية", null, "4030099999"));

        var signed = await OpsAsync(HttpMethod.Post, $"/ops/schools/{c.Tenant}/contract", Terms(600), HttpStatusCode.Created);
        Assert.Equal("active", signed.GetProperty("subscription").GetProperty("stage").GetProperty("state").GetString());
        Assert.Equal("already_contracted", (await OpsAsync(HttpMethod.Post, $"/ops/schools/{c.Tenant}/contract", Terms(600), HttpStatusCode.Conflict)).GetProperty("code").GetString());

        // قبل الاعتماد: فريقنا يراها، والمدرسة لا
        Assert.Equal(1, signed.GetProperty("subscription").GetProperty("invoices").GetArrayLength());
        Assert.Equal(0, (await SchoolGetAsync(c)).GetProperty("invoices").GetArrayLength());
        await ClearAsync();
        var bill = Assert.Single((await SchoolGetAsync(c)).GetProperty("invoices").EnumerateArray());
        Assert.Equal((26300m, 3945m, 30245m, "cleared"), (bill.GetProperty("net").GetDecimal(), bill.GetProperty("tax").GetDecimal(), bill.GetProperty("total").GetDecimal(), bill.GetProperty("clearance").GetString()));
        using var pdf = await Flows.GetAsync(Api.Core, $"/subscription/invoices/{bill.GetProperty("id").GetGuid()}/pdf", c.Admin);
        Assert.Equal((HttpStatusCode.OK, "application/pdf"), (pdf.StatusCode, pdf.Content.Headers.ContentType!.MediaType));

        // حدود الخطة وصلت الصلاحيات: 600 طالب و6,000 رسالة
        Assert.Equal(600, await host.CoreDb.ScalarAsync($"SELECT limit_value::bigint FROM commerce.entitlement WHERE tenant_id = '{c.Tenant}' AND feature_code = 'sis.enrolled_students'"));
        Assert.Equal(6000, await host.CoreDb.ScalarAsync($"SELECT limit_value::bigint FROM commerce.entitlement WHERE tenant_id = '{c.Tenant}' AND feature_code = 'sis.sms_messages'"));
    }

    [Fact]
    public async Task A_school_never_sees_or_pays_another_schools_invoice_and_teachers_see_nothing()
    {
        var mine = await SignedAsync(Terms(150));
        var other = await SignedAsync(Terms(400));
        var invoice = await BillAsync(other);
        Assert.Equal(HttpStatusCode.NotFound, (await Flows.GetAsync(Api.Core, $"/subscription/invoices/{invoice}/pdf", mine.Admin)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await Flows.PostAsync(Api.Core, $"/subscription/invoices/{invoice}/card", new { save_card = false }, mine.Admin)).StatusCode);
        await OpsAsync(HttpMethod.Post, $"/ops/schools/{mine.Tenant}/invoices/{invoice}/transfer", new { amount = 100, reference = "TT-100", received_on = Today }, HttpStatusCode.NotFound);
        Assert.Single((await SchoolGetAsync(mine)).GetProperty("invoices").EnumerateArray());

        var teacher = await Api.StaffAsync(mine.Admin, "teacher", kind: "teacher");
        Assert.Equal(HttpStatusCode.Forbidden, (await Flows.GetAsync(Api.Core, "/subscription", teacher)).StatusCode);
        var (_, _, guardian) = await Api.GuardianAsync(mine.School);
        Assert.Equal(HttpStatusCode.Forbidden, (await Flows.GetAsync(Api.Core, "/subscription", guardian)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await Flows.GetAsync(Api.Core, "/ops/subscriptions", mine.Admin)).StatusCode);
    }

    // ---------------------------------------------------------------- الفترة

    [Fact]
    public async Task Second_installment_and_day_45_count_bill_once_and_the_tier_applies()
    {
        var c = await SignedAsync(Terms(600, installments: 2));
        await PaidAsync(c, Today);
        var countDay = Today.AddDays(45);
        await CountedAsync(c, countDay.AddDays(-1), 700);
        await CountedAsync(c, countDay, 640);
        await CountedAsync(c, countDay.AddDays(1), 900); // بعد يوم العد: مجانًا حتى التجديد
        await DayAsync(c, countDay);
        Assert.Single(await BillsAsync(c));
        await DayAsync(c, countDay.AddDays(1));
        await DayAsync(c, countDay.AddDays(2));
        var bills = await BillsAsync(c);
        // 40 طالبًا في الشريحة الثانية من الخطة الكاملة: 38 ر.س
        Assert.Equal([("installment", 13150m, 0m), ("count", 1520m, 1748m)], bills);
        Assert.Equal(640, await host.CoreDb.ScalarAsync($"SELECT limit_value::bigint FROM commerce.entitlement WHERE tenant_id = '{c.Tenant}' AND feature_code = 'sis.enrolled_students'"));
        await PaidAsync(c, countDay.AddDays(3));

        await DayAsync(c, Today.AddMonths(6).AddDays(-31));
        Assert.Equal(2, (await BillsAsync(c)).Count);
        await DayAsync(c, Today.AddMonths(6).AddDays(-30));
        await DayAsync(c, Today.AddMonths(6).AddDays(-29));
        bills = await BillsAsync(c);
        Assert.Equal(3, bills.Count);
        Assert.Equal(("installment", 13150m, 15122.5m), bills[2]);
    }

    [Fact]
    public async Task Fewer_students_refund_nothing_and_a_missing_reading_waits_instead_of_guessing()
    {
        var c = await SignedAsync(Terms(600));
        await PaidAsync(c, Today);
        var countDay = Today.AddDays(45);
        await DayAsync(c, countDay.AddDays(1));
        Assert.Equal(0, await host.CoreDb.ScalarAsync($"SELECT count(*) FROM commerce.billing_step WHERE subscription_id = '{c.Subscription}' AND kind = 'count'"));
        await CountedAsync(c, countDay.AddDays(-2), 520); // تعطلت القراءة يوم العد: آخر قراءة قبله بأسبوع
        await DayAsync(c, countDay.AddDays(4));
        Assert.Single(await BillsAsync(c));
        Assert.Equal(1, await host.CoreDb.ScalarAsync($"SELECT count(*) FROM commerce.billing_step WHERE subscription_id = '{c.Subscription}' AND kind = 'count' AND outcome = 'within_commitment'"));
        Assert.Equal(600, await host.CoreDb.ScalarAsync($"SELECT limit_value::bigint FROM commerce.entitlement WHERE tenant_id = '{c.Tenant}' AND feature_code = 'sis.enrolled_students'"));
    }

    [Fact]
    public async Task Extra_messages_are_billed_at_the_count_and_the_rest_at_settlement()
    {
        var c = await SignedAsync(Terms(150));
        await PaidAsync(c, Today);
        var countDay = Today.AddDays(45);
        await CountedAsync(c, countDay, 150);
        Task Sms(DateOnly day, int count) => host.CoreDb.ExecuteAsync($"""
            INSERT INTO notify.message (tenant_id, channel, template_code, source_product, idempotency_key, payload, locale, recipient_hint, status, sent_at, sms_parts)
            SELECT '{c.Tenant}', 'sms', 'school.message', 'sis', gen_random_uuid(), jsonb_build_object(), 'ar', '***000', 'sent', '{day:yyyy-MM-dd} 10:00+03', 1 FROM generate_series(1, {count})
            """);
        await Sms(Today.AddDays(10), 1700); // المشمول 150 × 10
        await DayAsync(c, countDay.AddDays(1));
        Assert.Equal(24m, (await BillsAsync(c))[1].Net); // 200 × 0.12
        await PaidAsync(c, countDay.AddDays(1));
        await Sms(countDay.AddDays(100), 50);
        await Flows.ReadAsync(await Flows.PutAsync(Api.Core, "/subscription/renewal", new { renew = false }, c.Admin), HttpStatusCode.OK);
        await DayAsync(c, Today.AddYears(1));
        Assert.Equal(6m, (await BillsAsync(c))[2].Net);
        Assert.Equal(3, (await BillsAsync(c)).Count);
    }

    [Fact]
    public async Task Upgrade_is_immediate_and_bills_the_remaining_months()
    {
        var c = await SignedAsync(Terms(600, "sis-essentials", start: Today.AddMonths(-1)));
        await PaidAsync(c, Today);
        var offer = await Flows.ReadAsync(await Flows.GetAsync(Api.Core, "/subscription/upgrade?plan=sis-complete", c.Admin), HttpStatusCode.OK);
        var months = offer.GetProperty("months_left").GetInt32();
        Assert.Equal(11, months);
        Assert.Equal(Math.Round((26300m - 17500m) * 11 / 12, 2), offer.GetProperty("net").GetDecimal());
        var after = await Flows.ReadAsync(await Flows.PostAsync(Api.Core, "/subscription/upgrade", new { plan = "sis-complete" }, c.Admin), HttpStatusCode.OK);
        Assert.Equal("sis-complete", after.GetProperty("plan").GetString());
        Assert.Equal(offer.GetProperty("net").GetDecimal(), (await BillsAsync(c))[1].Net);
        Assert.Equal(HttpStatusCode.Conflict, (await Flows.PostAsync(Api.Core, "/subscription/upgrade", new { plan = "sis-essentials" }, c.Admin)).StatusCode);
    }

    // ---------------------------------------------------------------- التجديد

    [Fact]
    public async Task Renewal_is_offered_invoiced_and_starts_the_next_year_with_the_new_number()
    {
        var c = await SignedAsync(Terms(600));
        await PaidAsync(c, Today);
        await CountedAsync(c, Today.AddDays(45), 600);
        await DayAsync(c, Today.AddDays(46));
        var end = Today.AddYears(1);
        await CountedAsync(c, end.AddDays(-61), 580);
        await DayAsync(c, end.AddDays(-60));
        Assert.Single(await BillsAsync(c));
        await DayAsync(c, end.AddDays(-30));
        await DayAsync(c, end.AddDays(-29));
        var bills = await BillsAsync(c);
        Assert.Equal(("installment", (500 * 45m) + (80 * 38m)), (bills[1].Reason, bills[1].Net)); // 580 طالبًا: انخفض عند التجديد
        await PaidAsync(c, end.AddDays(-3));
        await DayAsync(c, end);
        await DayAsync(c, end.AddDays(1));
        Assert.Equal("active:contract", await StateAsync(c));
        Assert.Equal(580, await host.CoreDb.ScalarAsync($"SELECT committed_quantity::bigint FROM commerce.subscription WHERE id = '{c.Subscription}' AND current_period_start = '{end:yyyy-MM-dd}'"));
        Assert.Equal(2, (await BillsAsync(c)).Count);
    }

    [Fact]
    public async Task Stopping_or_changing_an_issued_renewal_credits_it_in_full_and_reissues()
    {
        var c = await SignedAsync(Terms(600));
        await PaidAsync(c, Today);
        var end = Today.AddYears(1);
        await DayAsync(c, end.AddDays(-30));
        Assert.Equal(2, (await BillsAsync(c)).Count);
        await Flows.ReadAsync(await Flows.PutAsync(Api.Core, "/subscription/renewal", new { renew = true, plan = "sis-essentials", students = 400 }, c.Admin), HttpStatusCode.OK);
        await DayAsync(c, end.AddDays(-29));
        var bills = await BillsAsync(c);
        Assert.Equal(3, bills.Count);
        Assert.Contains(("installment", 12000m, 13800m), bills);
        Assert.Contains(("installment", 26300m, 0m), bills.Skip(1)); // ألغاها إشعار دائن
        await Flows.ReadAsync(await Flows.PutAsync(Api.Core, "/subscription/renewal", new { renew = false }, c.Admin), HttpStatusCode.OK);
        await DayAsync(c, end.AddDays(-20));
        Assert.All(await BillsAsync(c), b => Assert.Equal(0, b.Left));
        Assert.Equal(2, await host.CoreDb.ScalarAsync($"SELECT count(*) FROM commerce.credit_note n JOIN commerce.saas_invoice i ON i.id = n.invoice_id JOIN commerce.subscription s ON s.customer_account_id = i.customer_account_id WHERE s.id = '{c.Subscription}' AND n.e_invoice_status = 'cleared'"));
        await DayAsync(c, end);
        Assert.Equal("read_only:ended", await StateAsync(c));
    }

    // ---------------------------------------------------------------- المراحل

    [Fact]
    public async Task Late_school_goes_through_grace_read_only_and_suspension_and_returns_the_moment_it_pays()
    {
        var c = await SignedAsync(Terms(150));
        var due = Today.AddDays(15);
        await DayAsync(c, due);
        Assert.Equal("active:contract", await StateAsync(c));
        await DayAsync(c, due.AddDays(1));
        Assert.Equal("grace:unpaid", await StateAsync(c));
        await DayAsync(c, due.AddDays(30));
        Assert.Equal("grace:unpaid", await StateAsync(c));
        await DayAsync(c, due.AddDays(31));
        Assert.Equal("read_only:unpaid", await StateAsync(c));
        Assert.Equal(1, await host.CoreDb.ScalarAsync($"SELECT count(DISTINCT lifecycle_state) FROM commerce.entitlement WHERE tenant_id = '{c.Tenant}' AND lifecycle_state = 'read_only'"));
        await DayAsync(c, due.AddDays(91));
        Assert.Equal("suspended:unpaid", await StateAsync(c));

        // المالك يصل إلى اشتراكه وهو معلَّق، ويدفع بالبطاقة، ويعود في الحال
        var stage = (await SchoolGetAsync(c)).GetProperty("stage");
        Assert.Equal("suspended", stage.GetProperty("state").GetString());
        Assert.Equal("suspended", (await Flows.ReadAsync(await Flows.GetAsync(Api.Core, "/auth/me", c.Admin), HttpStatusCode.OK)).GetProperty("subscription_state").GetString());
        var (_, _, guardian) = await Api.GuardianAsync(c.School);
        Assert.Equal(JsonValueKind.Null, (await Flows.ReadAsync(await Flows.GetAsync(Api.Core, "/auth/me", guardian), HttpStatusCode.OK)).GetProperty("subscription_state").ValueKind);
        await PayByCardAsync(c, await BillAsync(c), save: false);
        Assert.Equal("active:contract", await StateAsync(c));
        Assert.Equal(0, await host.CoreDb.ScalarAsync($"SELECT count(*) FROM commerce.entitlement WHERE tenant_id = '{c.Tenant}' AND lifecycle_state <> 'active'"));
        await DayAsync(c, due.AddDays(92));
        Assert.Equal("active:contract", await StateAsync(c));
    }

    [Fact]
    public async Task A_hold_with_a_reason_stops_the_next_stage_until_its_date()
    {
        var c = await SignedAsync(Terms(150));
        var due = Today.AddDays(15);
        await OpsAsync(HttpMethod.Put, $"/ops/schools/{c.Tenant}/subscription/hold", new { until = due.AddDays(10), reason = "تحويل بنكي في الطريق" });
        await DayAsync(c, due.AddDays(10));
        Assert.Equal("active:contract", await StateAsync(c));
        await DayAsync(c, due.AddDays(11));
        Assert.Equal("grace:unpaid", await StateAsync(c));
        await OpsAsync(HttpMethod.Put, $"/ops/schools/{c.Tenant}/subscription/hold", new { until = Today.AddDays(120), reason = "طويلة جدًا" }, HttpStatusCode.BadRequest);
    }

    [Fact]
    public async Task Ended_school_is_kept_for_the_whole_retention_and_nothing_is_billed_after_it_stops()
    {
        var c = await SignedAsync(Terms(150));
        await PaidAsync(c, Today);
        await Flows.ReadAsync(await Flows.PutAsync(Api.Core, "/subscription/renewal", new { renew = false }, c.Admin), HttpStatusCode.OK);
        var end = Today.AddYears(1);
        var seen = new List<string>();
        foreach (var day in new[] { -60, -30, 0, 60, 120, 299, 301 })
        {
            await DayAsync(c, end.AddDays(day));
            seen.Add(await StateAsync(c));
        }

        Assert.Equal(["active:contract", "active:contract", "read_only:ended", "suspended:ended", "cancelled:ended", "cancelled:ended", "cancelled:ended"], seen);
        Assert.Single(await BillsAsync(c));

        // تعود بعقد جديد وبياناتها كما هي
        await OpsAsync(HttpMethod.Post, $"/ops/schools/{c.Tenant}/contract", Terms(150, start: Today.AddYears(1)), HttpStatusCode.Created);
        Assert.Equal("active:contract", await StateAsync(c));
    }

    // ---------------------------------------------------------------- التحصيل

    [GeneratedRegex(@"nonce=""[0-9A-F]{32}"">Moyasar\.init\((?<init>\{.*?\})\);</script>")]
    private static partial Regex Form();

    /// <summary>من زر الدفع حتى العودة، كما يفعل المتصفح.</summary>
    private async Task PayByCardAsync(Client c, Guid invoice, bool save, string outcome = "paid")
    {
        var url = (await Flows.ReadAsync(await Flows.PostAsync(Api.Core, $"/subscription/invoices/{invoice}/card", new { save_card = save }, c.Admin), HttpStatusCode.OK)).GetProperty("url").GetString()!;
        await PayPageAsync(host, url, save, outcome);
    }

    internal static async Task PayPageAsync(ApiHost host, string url, bool save, string outcome = "paid")
    {
        using var browser = host.Core.CreateClient(new() { AllowAutoRedirect = false });
        var init = JsonDocument.Parse(Form().Match(await browser.GetStringAsync(url)).Groups["init"].Value).RootElement;
        using var created = await browser.PostAsJsonAsync("/dev/moyasar/form/payments", new
        {
            publishable_api_key = init.GetProperty("publishable_api_key").GetString(),
            amount = init.GetProperty("amount").GetInt64(),
            currency = "SAR",
            description = "x",
            callback_url = init.GetProperty("callback_url").GetString(),
            save_card = save,
            number = "4111111111111111",
            metadata = init.GetProperty("metadata"),
        });
        var payment = JsonDocument.Parse(await created.Content.ReadAsStringAsync()).RootElement;
        using var answer = await browser.PostAsync($"/dev/moyasar/3ds/{payment.GetProperty("id").GetString()}", new FormUrlEncodedContent([new("outcome", outcome)]));
        Assert.True(answer.Headers.Location is not null, $"{answer.StatusCode} {payment}");
        using var back = await browser.GetAsync(answer.Headers.Location);
        Assert.EndsWith($"payment={outcome}", back.Headers.Location!.ToString(), StringComparison.Ordinal);
        using var again = await browser.GetAsync(answer.Headers.Location); // تحديث الصفحة لا يسجل الدفعة مرتين
        Assert.Equal(HttpStatusCode.Redirect, again.StatusCode);
    }

    [Fact]
    public async Task Saved_card_is_charged_on_the_due_day_and_a_decline_is_told_and_retried_not_repeated()
    {
        var c = await SignedAsync(Terms(600, installments: 2));
        await PayByCardAsync(c, await BillAsync(c), save: false, outcome: "failed");
        Assert.Equal(15122.5m, (await BillsAsync(c))[0].Left);
        await PayByCardAsync(c, await BillAsync(c), save: true);
        var card = (await SchoolGetAsync(c)).GetProperty("card");
        Assert.Equal(("visa", "1111"), (card.GetProperty("brand").GetString(), card.GetProperty("last_four").GetString()));

        var middle = Today.AddMonths(6);
        await DayAsync(c, middle.AddDays(-30));
        var collection = Core<Collection>();
        await collection.ChargeDueAsync(At(middle.AddDays(-1)), CancellationToken.None);
        Assert.Equal(15122.5m, (await BillsAsync(c))[1].Left);
        Core<TestGateway>().Decline("1111", true);
        try
        {
            await collection.ChargeDueAsync(At(middle), CancellationToken.None);
            await collection.ChargeDueAsync(At(middle, 15), CancellationToken.None);
            await collection.ChargeDueAsync(At(middle.AddDays(1)), CancellationToken.None);
        }
        finally
        {
            Core<TestGateway>().Decline("1111", false);
        }

        var bill = await BillAsync(c);
        Assert.Equal(1, await host.CoreDb.ScalarAsync($"SELECT count(*) FROM commerce.saas_checkout WHERE invoice_id = '{bill}' AND kind = 'saved_card'"));
        Assert.Equal(1, await host.CoreDb.ScalarAsync($"SELECT count(*) FROM commerce.collection_step WHERE invoice_id = '{bill}' AND template = 'billing.charge_failed'"));
        await collection.ChargeDueAsync(At(middle.AddDays(3)), CancellationToken.None);
        await collection.ChargeDueAsync(At(middle.AddDays(3), 15), CancellationToken.None);
        Assert.Equal(0m, (await BillsAsync(c))[1].Left);
        Assert.Equal(1, await host.CoreDb.ScalarAsync($"SELECT count(*) FROM commerce.saas_payment WHERE invoice_id = '{bill}'"));

        Assert.Equal(HttpStatusCode.NoContent, (await Flows.DeleteAsync(Api.Core, "/subscription/card", c.Admin)).StatusCode);
        Assert.Equal(JsonValueKind.Null, (await SchoolGetAsync(c)).GetProperty("card").ValueKind);
        Assert.Equal(0, await host.CoreDb.ScalarAsync($"SELECT count(*) FROM commerce.payment_method m JOIN commerce.subscription s ON s.customer_account_id = m.customer_account_id WHERE s.id = '{c.Subscription}' AND m.gateway_token IS NOT NULL"));
    }

    [Fact]
    public async Task Sadad_number_is_issued_and_its_payment_is_found_even_when_the_notice_is_lost()
    {
        var c = await SignedAsync(Terms(150));
        var collection = Core<Collection>();
        await collection.IssueNumbersAsync(DateTimeOffset.UtcNow, CancellationToken.None);
        await collection.IssueNumbersAsync(DateTimeOffset.UtcNow, CancellationToken.None);
        var number = (await SchoolGetAsync(c)).GetProperty("invoices")[0].GetProperty("sadad").GetProperty("number").GetString()!;
        Assert.Equal(1, await host.CoreDb.ScalarAsync($"SELECT count(*) FROM commerce.saas_checkout WHERE invoice_id = '{await BillAsync(c)}'"));
        Core<TestGateway>().PaySilently(number);
        Assert.Equal(1, await collection.SweepAsync(DateTimeOffset.UtcNow, CancellationToken.None));
        await collection.SweepAsync(DateTimeOffset.UtcNow, CancellationToken.None);
        var bill = (await SchoolGetAsync(c)).GetProperty("invoices")[0];
        Assert.Equal(("paid", 10350m, 1), (bill.GetProperty("status").GetString(), bill.GetProperty("paid").GetDecimal(), bill.GetProperty("payments").GetArrayLength()));
    }

    [Fact]
    public async Task A_payment_at_the_bank_reaches_us_by_the_gateways_notice()
    {
        var c = await SignedAsync(Terms(150));
        var collection = Core<Collection>();
        await collection.IssueNumbersAsync(DateTimeOffset.UtcNow, CancellationToken.None);
        for (var i = 0; i < 40 && !await HookedAsync(); i++)
        {
            await collection.RegisterHookAsync(DateTimeOffset.UtcNow, CancellationToken.None);
            await Task.Delay(50);
        }

        Assert.True(await HookedAsync());
        Assert.Equal(0, await collection.RegisterHookAsync(DateTimeOffset.UtcNow.AddDays(1), CancellationToken.None)); // مسجل ومفعّل: لا يُسجل ثانيًا

        // رمز من غير البوابة: لا يفعّل شيئًا، ولا يُطلب أن يُعاد
        using var forged = await Api.Core.PostAsJsonAsync("/billing/gateway", new { type = "webhook_verification", data = new { webhook_id = "x", verification_code = "y" } });
        Assert.Equal(HttpStatusCode.OK, forged.StatusCode);

        var number = (await SchoolGetAsync(c)).GetProperty("invoices")[0].GetProperty("sadad").GetProperty("number").GetString()!;
        using var bank = await Api.Core.PostAsync("/dev/moyasar/bank", new FormUrlEncodedContent([new("number", number)]));
        Assert.True(bank.IsSuccessStatusCode);
        Assert.Equal("paid", (await SchoolGetAsync(c)).GetProperty("invoices")[0].GetProperty("status").GetString()); // بلا كشف دوري

        async Task<bool> HookedAsync()
        {
            using var request = new HttpRequestMessage(HttpMethod.Get, "/dev/moyasar/v1/webhooks") { Headers = { Authorization = new("Basic", Convert.ToBase64String("sk_test_platform:"u8)) } };
            using var response = await Api.Core.SendAsync(request);
            return (await response.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("webhooks") is { } hooks && hooks.GetArrayLength() == 1 && hooks[0].GetProperty("verified").GetBoolean();
        }
    }

    [Fact]
    public async Task Transfers_credits_and_refunds_keep_the_invoice_balanced_and_refuse_repeats()
    {
        var c = await SignedAsync(Terms(150));
        var bill = await BillAsync(c);
        string Url(string action) => $"/ops/schools/{c.Tenant}/invoices/{bill}/{action}";
        var reference = "TT-" + Guid.NewGuid().ToString("N")[..12];
        await OpsAsync(HttpMethod.Post, Url("transfer"), new { amount = 10000, reference, received_on = Today });
        Assert.Equal("duplicate_reference", (await OpsAsync(HttpMethod.Post, Url("transfer"), new { amount = 100, reference, received_on = Today }, HttpStatusCode.Conflict)).GetProperty("code").GetString());
        Assert.Equal("exceeds_outstanding", (await OpsAsync(HttpMethod.Post, Url("transfer"), new { amount = 351, reference = reference + "b", received_on = Today }, HttpStatusCode.Conflict)).GetProperty("code").GetString());
        await OpsAsync(HttpMethod.Post, Url("credit"), new { amount = 1000, reason = "تعديل متفق عليه" });
        await ClearAsync();
        var view = (await OpsAsync(HttpMethod.Get, $"/ops/schools/{c.Tenant}/subscription")).GetProperty("subscription").GetProperty("invoices")[0];
        Assert.Equal((0m, 800m), (view.GetProperty("outstanding").GetDecimal(), view.GetProperty("refundable").GetDecimal()));
        var note = view.GetProperty("credit_notes")[0];
        Assert.Equal((1150m, "cleared"), (note.GetProperty("total").GetDecimal(), note.GetProperty("clearance").GetString()));
        using (var pdf = await Flows.GetAsync(Api.Core, $"/subscription/invoices/{bill}/pdf?note={note.GetProperty("id").GetGuid()}", c.Admin))
        {
            Assert.Equal(HttpStatusCode.OK, pdf.StatusCode);
        }

        Assert.Equal("exceeds_refundable", (await OpsAsync(HttpMethod.Post, Url("refund"), new { amount = 801, reference = "RF-1", transferred_on = Today }, HttpStatusCode.Conflict)).GetProperty("code").GetString());
        var refund = "RF-" + Guid.NewGuid().ToString("N")[..12];
        await OpsAsync(HttpMethod.Post, Url("refund"), new { amount = 800, reference = refund, transferred_on = Today });
        await OpsAsync(HttpMethod.Post, Url("refund"), new { amount = 800, reference = refund, transferred_on = Today }, HttpStatusCode.Conflict);
        view = (await OpsAsync(HttpMethod.Get, $"/ops/schools/{c.Tenant}/subscription")).GetProperty("subscription").GetProperty("invoices")[0];
        Assert.Equal((0m, 0m), (view.GetProperty("outstanding").GetDecimal(), view.GetProperty("refundable").GetDecimal()));
    }

    /// <summary>فاتورة بخصم وتجهيز وإشعارها، كما وقّعتها الخدمة: تمران بأداة الهيئة الرسمية (scripts/einvoice-check.sh).</summary>
    [Fact]
    public async Task Our_documents_are_standard_chained_and_ready_for_the_official_validator()
    {
        var c = await SignedAsync(Terms(1200, installments: 2, setup: true, discount: "negotiated", percent: 12.5m, reason: "عميل مبكر"));
        await OpsAsync(HttpMethod.Post, $"/ops/schools/{c.Tenant}/invoices/{await BillAsync(c)}/credit", new { amount = 1234.56m, reason = "إلغاء جزء من التجهيز" });
        await ClearAsync();
        var documents = await host.CoreDb.QueryAsync($"""
            SELECT d.icv, d.hash, d.previous_hash, d.credit_note_id IS NOT NULL, d.xml, d.cleared_xml IS NOT NULL FROM commerce.e_document d WHERE d.invoice_id = '{await BillAsync(c)}' ORDER BY d.icv
            """, r => (Icv: r.GetInt64(0), Hash: r.GetString(1), Previous: r.GetString(2), Note: r.GetBoolean(3), Xml: System.Text.Encoding.UTF8.GetString(r.GetFieldValue<byte[]>(4)), Cleared: r.GetBoolean(5)));
        Assert.Equal([false, true], documents.Select(d => d.Note));
        Assert.All(documents, d => Assert.True(d.Cleared));
        Assert.Equal(documents[0].Hash, documents[1].Previous);
        Assert.All(documents, d => Assert.Equal(d.Hash, ZatcaSigner.InvoiceHash(ZatcaSigner.Load(d.Xml))));
        Assert.Contains("name=\"0100000\">388<", documents[0].Xml, StringComparison.Ordinal);
        Assert.Contains("name=\"0100000\">381<", documents[1].Xml, StringComparison.Ordinal);

        var output = Path.Combine(EInvoiceTests.RepoRoot(), "artifacts", "einvoice", "saas");
        Directory.CreateDirectory(output);
        foreach (var d in documents)
        {
            await File.WriteAllTextAsync(Path.Combine(output, d.Note ? "02-credit-note.xml" : "01-invoice.xml"), d.Xml);
        }

        var note = await host.CoreDb.QueryAsync($"SELECT n.id FROM commerce.credit_note n WHERE n.invoice_id = '{await BillAsync(c)}'", r => r.GetGuid(0));
        foreach (var (name, query) in new[] { ("invoice", ""), ("credit-note", $"?note={note.Single()}") })
        {
            using var pdf = await Flows.GetAsync(Api.Core, $"/subscription/invoices/{await BillAsync(c)}/pdf{query}", c.Admin);
            await File.WriteAllBytesAsync(Path.Combine(output, $"{name}.pdf"), await pdf.Content.ReadAsByteArrayAsync());
        }

        await File.WriteAllTextAsync(Path.Combine(output, "pih.txt"), documents[0].Previous);
        var certificate = Regex.Match(documents[0].Xml, "<ds:X509Certificate>(?<c>[^<]+)<").Groups["c"].Value;
        await File.WriteAllTextAsync(Path.Combine(output, "test-certificate.pem"), new string(System.Security.Cryptography.PemEncoding.Write("CERTIFICATE", Convert.FromBase64String(certificate))));
    }

    [Fact]
    public async Task A_message_that_fails_is_tried_again_later_and_never_sent_twice()
    {
        var c = await SignedAsync(Terms(150));
        var template = $"billing.late_{c.Tenant:N}"; // نصه لم يصل بعد: تفشل كما يفشل انقطاع عابر
        await host.CoreDb.ExecuteAsync($"INSERT INTO commerce.collection_step (subscription_id, step, template, day, outcome, params) SELECT subscription_id, 'reminder', '{template}', current_date, 'queued', '{{}}' FROM commerce.subscription_coverage WHERE tenant_id = '{c.Tenant}'");
        Task<string> StepAsync() => One($"SELECT outcome || ' ' || attempts || ' ' || (try_after > now()) FROM commerce.collection_step WHERE template = '{template}'");
        async Task<string> One(string sql) => (await host.CoreDb.QueryAsync(sql, r => r.GetString(0))).Single();
        Task SendAsync() => Core<Notices>().SendAsync(CancellationToken.None);
        Task DueAsync(string more = "") => host.CoreDb.ExecuteAsync($"UPDATE commerce.collection_step SET try_after = now() - interval '1 second'{more} WHERE template = '{template}'");
        Task<string> SentAsync() => One($"SELECT coalesce(string_agg(channel::text, ',' ORDER BY channel::text), '') FROM notify.message WHERE template_code = '{template}'");

        await SendAsync();
        Assert.Equal("queued 1 true", await StepAsync());
        await SendAsync(); // قبل موعدها لا تُعاد
        Assert.Equal("queued 1 true", await StepAsync());

        // وصل نص صندوقه وحده: يصله التنبيه، ويفشل البريد، فتعود الخطوة من غير أن يتكرر التنبيه
        Task WriteAsync(string channel) => host.CoreDb.ExecuteAsync($"INSERT INTO notify.template (tenant_id, code, channel, locale, subject, body) VALUES ('{c.Tenant}', '{template}', '{channel}', 'ar', 'عنوان', 'نص')");
        await WriteAsync("in_app");
        await DueAsync();
        await SendAsync();
        Assert.Equal(("queued 2 true", "in_app"), (await StepAsync(), await SentAsync()));
        await WriteAsync("email");
        await DueAsync(", outcome = 'sending'"); // توقفت الخدمة وهي ترسلها، وانتهت مهلتها
        await SendAsync();
        Assert.Equal(("sent", "email,in_app"), ((await StepAsync()).Split(' ')[0], await SentAsync()));

        // ولا تعود بلا نهاية
        await host.CoreDb.ExecuteAsync($"DELETE FROM notify.message WHERE template_code = '{template}'; DELETE FROM notify.template WHERE code = '{template}'");
        await DueAsync($", outcome = 'queued', attempts = {Notices.MaxAttempts - 1}");
        await SendAsync();
        Assert.StartsWith($"failed {Notices.MaxAttempts}", await StepAsync(), StringComparison.Ordinal);
    }

    [Fact]
    public async Task Every_subscription_message_has_its_text_on_every_channel_it_goes_out_on()
    {
        var written = (await host.CoreDb.QueryAsync("SELECT code || ' ' || channel || ' ' || locale FROM notify.template WHERE tenant_id IS NULL AND code LIKE 'billing.%'", r => r.GetString(0))).ToHashSet();
        var codes = written.Select(w => w.Split(' ')[0]).Distinct().ToList();
        Assert.Contains("billing.deleting", codes);
        Assert.Empty(codes.SelectMany(code => Notices.ChannelsOf(code).SelectMany(channel => new[] { $"{code} {channel} ar", $"{code} {channel} en" })).Except(written));
    }

    [Fact]
    public async Task Owners_are_told_in_their_language_and_guardians_and_teachers_never()
    {
        var c = await SignedAsync(Terms(150));
        var teacher = (await Api.InvitedStaffAsync(c.Admin, "teacher", kind: "teacher")).Email;
        await DayAsync(c, Today.AddDays(16));
        await Core<Notices>().SendAsync(CancellationToken.None);
        var told = await host.CoreDb.QueryAsync($"SELECT DISTINCT template_code FROM notify.message WHERE tenant_id = '{c.Tenant}' AND template_code LIKE 'billing.%' ORDER BY 1", r => r.GetString(0));
        Assert.Equal(["billing.invoice", "billing.overdue"], told);
        Assert.NotNull(NotificationsModule.LastMessageTo(host.Core.Services, c.AdminEmail, "amount"));
        Assert.Null(NotificationsModule.LastMessageTo(host.Core.Services, teacher, "amount"));
        Assert.Equal(1, await host.CoreDb.ScalarAsync($"SELECT count(DISTINCT recipient_person_id) FROM notify.message WHERE tenant_id = '{c.Tenant}' AND template_code LIKE 'billing.%' AND channel = 'email'"));
    }
}
