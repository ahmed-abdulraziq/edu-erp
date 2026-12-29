using System.Net;
using EduErp.Core.Commerce.Billing;
using EduErp.Platform;
using EduErp.Platform.Data;

namespace EduErp.Api.Tests;

/// <summary>عقد المجموعة: السعر على المجموع، وحصة كل مدرسة، ومن تنضم أثناء السنة ومن تغادر.</summary>
public sealed partial class BillingTests
{
    /// <summary>أسعار الخطة الكاملة من نموذج التسعير، محسوبة هنا وحدها.</summary>
    private static decimal Complete(decimal n) => Math.Max(Math.Min(n, 500) * 45 + Math.Clamp(n - 500, 0, 1000) * 38 + Math.Max(n - 1500, 0) * 30, 9000);

    private async Task<Client> GroupAsync(params School[] schools)
    {
        await SellerAsync();
        var group = await Api.CreateGroupAsync();
        var (email, admin) = await Api.GroupAdminAsync(group);
        foreach (var school in schools)
        {
            await Api.LinkAsync(group, school);
        }

        return new Client(new School(group, default, default, ""), admin, email, default);
    }

    private static object GroupTerms(string plan, params (School School, int Students)[] schools) => new
    {
        plan,
        schools = schools.Select(s => new { tenant_id = s.School.TenantId, students = s.Students, assisted_setup = false }).ToArray(),
        starts_on = Today,
        term_years = 1,
        installments = 1,
        document_ref = "عقد المجموعة 1",
    };

    private async Task<Client> SignedGroupAsync(string plan, params (School School, int Students)[] schools)
    {
        var g = await GroupAsync([.. schools.Select(s => s.School)]);
        await OpsAsync(HttpMethod.Put, $"/ops/groups/{g.Tenant}/billing-details", Party("شركة مجموعة المدارس", "399999999900003", "1010012345"));
        var page = await OpsAsync(HttpMethod.Post, $"/ops/groups/{g.Tenant}/contract", GroupTerms(plan, schools), HttpStatusCode.Created);
        await ClearAsync();
        return g with { Subscription = page.GetProperty("subscription").GetProperty("id").GetGuid() };
    }

    private Task<List<(string School, decimal Net)>> SharesAsync(Client g, string reason) => host.CoreDb.QueryAsync($"""
        SELECT l.tenant_id::text, sum(l.amount) FROM commerce.saas_invoice_line l JOIN commerce.saas_invoice i ON i.id = l.invoice_id
        WHERE l.subscription_id = '{g.Subscription}' AND i.reason = '{reason}' AND NOT l.voided GROUP BY 1 ORDER BY 2 DESC
        """, r => (r.GetString(0), r.GetDecimal(1)));

    private async Task<string> CodeAsync(HttpMethod method, string url, object body, HttpStatusCode status = HttpStatusCode.Conflict) => (await OpsAsync(method, url, body, status)).GetProperty("code").GetString()!;

    private Task<List<string>> EntitledAsync(School school) =>
        host.CoreDb.QueryAsync($"SELECT DISTINCT lifecycle_state::text || ':' || (SELECT plan.code FROM commerce.subscription s JOIN commerce.plan ON plan.id = s.plan_id WHERE s.id = e.subscription_id) FROM commerce.entitlement e WHERE tenant_id = '{school.TenantId}'", r => r.GetString(0));

    /// <summary>مثال نموذج التسعير المعتمد (القسم 2.4)، رقمًا رقمًا.</summary>
    [Fact]
    public async Task A_group_is_priced_on_all_its_students_and_every_school_sees_only_its_own()
    {
        var (a, b, c, own) = (await Api.CreateSchoolAsync(live: false), await Api.CreateSchoolAsync(live: false), await Api.CreateSchoolAsync(null), await Api.CreateSchoolAsync("sis-essentials"));
        var (_, admin) = await Api.SchoolAdminAsync(a);
        var g = await GroupAsync(a, b, c, own);
        var terms = GroupTerms("sis-essentials", (a, 600), (b, 900), (c, 500));
        var url = $"/ops/groups/{g.Tenant}/contract";

        var quote = await OpsAsync(HttpMethod.Post, $"{url}/quote", terms);
        Assert.Equal((50000m, 57500m, 57500m), (quote.GetProperty("quote").GetProperty("net").GetDecimal(), quote.GetProperty("quote").GetProperty("total").GetDecimal(), quote.GetProperty("alone_total").GetDecimal()));
        Assert.Equal([(15000m, 17500m), (22500m, 25000m), (12500m, 15000m)], quote.GetProperty("schools").EnumerateArray().Select(s => (s.GetProperty("share").GetDecimal(), s.GetProperty("alone").GetDecimal())));

        // المدرسة ذات العقد القائم لا تدخل في المجموع، وغير المرتبطة لا تُضم
        Assert.Equal("billing_details_missing", await CodeAsync(HttpMethod.Post, url, terms));
        await OpsAsync(HttpMethod.Put, $"/ops/groups/{g.Tenant}/billing-details", Party("شركة مجموعة المدارس", "399999999900003", "1010012345"));
        Assert.Equal("school_has_contract", await CodeAsync(HttpMethod.Post, url, GroupTerms("sis-essentials", (a, 600), (own, 300))));
        Assert.Equal("school_not_linked", await CodeAsync(HttpMethod.Post, url, GroupTerms("sis-essentials", (await Api.CreateSchoolAsync(null), 100))));
        await OpsAsync(HttpMethod.Post, url, GroupTerms("sis-essentials", (a, 600), (a, 600)), HttpStatusCode.BadRequest);

        var page = await OpsAsync(HttpMethod.Post, url, terms, HttpStatusCode.Created);
        g = g with { Subscription = page.GetProperty("subscription").GetProperty("id").GetGuid() };
        Assert.Equal(["covered", "covered", "covered", "own_contract"], page.GetProperty("schools").EnumerateArray().Select(s => s.GetProperty("status").GetString()).Order(StringComparer.Ordinal));
        Assert.Equal([(b.TenantId.ToString(), 22500m), (a.TenantId.ToString(), 15000m), (c.TenantId.ToString(), 12500m)], await SharesAsync(g, "installment"));
        Assert.Equal("already_contracted", await CodeAsync(HttpMethod.Post, url, terms));
        await ClearAsync();

        // المجموعة ترى فاتورة واحدة بسطر لكل مدرسة باسمها، وحصة كل مدرسة وما كانت تدفعه وحدها
        var view = await SchoolGetAsync(g);
        var bill = view.GetProperty("invoices").EnumerateArray().Single();
        Assert.Equal(57500m, bill.GetProperty("total").GetDecimal());
        Assert.Equal(3, bill.GetProperty("lines").GetArrayLength());
        Assert.All(bill.GetProperty("lines").EnumerateArray(), l => Assert.StartsWith("مدرسة الاختبار: اشتراك الخطة", l.GetProperty("description").GetProperty("ar").GetString(), StringComparison.Ordinal));
        Assert.Equal([(15000m, 17500m), (22500m, 25000m), (12500m, 15000m)], view.GetProperty("schools").EnumerateArray().OrderBy(s => new[] { a, b, c }.ToList().FindIndex(x => x.TenantId == s.GetProperty("tenant_id").GetGuid()))
            .Select(s => (s.GetProperty("share").GetDecimal(), s.GetProperty("alone").GetDecimal())));
        Assert.Equal(HttpStatusCode.OK, (await Flows.GetAsync(Api.Core, $"/subscription/invoices/{bill.GetProperty("id").GetGuid()}/pdf", g.Admin)).StatusCode);

        // والمدرسة ترى أنها مغطاة: خطتها وعددها، بلا مبلغ ولا أخوات، ولا تغيّر شيئًا
        var covered = await Flows.ReadAsync(await Flows.GetAsync(Api.Core, "/subscription", admin), HttpStatusCode.OK);
        Assert.Equal(("مجموعة الاختبار", 600m, "active"), (covered.GetProperty("covered_by").GetProperty("name").GetProperty("ar").GetString(), covered.GetProperty("students").GetDecimal(), covered.GetProperty("stage").GetProperty("state").GetString()));
        Assert.Equal((0, 0), (covered.GetProperty("schools").GetArrayLength(), covered.GetProperty("invoices").GetArrayLength()));
        Assert.Equal(HttpStatusCode.NotFound, (await Flows.GetAsync(Api.Core, $"/subscription/invoices/{bill.GetProperty("id").GetGuid()}/pdf", admin)).StatusCode);
        Assert.Equal("covered_by_group", (await Flows.ReadAsync(await Flows.PostAsync(Api.Core, "/subscription/upgrade", new { plan = "sis-complete" }, admin), HttpStatusCode.Conflict)).GetProperty("code").GetString());
        Assert.Equal("covered_by_group", (await Flows.ReadAsync(await Flows.PutAsync(Api.Core, "/subscription/renewal", new { renew = false }, admin), HttpStatusCode.Conflict)).GetProperty("code").GetString());
        Assert.Equal("group", (await Flows.ReadAsync(await Flows.GetAsync(Api.Core, "/subscription/order", admin), HttpStatusCode.OK)).GetProperty("obstacle").GetString());
        Assert.Equal("covered_by_group", await CodeAsync(HttpMethod.Post, $"/ops/schools/{a.TenantId}/contract", Terms(100)));

        // كل مدرسة تعمل من الآن، والتي لها عقدها كما كانت
        foreach (var school in new[] { a, b, c, own })
        {
            Assert.Equal(["active:sis-essentials"], await EntitledAsync(school));
        }

        await using var tx = await TenantDataSource.Create(host.CoreDb.AppConnection).BeginAsync(new TenantId(a.TenantId));
        Assert.Empty(await tx.Command("SELECT 1 FROM commerce.saas_invoice").ListAsync(_ => true, CancellationToken.None));
        var row = (await OpsAsync(HttpMethod.Get, "/ops/subscriptions")).EnumerateArray().Where(r => new[] { g.Tenant, a.TenantId, b.TenantId, c.TenantId }.Contains(r.GetProperty("tenant_id").GetGuid())).Single();
        Assert.Equal((g.Tenant, 3, 2000m), (row.GetProperty("tenant_id").GetGuid(), row.GetProperty("schools").GetInt32(), row.GetProperty("students").GetDecimal()));
    }

    [Fact]
    public async Task A_school_joins_during_the_year_another_leaves_and_the_renewal_follows()
    {
        var (a, b, c) = (await Api.CreateSchoolAsync(live: false), await Api.CreateSchoolAsync(live: false), await Api.CreateSchoolAsync(live: false));
        var g = await SignedGroupAsync("sis-complete", (a, 600), (b, 900));
        Client Of(School s) => g with { School = s };
        await PaidAsync(g, Today);
        Assert.Equal([("installment", Complete(1500), 0m)], await BillsAsync(g));

        // العد على المجموع: نقصت مدرسة وزادت أختها، ومن زاد يدفع
        var day = Today.AddDays(45);
        await CountedAsync(Of(a), day, 650);
        await CountedAsync(Of(b), day, 880);
        await DayAsync(g, day.AddDays(1));
        Assert.Equal([(a.TenantId.ToString(), Complete(1530) - Complete(1500))], await SharesAsync(g, "count"));
        await PaidAsync(g, day.AddDays(1));

        // تنضم الثالثة في الشهر الرابع: فرق السعر على المجموع الجديد عن تسعة أشهر
        await Api.LinkAsync(g.Tenant, c);
        var joined = Today.AddMonths(3);
        var join = Pricing.Round((Complete(2030) - Complete(1530)) * 9 / 12);
        await using (var tx = await Core<OpsDataSource>().BeginAsync(new TenantId(g.Tenant), CancellationToken.None))
        {
            var offer = await GroupContracts.JoinOfferAsync(tx, new Covered(c.TenantId, 500), At(joined), CancellationToken.None);
            Assert.Equal((1530m, 2030m, 9, join), (offer.TotalBefore, offer.TotalAfter, offer.MonthsLeft, offer.Net));
            await GroupContracts.JoinAsync(tx, new Covered(c.TenantId, 500), null, At(joined), CancellationToken.None);
            await tx.CommitAsync(CancellationToken.None);
        }

        await DayAsync(g, joined);
        await PaidAsync(g, joined);
        Assert.Equal([(c.TenantId.ToString(), join)], await SharesAsync(g, "school_added"));
        Assert.Equal(["active:sis-complete"], await EntitledAsync(c));

        // التجديد على الثلاث، ثم تغادر الثانية قبل دفعه: يُلغى ويصدر على الباقيتين
        var end = Today.AddYears(1);
        foreach (var (school, n) in new[] { (a, 660), (b, 890), (c, 510) })
        {
            await CountedAsync(Of(school), end.AddDays(-40), n);
        }

        await DayAsync(g, end.AddDays(-30));
        Assert.Equal(("installment", Complete(2060)), (await BillsAsync(g)).Select(x => (x.Reason, x.Net)).Last());
        var left = end.AddDays(-20);
        await using (var tx = await Core<OpsDataSource>().BeginAsync(new TenantId(b.TenantId), CancellationToken.None))
        {
            Assert.True(await GroupCoverage.LeaveAsync(tx, null, At(left), CancellationToken.None));
            await tx.CommitAsync(CancellationToken.None);
        }

        await DayAsync(g, left);
        Assert.Equal([Complete(2060), Complete(1170)], (await BillsAsync(g)).TakeLast(2).Select(x => x.Net));
        Assert.Equal([0m, Complete(1170) * 1.15m], (await BillsAsync(g)).TakeLast(2).Select(x => x.Left)); // الأولى أُلغيت بإشعار دائن
        await PaidAsync(g, left);
        await DayAsync(g, end);
        Assert.Equal("active:contract", await StateAsync(g));
        Assert.Equal([(a.TenantId.ToString(), 660m), (c.TenantId.ToString(), 510m)], await host.CoreDb.QueryAsync($"SELECT tenant_id::text, committed_quantity FROM commerce.subscription_coverage WHERE subscription_id = '{g.Subscription}' AND valid_to IS NULL ORDER BY 2 DESC", r => (r.GetString(0), r.GetDecimal(1))));

        // والتي غادرت: تعمل كاملة شهرًا باسمها، وتُذكَّر، ثم تصير للقراءة فقط، ثم توقع عقدها. لا تتبع المجموعة ولا يصلها منها شيء
        var alone = Of(b) with { Subscription = (await host.CoreDb.QueryAsync($"SELECT subscription_id FROM commerce.subscription_coverage WHERE tenant_id = '{b.TenantId}' AND valid_to IS NULL", r => r.GetGuid(0))).Single() };
        Assert.Equal(["grace:sis-complete"], await EntitledAsync(b));
        foreach (var after in new[] { 1, 16, 29 })
        {
            await DayAsync(alone, left.AddDays(after));
            Assert.Equal("grace:ended", await StateAsync(alone));
        }

        Assert.Equal([left, left.AddDays(16), left.AddDays(29)], await host.CoreDb.QueryAsync($"SELECT day FROM commerce.collection_step WHERE subscription_id = '{alone.Subscription}' AND template = 'billing.left_group' ORDER BY day", r => r.GetFieldValue<DateOnly>(0)));
        await DayAsync(alone, left.AddDays(30));
        Assert.Equal("read_only:ended", await StateAsync(alone));
        await OpsAsync(HttpMethod.Put, $"/ops/schools/{b.TenantId}/billing-details", Party("مدارس النور الأهلية", null, "4030099999"));
        await OpsAsync(HttpMethod.Post, $"/ops/schools/{b.TenantId}/contract", Terms(890), HttpStatusCode.Created);
        Assert.Equal(["active:sis-complete"], await EntitledAsync(b));
        Assert.Equal([("installment", Complete(890), Complete(890) * 1.15m)], await BillsAsync(alone));
        Assert.Equal("active:contract", await StateAsync(g));
    }

    /// <summary>مكان دفعته المجموعة يبقى لها: مدرسة تغادر وأختها تأخذ مكانها بلا فاتورة. ومن انضمت وغادرت في يومها لم تكن.</summary>
    [Fact]
    public async Task What_the_group_paid_for_stays_with_the_group()
    {
        var (a, b, c) = (await Api.CreateSchoolAsync(live: false), await Api.CreateSchoolAsync(live: false), await Api.CreateSchoolAsync(live: false));
        var g = await SignedGroupAsync("sis-essentials", (a, 600), (b, 900));
        Assert.Equal("school_not_linked", await CodeAsync(HttpMethod.Post, $"/ops/groups/{await Api.CreateGroupAsync()}/contract/schools", new { tenant_id = a.TenantId, students = 10 }));
        await Api.UnlinkAsync(g.Tenant, b);
        Assert.Equal(["grace:sis-essentials"], await EntitledAsync(b));
        await Api.LinkAsync(g.Tenant, c);
        var url = $"/ops/groups/{g.Tenant}/contract/schools";
        var offer = await OpsAsync(HttpMethod.Post, $"{url}/quote", new { tenant_id = c.TenantId, students = 800 });
        Assert.Equal(0m, offer.GetProperty("net").GetDecimal());
        await OpsAsync(HttpMethod.Post, url, new { tenant_id = c.TenantId, students = 800 }, HttpStatusCode.Created);
        Assert.Equal("already_covered", await CodeAsync(HttpMethod.Post, url, new { tenant_id = c.TenantId, students = 800 }));
        Assert.Equal(["installment"], (await BillsAsync(g)).Select(x => x.Reason));
        await Api.LinkAsync(g.Tenant, b); // عادت في يومها
        var back = await OpsAsync(HttpMethod.Post, url, new { tenant_id = b.TenantId, students = 900 }, HttpStatusCode.Created);
        Assert.Equal(2300m, back.GetProperty("subscription").GetProperty("students").GetDecimal());
        Assert.Equal(["active:sis-essentials"], await EntitledAsync(b));
        Assert.Equal([(b.TenantId.ToString(), 16000m)], await SharesAsync(g, "school_added")); // 2,300 طالب بـ 56,000، ودُفع عن 1,500 بـ 40,000
    }

    [Fact]
    public async Task An_unpaid_group_stops_its_schools_tells_them_without_an_amount_and_never_deletes_them()
    {
        var (a, b) = (await Api.CreateSchoolAsync(live: false), await Api.CreateSchoolAsync(live: false));
        var (adminEmail, _) = await Api.SchoolAdminAsync(a);
        var g = await SignedGroupAsync("sis-essentials", (a, 600), (b, 900));
        var day = Today.AddDays(16);
        await DayAsync(g, day);
        Assert.Equal(["grace:sis-essentials"], await EntitledAsync(a));
        await DayAsync(g, day.AddDays(30));
        Assert.Equal(["read_only:sis-essentials"], await EntitledAsync(a));
        Assert.Equal(["read_only:sis-essentials"], await EntitledAsync(b));

        await Core<Notices>().SendAsync(CancellationToken.None);
        var sent = await host.CoreDb.QueryAsync($"SELECT template_code FROM notify.message WHERE tenant_id = '{a.TenantId}' AND template_code LIKE 'billing.%' AND template_code <> 'billing.covered' GROUP BY 1", r => r.GetString(0));
        Assert.Equal(["billing.group_stage"], sent); // لا المبلغ ولا التأخر: ما يوقف عملها وحده
        Assert.Contains("billing.overdue", await host.CoreDb.QueryAsync($"SELECT template_code FROM notify.message WHERE tenant_id = '{g.Tenant}' GROUP BY 1", r => r.GetString(0)));
        Assert.NotEmpty(adminEmail);

        // حتى آخر المراحل: لا تُحذف مدرسة بتأخر مجموعتها
        await DayAsync(g, day.AddDays(90));
        await DayAsync(g, day.AddDays(150));
        Assert.Equal("cancelled:unpaid", await StateAsync(g));
        await host.CoreDb.ExecuteAsync($"UPDATE commerce.subscription SET state_since = now() - interval '400 days' WHERE id = '{g.Subscription}'");
        Assert.Equal("group", (await OpsAsync(HttpMethod.Get, $"/ops/schools/{a.TenantId}/deletion")).GetProperty("blocked").GetString());

        // تغادر المتأخرة: تعمل من لحظتها، وتبقى أختها على حالها
        await Api.UnlinkAsync(g.Tenant, a);
        Assert.Equal(["grace:sis-essentials"], await EntitledAsync(a));
        Assert.Equal(["cancelled:sis-essentials"], await EntitledAsync(b));
        Assert.Equal("not_ended", (await OpsAsync(HttpMethod.Get, $"/ops/schools/{a.TenantId}/deletion")).GetProperty("blocked").GetString());
        await PaidAsync(g, Today);
        await DayAsync(g, Today);
        Assert.Equal(["active:sis-essentials"], await EntitledAsync(b));
    }

    [Fact]
    public async Task A_group_upgrades_and_stops_its_renewal_by_its_own_staff()
    {
        var (a, b) = (await Api.CreateSchoolAsync(live: false), await Api.CreateSchoolAsync(live: false));
        var g = await SignedGroupAsync("sis-essentials", (a, 600), (b, 900));
        await PaidAsync(g, Today);
        await DayAsync(g, Today);
        var accountant = await Api.StaffAsync(g.Admin, "group_accountant", kind: "group_staff");
        var up = await Flows.ReadAsync(await Flows.PostAsync(Api.Core, "/subscription/upgrade", new { plan = "sis-complete" }, accountant), HttpStatusCode.OK);
        Assert.Equal("sis-complete", up.GetProperty("plan").GetString());
        Assert.Equal(Complete(1500) - 40000m, (await SharesAsync(g, "upgrade")).Sum(s => s.Net));
        Assert.Equal(["active:sis-complete"], await EntitledAsync(a));
        Assert.Equal(["active:sis-complete"], await EntitledAsync(b));
        await Flows.ReadAsync(await Flows.PutAsync(Api.Core, "/subscription/renewal", new { renew = true, students = 100 }, accountant), HttpStatusCode.BadRequest);
        Assert.False((await Flows.ReadAsync(await Flows.PutAsync(Api.Core, "/subscription/renewal", new { renew = false }, accountant), HttpStatusCode.OK)).GetProperty("next").GetProperty("renews").GetBoolean());
        Assert.Equal(HttpStatusCode.Forbidden, (await Flows.GetAsync(Api.Core, "/subscription", await Api.StaffAsync(g.Admin, "group_viewer", kind: "group_staff"))).StatusCode);
    }
}
