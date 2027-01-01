using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Data;
using EduErp.Platform.Moyasar;
using Microsoft.Extensions.Options;

namespace EduErp.Core.Commerce.Billing;

/// <summary>طلب ينتظر الدفع. Amount المستحق الآن شاملًا الضريبة: القسط الأول، أو السنة كلها.</summary>
internal sealed record OrderView(Guid Id, string Number, string Plan, LocalizedText PlanName, int Students, int TermYears, int Installments, decimal Amount, DateOnly PlacedOn, DateOnly ValidUntil, SadadInfo? Sadad);

/// <summary>
/// الاشتراك من داخل المنتج. Obstacle فارغ: يمكنه الاشتراك الآن. وإلا: contracted له عقد قائم، أو being_deleted، أو not_available لا دفع إلكترونيًا عندنا بعد، أو group عقد المجموعة يُوقَّع معنا.
/// Registration سجله التجاري الذي سجّل به، قبل أن يكمل بياناته.
/// </summary>
internal sealed record OrderPage(string? Obstacle, string TermsVersion, int Enrolled, int Expected, PartyDetails? Details, string? Registration, string SchoolName, OrderView? Order);

internal sealed record PlanOffer(string Plan, LocalizedText Name, Quote Quote);

/// <summary>
/// طلب اشتراك من المدرسة نفسها: يُدفع أولًا، وفي لحظة الدفع يصير عقدًا وفاتورة ضريبية مسددة، في معاملة واحدة. ما لم يُدفع لا يترك عقدًا ولا فاتورة.
/// طلب انتهت مدته أو استُبدل ثم وصل ماله يُنفَّذ كما دُفع، ما دام للمدرسة أن تتعاقد.
/// </summary>
internal sealed class Orders(OpsDataSource db, IAuditLog audit, IOptions<BillingOptions> options)
{
    /// <summary>كعمر رقم سداد: بعدها يُؤكَّد الطلب من جديد.</summary>
    public const int ValidDays = MoyasarGateway.SadadDays;

    private static readonly string[] Plans = ["sis-essentials", "sis-complete"];

    private static ContractTerms Terms(string plan, int students, DateOnly start, int years, int installments) => new(plan, students, start, years, installments, 0, null, null, null, null);

    // ---------------------------------------------------------------- قبل الدفع

    public static async Task<IReadOnlyList<PlanOffer>> OffersAsync(DataTransaction tx, int students, int years, int installments, DateOnly today, CancellationToken ct)
    {
        var offers = new List<PlanOffer>();
        foreach (var code in Plans)
        {
            var plan = await Contracts.PlanAsync(tx, "sis", code, ct) ?? throw new BillingException("unknown_plan", "Unknown plan.");
            var name = (await tx.Command("SELECT name::text FROM commerce.plan WHERE id = $1", plan).ListAsync(r => r.Text(0), ct)).Single();
            offers.Add(new PlanOffer(code, name, await Contracts.QuoteAsync(tx, plan, Terms(code, students, today, years, installments), today, ct)));
        }

        return offers;
    }

    public async Task<OrderPage?> PageAsync(TenantTransaction tx, DateTimeOffset now, CancellationToken ct)
    {
        if (await SubscriptionReader.OfAsync(tx, tx.Tenant.Value, ct) is not { } serving || await Subscription.ReadAsync(tx, serving.Id, ct) is not { } s)
        {
            return null;
        }

        if (!serving.Own)
        {
            return new OrderPage("group", options.Value.TermsVersion, 0, 0, null, null, "", null); // لا يُعرض للمدرسة شيء من حساب مجموعتها
        }

        var id = serving.Id;

        var row = (await tx.Command("""
            SELECT a.billing_name, a.tax_registration, a.billing_address::text, a.billing_address ? 'commercial_registration',
                   (SELECT commercial_registration FROM commerce.trial_registration WHERE tenant_id = $2),
                   coalesce((SELECT u.value FROM commerce.usage_snapshot u WHERE u.tenant_id = $2 AND u.metric = 'enrolled_students' ORDER BY u.measured_on DESC LIMIT 1), 0)::int
            FROM commerce.customer_account a WHERE a.id = $1
            """, s.Account, tx.Tenant.Value).ListAsync(r => (Name: r.GetString(0), Vat: r.Str(1), Address: r.GetString(2), Complete: r.GetBoolean(3), Registration: r.Str(4), Enrolled: r.GetInt32(5)), ct)).Single();
        var details = row.Complete ? PartyDetails.Read(row.Address) with { Name = row.Name, VatNumber = row.Vat } : null;
        return new OrderPage(await ObstacleAsync(tx, s, ct), options.Value.TermsVersion, row.Enrolled, decimal.ToInt32(s.Quantity), details, row.Registration, row.Name, await OpenAsync(tx, id, now, ct));
    }

    private async Task<string?> ObstacleAsync(TenantTransaction tx, Subscription s, CancellationToken ct) =>
        !s.Signable ? "contracted"
        : s.Group ? "group"
        : await tx.Command("SELECT 1 FROM commerce.deletion_request WHERE tenant_id = $1 AND status NOT IN ('rejected', 'requested')", tx.Tenant.Value).ListAsync(_ => true, ct) is { Count: > 0 } ? "being_deleted"
        : !options.Value.Online || await tx.Command("SELECT 1 FROM commerce.signing_unit WHERE status = 'active'").ListAsync(_ => true, ct) is not { Count: > 0 } ? "not_available"
        : null;

    private static async Task<OrderView?> OpenAsync(DataTransaction tx, Guid subscription, DateTimeOffset now, CancellationToken ct) =>
        (await tx.Command("""
            SELECT o.id, o.number, p.code, p.name::text, o.students, o.term_years, o.installments, o.amount, (o.placed_at AT TIME ZONE 'Asia/Riyadh')::date, c.sadad_number, c.biller_code, c.biller_name, (c.expires_at AT TIME ZONE 'Asia/Riyadh')::date - 1
            FROM commerce.saas_order o JOIN commerce.plan p ON p.id = o.plan_id
            LEFT JOIN commerce.saas_checkout c ON c.order_id = o.id AND c.kind = 'sadad' AND c.status = 'open' AND c.sadad_number IS NOT NULL AND c.expires_at > $2
            WHERE o.subscription_id = $1 AND o.status = 'open' AND o.placed_at > $3
            """, subscription, now.ToUniversalTime(), now.AddDays(-ValidDays).ToUniversalTime()).ListAsync(r => new OrderView(r.GetGuid(0), r.GetString(1), r.GetString(2), r.Text(3), r.GetInt32(4), r.GetInt16(5), r.GetInt16(6), r.GetDecimal(7),
                r.GetFieldValue<DateOnly>(8), r.GetFieldValue<DateOnly>(8).AddDays(ValidDays), r.IsDBNull(9) ? null : new SadadInfo(r.GetString(9), r.Str(10), r.Str(11), r.GetFieldValue<DateOnly>(12))), ct)).FirstOrDefault();

    public static async Task<Guid?> OpenIdAsync(TenantTransaction tx, DateTimeOffset now, CancellationToken ct) =>
        await SubscriptionReader.OwnAsync(tx, tx.Tenant.Value, ct) is { } id ? (await OpenAsync(tx, id, now, ct))?.Id : null;

    /// <summary>طلب واحد مفتوح: الجديد يستبدل ما قبله.</summary>
    public async Task<Guid> PlaceAsync(TenantTransaction tx, string plan, int students, int years, int installments, string? terms, Guid? by, DateTimeOffset now, CancellationToken ct)
    {
        if (terms != options.Value.TermsVersion)
        {
            throw new BillingException("terms_changed", "The agreement changed; read it again.");
        }

        var subscription = await SubscriptionReader.OwnAsync(tx, tx.Tenant.Value, ct) ?? throw new BillingException("no_subscription", "The school has no subscription.");
        var s = (await Subscription.LockAsync(tx, subscription, ct))!;
        if (await ObstacleAsync(tx, s, ct) is { } obstacle)
        {
            throw new BillingException(obstacle, "The school cannot subscribe here now.");
        }

        if (await tx.Command("SELECT 1 FROM commerce.customer_account WHERE id = $1 AND billing_address ? 'commercial_registration'", s.Account).ListAsync(_ => true, ct) is not { Count: > 0 })
        {
            throw new BillingException("billing_details_missing", "The tax invoice needs the school's registered name and address.");
        }

        var chosen = await Contracts.PlanAsync(tx, "sis", plan, ct) is { } found && Plans.Contains(plan) ? found : throw new BillingException("unknown_plan", "Unknown plan.");
        var today = Days.Of(now);
        var quote = await Contracts.QuoteAsync(tx, chosen, Terms(plan, students, today, years, installments), today, ct);
        await tx.Command("UPDATE commerce.saas_order SET status = 'replaced' WHERE subscription_id = $1 AND status = 'open'", subscription).RunAsync(ct);
        var id = Guid.CreateVersion7();
        await tx.Command("""
            INSERT INTO commerce.saas_order (id, number, customer_account_id, subscription_id, school_id, plan_id, students, term_years, installments, amount, terms_version, placed_by, placed_at)
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13)
            """, id, await Invoices.NextNumberAsync(tx, "saas_order", "ORD", now, ct), s.Account, subscription, tx.Tenant.Value, chosen, students, (short)years, (short)installments, quote.Invoices[0].Total, terms!, Sql.Null(by), now.ToUniversalTime()).RunAsync(ct);
        return id;
    }

    // ---------------------------------------------------------------- وصل المال

    /// <summary>
    /// الفاتورة التي يُسجَّل عليها مال الطلب، في معاملة الدفع نفسها. أول دفعة: توقّع العقد وتصدر فاتورته. دفعة ثانية للطلب نفسه، أو طلب سبقه عقد: على الفاتورة القائمة، وما زاد يُرد.
    /// </summary>
    public static async Task<(Guid Invoice, bool Started)> InvoiceAsync(TenantTransaction tx, Guid order, DateTimeOffset now, CancellationToken ct)
    {
        var o = (await tx.Command("""
            SELECT o.subscription_id, o.plan_id, p.code, o.students, o.term_years, o.installments, o.invoice_id, o.placed_by, o.number, o.terms_version
            FROM commerce.saas_order o JOIN commerce.plan p ON p.id = o.plan_id WHERE o.id = $1 FOR UPDATE OF o
            """, order).ListAsync(r => (Subscription: r.GetGuid(0), Plan: r.GetGuid(1), Code: r.GetString(2), Students: r.GetInt32(3), Years: (int)r.GetInt16(4), Installments: (int)r.GetInt16(5), Invoice: r.Value<Guid>(6),
                By: r.Value<Guid>(7), Number: r.GetString(8), Agreement: r.GetString(9)), ct)).Single();
        if (o.Invoice is { } known)
        {
            return (known, false);
        }

        var s = await Subscription.LockAsync(tx, o.Subscription, ct) ?? throw new BillingException("no_subscription", "The school has no subscription.");
        Guid invoice;
        if (s.Signable)
        {
            var today = Days.Of(now);
            invoice = (await Contracts.SignAsync(tx, s.Id, o.Plan, Terms(o.Code, o.Students, today, o.Years, o.Installments), null, [], $"{o.Number} / {o.Agreement}", o.By, now, ct)
                ?? throw new BillingException("nothing_to_bill", "The order has no amount.")).Id;
        }
        else
        {
            // عقد وُقّع معنا بين الطلب ودفعه
            invoice = (await tx.Command("""
                SELECT i.id FROM commerce.saas_invoice i WHERE i.customer_account_id = $1 AND i.status <> 'draft' AND EXISTS (SELECT 1 FROM commerce.saas_invoice_line l WHERE l.invoice_id = i.id AND l.subscription_id = $2)
                ORDER BY i.outstanding = 0, CASE WHEN i.outstanding = 0 THEN NULL ELSE i.due_on END, i.issued_at DESC LIMIT 1
                """, s.Account, s.Id).ListAsync(r => (Guid?)r.GetGuid(0), ct)).FirstOrDefault() ?? throw new BillingException("already_contracted", "The school has a running contract with nothing to pay.");
        }

        await tx.Command("UPDATE commerce.saas_order SET status = 'paid', paid_at = $2, invoice_id = $3, problem = NULL WHERE id = $1", order, now.ToUniversalTime(), invoice).RunAsync(ct);
        await tx.Command("UPDATE commerce.saas_order SET status = 'replaced' WHERE subscription_id = $1 AND status = 'open'", s.Id).RunAsync(ct);
        return (invoice, s.Signable);
    }

    public async Task ReportAsync(Guid order, string code, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        await tx.Command("UPDATE commerce.saas_order SET problem = $2 WHERE id = $1", order, code).RunAsync(ct);
        await tx.CommitAsync(ct);
    }

    public async Task StartedAsync(Guid order, TenantId tenant, CancellationToken ct)
    {
        await using var tx = await db.BeginWithoutTenantAsync(ct);
        var o = (await tx.Command("SELECT o.number, p.code, o.students, o.terms_version, o.placed_by FROM commerce.saas_order o JOIN commerce.plan p ON p.id = o.plan_id WHERE o.id = $1", order)
            .ListAsync(r => (Number: r.GetString(0), Plan: r.GetString(1), Students: r.GetInt32(2), Terms: r.GetString(3), By: r.Value<Guid>(4)), ct)).Single();
        await audit.WriteAsync(new AuditEntry("billing", "subscription.self_service_started", "success", o.By, Tenant: tenant, ResourceType: "order", ResourceId: order.ToString(),
            Details: new Dictionary<string, string> { ["number"] = o.Number, ["plan"] = o.Plan, ["students"] = $"{o.Students}", ["terms_version"] = o.Terms }), ct);
    }
}
