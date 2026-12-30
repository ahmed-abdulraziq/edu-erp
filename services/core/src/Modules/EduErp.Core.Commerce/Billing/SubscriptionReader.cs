using EduErp.Platform;
using EduErp.Platform.Data;

namespace EduErp.Core.Commerce.Billing;

internal sealed record SadadInfo(string Number, string? BillerCode, string? BillerName, DateOnly ExpiresOn);

internal sealed record BillItem(
    Guid Id, string Number, string Reason, DateOnly IssuedOn, DateOnly DueOn, DateOnly PeriodStart, DateOnly PeriodEnd, decimal Net, decimal Tax, decimal Total, decimal Paid, decimal Credited, decimal Outstanding,
    decimal Refundable, string Status, string Clearance, string? ClearanceProblem, IReadOnlyList<BillLineItem> Lines, IReadOnlyList<CreditNoteItem> CreditNotes, IReadOnlyList<PaymentItem> Payments, SadadInfo? Sadad);

internal sealed record BillLineItem(string Kind, LocalizedText Description, decimal Amount);

internal sealed record CreditNoteItem(Guid Id, string Number, DateOnly IssuedOn, decimal Total, string Reason, string Clearance);

internal sealed record PaymentItem(decimal Amount, string Method, DateOnly ReceivedOn, string? Reference);

internal sealed record SavedCardInfo(string Brand, string LastFour, DateOnly ExpiresOn);

/// <summary>ما استُعمل من حد، مقابل المتفق عليه.</summary>
internal sealed record UsageMeter(decimal Used, decimal Included, DateOnly? MeasuredOn);

internal sealed record NextYear(bool Renews, DateOnly On, string Plan, LocalizedText PlanName, decimal Students, decimal Net, decimal DiscountPercent, bool Invoiced);

internal sealed record StageInfo(string State, string Reason, DateOnly Since, DateOnly? Until, DateOnly? HoldUntil, string? HoldReason, decimal Overdue, DateOnly? DataKeptUntil);

/// <summary>من يدفع الاشتراك الذي يعمل به المستأجر الآن. Own هو نفسه، وإلا فمجموعته.</summary>
internal sealed record Serving(Guid Id, bool Own, Payer Payer);

internal sealed record Payer(Guid TenantId, LocalizedText Name);

/// <summary>
/// مدرسة في عقد المجموعة. Share ما فُوتر أو يُفوتر عنها في هذه السنة بعد الخصم وقبل الضريبة، وAlone ما كانت تدفعه وحدها بالخطة والخصم نفسيهما.
/// </summary>
internal sealed record SchoolShare(Guid TenantId, LocalizedText Name, DateOnly Since, decimal Students, decimal? Enrolled, decimal Share, decimal Alone);

/// <summary>
/// LeftGroup: خرجت من مجموعتها ولم توقّع عقدها بعد. CoveredBy: يغطيها عقد مجموعتها، فلا مبلغ هنا ولا فاتورة إلا فواتيرها هي من قبل. وSchools مدارس عقد المجموعة بحصصها، وفارغة لغيرها.
/// </summary>
internal sealed record SubscriptionView(
    Guid Id, Payer? CoveredBy, StageInfo Stage, string Plan, LocalizedText PlanName, decimal Students, DateOnly PeriodStart, DateOnly PeriodEnd, int Installments, bool Contracted, bool LeftGroup, DateOnly? CountedOn, decimal DiscountPercent, string? DiscountReason,
    UsageMeter StudentUsage, UsageMeter Messages, NextYear? Next, SavedCardInfo? Card, bool OnlinePayment, IReadOnlyList<SchoolShare> Schools, IReadOnlyList<BillItem> Invoices);

/// <summary>
/// اشتراك مدرسة وفواتيره، للمدرسة ولفريقنا. المدرسة تقرأ فواتيرها بأمان الصفوف (المعتمدة وحدها)، وفريقنا يرى ما لم يُعتمد أيضًا.
/// </summary>
internal static class SubscriptionReader
{
    /// <summary>للمدرسة: ما يغطيها الآن. وللمجموعة: عقدها. فارغ: لم يشترك بعد.</summary>
    public static async Task<Serving?> OfAsync(DataTransaction tx, Guid tenant, CancellationToken ct) => (await tx.Command("""
        SELECT s.id, a.organization_id = t.organization_id, p.id, o.name::text
        FROM org.tenant t JOIN LATERAL (
                SELECT c.subscription_id AS id, 0 AS rank FROM commerce.subscription_coverage c WHERE c.tenant_id = t.id AND c.product = 'sis' AND c.valid_to IS NULL
                UNION ALL SELECT x.id, 1 FROM commerce.subscription x JOIN commerce.customer_account y ON y.id = x.customer_account_id WHERE y.organization_id = t.organization_id AND x.product = 'sis') f ON true
        JOIN commerce.subscription s ON s.id = f.id JOIN commerce.customer_account a ON a.id = s.customer_account_id
        JOIN org.organization o ON o.id = a.organization_id JOIN org.tenant p ON p.organization_id = o.id
        WHERE t.id = $1 ORDER BY f.rank, s.state = 'terminated', s.created_at DESC, s.id LIMIT 1
        """, tenant).ListAsync(r => new Serving(r.GetGuid(0), r.GetBoolean(1), new Payer(r.GetGuid(2), r.Text(3))), ct)).FirstOrDefault();

    /// <summary>اشتراك صاحبه وحده: من هنا يُدفع ويُجدد ويُوقَّع. ومدرسة يغطيها عقد مجموعتها لا تغيّر فيه شيئًا.</summary>
    public static async Task<Guid?> OwnAsync(DataTransaction tx, Guid tenant, CancellationToken ct) => await OfAsync(tx, tenant, ct) switch
    {
        null => null,
        { Own: true } own => own.Id,
        _ => throw new BillingException("covered_by_group", "The group's contract covers this school."),
    };

    public static async Task<SubscriptionView?> ReadAsync(DataTransaction ops, DataTransaction invoices, Guid tenant, bool online, DateTimeOffset now, CancellationToken ct)
    {
        if (await OfAsync(ops, tenant, ct) is not { } serving || await Subscription.ReadAsync(ops, serving.Id, ct) is not { } s)
        {
            return null;
        }

        var id = serving.Id;
        var today = Days.Of(now);
        var debt = serving.Own ? await Lifecycle.DebtAsync(ops, s, today, ct) : new Debt(0, null, 0);
        var extra = (await ops.Command("""
            SELECT p.name::text, s.hold_reason, (SELECT b.detail->>'counted_on' FROM commerce.billing_step b WHERE b.subscription_id = s.id AND b.kind = 'count' AND b.period_start = s.current_period_start)
            FROM commerce.subscription s JOIN commerce.plan p ON p.id = s.plan_id WHERE s.id = $1
            """, id).ListAsync(r => (Name: r.Text(0), Hold: r.Str(1), Counted: r.Str(2)), ct)).Single();
        DateOnly? until = s.State switch
        {
            "trial" => s.End,
            "grace" => s.StageEnds(s.Policy.Grace),
            "read_only" => s.StageEnds(s.Policy.ReadOnly),
            "suspended" => s.StageEnds(s.Policy.Suspended),
            "cancelled" => s.StageEnds(s.Policy.Retention),
            _ => null,
        };
        var period = (await Contracts.PeriodsAsync(ops, id, ct)).FirstOrDefault(p => p.Start == s.Start);
        if (!serving.Own)
        {
            // تعمل بعقد مجموعتها: ترى خطتها وعددها ومرحلتها، ولا ترى مبلغًا ولا أخواتها. وفواتيرها هي من قبل تبقى لها
            var mine = s.Schools.Single(c => c.Tenant == tenant);
            s = s with { Schools = [mine], Sold = mine.Quantity };
            var account = (await ops.Command("SELECT a.id FROM commerce.customer_account a JOIN org.tenant t ON t.organization_id = a.organization_id WHERE t.id = $1 ORDER BY a.created_at DESC, a.id LIMIT 1", tenant)
                .ListAsync(r => (Guid?)r.GetGuid(0), ct)).FirstOrDefault();
            return new SubscriptionView(id, serving.Payer, new StageInfo(s.State, s.StateReason, s.StateSince, until, s.HoldUntil, null, 0, null), s.PlanCode, extra.Name, mine.Quantity, s.Start, s.End, 1, true, false, null, 0, null,
                await StudentsAsync(ops, s, ct), await MessagesAsync(ops, s, today, ct), null, null, online, [], account is { } own ? await InvoicesAsync(invoices, own, invoices == ops, now, ct) : []);
        }

        return new SubscriptionView(id, null,
            new StageInfo(s.State, s.StateReason, s.StateSince, until, s.HoldUntil, extra.Hold, debt.Overdue, s.State == "cancelled" ? until : null),
            s.PlanCode, extra.Name, s.Sold, s.Start, s.End, s.Installments, s.Contract is not null, s.LeftGroup, extra.Counted is null ? null : DateOnly.ParseExact(extra.Counted, "yyyy-MM-dd"),
            period?.DiscountPercent ?? 0, period?.DiscountReason, await StudentsAsync(ops, s, ct), await MessagesAsync(ops, s, today, ct), await NextAsync(ops, s, today, ct),
            await CardAsync(ops, s.Account, ct), online, s.Group ? await SharesAsync(ops, s, period, ct) : [], await InvoicesAsync(invoices, s.Account, invoices == ops, now, ct));
    }

    private static async Task<IReadOnlyList<SchoolShare>> SharesAsync(DataTransaction tx, Subscription s, Contracts.Period? period, CancellationToken ct)
    {
        var tenants = s.Schools.Select(c => c.Tenant).ToArray();
        var names = (await tx.Command("""
            SELECT t.id, o.name::text, (SELECT u.value FROM commerce.usage_snapshot u WHERE u.tenant_id = t.id AND u.metric = 'enrolled_students' ORDER BY u.measured_on DESC LIMIT 1)
            FROM org.tenant t JOIN org.organization o ON o.id = t.organization_id WHERE t.id = ANY ($1)
            """, tenants).ListAsync(r => (Tenant: r.GetGuid(0), Name: r.Text(1), Enrolled: r.Value<decimal>(2)), ct)).ToDictionary(n => n.Tenant);
        // ما زاد بعد أول الفترة: انضمام، وعد، وترقية. وما أُلغي بإشعار دائن كامل خرج منه
        var later = (await tx.Command("""
            SELECT l.tenant_id, sum(l.amount) FROM commerce.saas_invoice_line l JOIN commerce.saas_invoice i ON i.id = l.invoice_id
            WHERE l.subscription_id = $1 AND NOT l.voided AND i.reason IN ('count', 'upgrade', 'school_added') AND l.service_start >= $2 AND l.service_start < $3 GROUP BY 1
            """, s.Id, s.Start, s.End).ListAsync(r => (Tenant: r.GetGuid(0), Amount: r.GetDecimal(1)), ct)).ToDictionary(x => x.Tenant, x => x.Amount);
        var sold = period is null ? [] : Pricing.Split(period.List - period.Discount, [.. period.Schools.Select(c => c.Quantity)]);
        var shares = new List<SchoolShare>();
        foreach (var school in s.Schools)
        {
            var at = period?.Schools.ToList().FindIndex(c => c.Tenant == school.Tenant) ?? -1;
            var alone = Pricing.Apply(await Pricing.ListAsync(tx, s.Plan, school.Quantity, ct), new Discount("", period?.DiscountPercent ?? 0, ""));
            shares.Add(new SchoolShare(school.Tenant, names[school.Tenant].Name, school.Since!.Value, school.Quantity, names[school.Tenant].Enrolled, (at < 0 ? 0 : sold[at]) + later.GetValueOrDefault(school.Tenant), alone.Net));
        }

        return shares;
    }

    private static async Task<UsageMeter> StudentsAsync(DataTransaction tx, Subscription s, CancellationToken ct) =>
        (await tx.Command("""
            SELECT coalesce(sum(value), 0), max(measured_on) FROM (
                SELECT DISTINCT ON (tenant_id) value, measured_on FROM commerce.usage_snapshot WHERE tenant_id = ANY ($1) AND metric = 'enrolled_students' ORDER BY tenant_id, measured_on DESC) u
            """, s.Schools.Select(c => c.Tenant).ToArray()).ListAsync(r => new UsageMeter(r.GetDecimal(0), s.Contract is null && !s.LeftGroup ? s.Policy.TrialStudents : s.Sold, r.Value<DateOnly>(1)), ct)).Single();

    private static async Task<UsageMeter> MessagesAsync(DataTransaction tx, Subscription s, DateOnly today, CancellationToken ct) =>
        (await tx.Command("""
            SELECT (SELECT coalesce(sum(commerce.sms_used(t, $2, $3)), 0) FROM unnest($1) t),
                   (SELECT coalesce(limit_value, 0) + coalesce(limit_per_unit, 0) * $5 FROM commerce.plan_feature WHERE plan_id = $4 AND feature_code = 'sis.sms_messages')
            """, s.Schools.Select(c => c.Tenant).ToArray(), s.Start, today.AddDays(1) < s.End ? today.AddDays(1) : s.End, s.Plan, s.Sold)
            .ListAsync(r => new UsageMeter(r.GetDecimal(0), s.Contract is null && !s.LeftGroup ? s.Policy.TrialMessages : r.IsDBNull(1) ? 0 : r.GetDecimal(1), today), ct)).Single();

    private static async Task<NextYear?> NextAsync(DataTransaction tx, Subscription s, DateOnly today, CancellationToken ct)
    {
        if (!s.Running || s.Contract is null)
        {
            return null;
        }

        var issued = (await Contracts.PeriodsAsync(tx, s.Id, ct)).FirstOrDefault(p => p.Start == s.End);
        var next = issued is not null ? new BillingEngine.Next(issued.Plan, issued.Schools, new PeriodPrice(issued.List, issued.DiscountPercent, issued.Discount, issued.DiscountReason))
            : await BillingEngine.NextAsync(tx, s, today, await BillingEngine.OfferedAsync(tx, s, ct), ct);
        var (code, name) = (await tx.Command("SELECT code, name::text FROM commerce.plan WHERE id = $1", next.Plan).ListAsync(r => (r.GetString(0), r.Text(1)), ct)).Single();
        return new NextYear(!s.CancelAtEnd, s.End, code, name, next.Schools.Sum(c => c.Quantity), next.Price.Net, next.Price.DiscountPercent, issued is not null);
    }

    private static async Task<SavedCardInfo?> CardAsync(DataTransaction tx, Guid account, CancellationToken ct) =>
        (await tx.Command("SELECT brand, last_four, expires_on FROM commerce.payment_method WHERE customer_account_id = $1 AND is_default AND removed_at IS NULL", account)
            .ListAsync(r => new SavedCardInfo(r.GetString(0), r.GetString(1), r.GetFieldValue<DateOnly>(2)), ct)).FirstOrDefault();

    /// <summary>السياسة تقرر: معاملة المدرسة لا ترى إلا ما اعتُمد من حسابها.</summary>
    private static async Task<IReadOnlyList<BillItem>> InvoicesAsync(DataTransaction tx, Guid account, bool internally, DateTimeOffset now, CancellationToken ct)
    {
        const string Day = "AT TIME ZONE 'Asia/Riyadh')::date";
        var lines = (await tx.Command("""
            SELECT l.invoice_id, l.kind, l.description, l.description_en, l.amount FROM commerce.saas_invoice_line l JOIN commerce.saas_invoice i ON i.id = l.invoice_id
            WHERE i.customer_account_id = $1 ORDER BY l.kind = 'discount', l.kind = 'one_time', l.service_start, l.kind, l.description
            """, account).ListAsync(r => (Invoice: r.GetGuid(0), Line: new BillLineItem(r.GetString(1), new LocalizedText(r.GetString(2), r.GetString(3)), r.GetDecimal(4))), ct)).ToLookup(x => x.Invoice, x => x.Line);
        var notes = (await tx.Command($"""
            SELECT n.invoice_id, n.id, n.number, (n.issued_at {Day}, n.total_amount, n.reason, n.e_invoice_status FROM commerce.credit_note n JOIN commerce.saas_invoice i ON i.id = n.invoice_id
            WHERE i.customer_account_id = $1 ORDER BY n.issued_at
            """, account).ListAsync(r => (Invoice: r.GetGuid(0), Note: new CreditNoteItem(r.GetGuid(1), r.GetString(2), r.GetFieldValue<DateOnly>(3), r.GetDecimal(4), r.GetString(5), r.GetString(6))), ct)).ToLookup(x => x.Invoice, x => x.Note);
        var payments = (await tx.Command($"""
            SELECT p.invoice_id, p.amount, p.method, (p.received_at {Day}, CASE WHEN p.method = 'transfer' THEN p.provider_ref END FROM commerce.saas_payment p JOIN commerce.saas_invoice i ON i.id = p.invoice_id
            WHERE i.customer_account_id = $1 AND p.status = 'succeeded' ORDER BY p.received_at
            """, account).ListAsync(r => (Invoice: r.GetGuid(0), Payment: new PaymentItem(r.GetDecimal(1), r.GetString(2), r.GetFieldValue<DateOnly>(3), r.Str(4))), ct)).ToLookup(x => x.Invoice, x => x.Payment);
        var numbers = (await tx.Command($"""
            SELECT DISTINCT ON (c.invoice_id) c.invoice_id, c.sadad_number, c.biller_code, c.biller_name, (c.expires_at {Day} - 1 FROM commerce.saas_checkout c JOIN commerce.saas_invoice i ON i.id = c.invoice_id
            WHERE i.customer_account_id = $1 AND c.kind = 'sadad' AND c.status = 'open' AND c.sadad_number IS NOT NULL AND c.amount = i.outstanding AND c.expires_at > $2 ORDER BY c.invoice_id, c.created_at DESC
            """, account, now.ToUniversalTime()).ListAsync(r => (Invoice: r.GetGuid(0), Sadad: new SadadInfo(r.GetString(1), r.Str(2), r.Str(3), r.GetFieldValue<DateOnly>(4))), ct)).ToDictionary(x => x.Invoice, x => x.Sadad);
        var problems = !internally ? [] : (await tx.Command("""
            SELECT DISTINCT ON (d.invoice_id) d.invoice_id, d.problem FROM commerce.e_document d JOIN commerce.saas_invoice i ON i.id = d.invoice_id
            WHERE i.customer_account_id = $1 AND d.problem IS NOT NULL AND d.status <> 'cleared' ORDER BY d.invoice_id, d.icv DESC
            """, account).ListAsync(r => (Invoice: r.GetGuid(0), Problem: r.GetString(1)), ct)).ToDictionary(x => x.Invoice, x => x.Problem);
        return await tx.Command($"""
            SELECT i.id, i.number, i.reason, (i.issued_at {Day}, i.due_on, i.period_start, i.period_end, i.subtotal_amount, i.tax_amount, i.amount_paid, i.credited_amount, i.outstanding, i.status::text, i.e_invoice_status
            FROM commerce.saas_invoice i WHERE i.customer_account_id = $1 AND i.status <> 'draft' ORDER BY i.issued_at DESC, i.number DESC
            """, account).ListAsync(r =>
        {
            var (id, net, tax, paid, credited) = (r.GetGuid(0), r.GetDecimal(7), r.GetDecimal(8), r.GetDecimal(9), r.GetDecimal(10));
            return new BillItem(id, r.GetString(1), r.GetString(2), r.GetFieldValue<DateOnly>(3), r.GetFieldValue<DateOnly>(4), r.GetFieldValue<DateOnly>(5), r.GetFieldValue<DateOnly>(6), net, tax, net + tax, paid, credited,
                r.GetDecimal(11), Math.Max(paid + credited - net - tax, 0), r.GetString(12), r.GetString(13), problems.GetValueOrDefault(id), [.. lines[id]], [.. notes[id]], [.. payments[id]], numbers.GetValueOrDefault(id));
        }, ct);
    }

    /// <summary>المستند كما اعتُمد. فارغ: لا مستند معتمد، أو ليس لهذه المدرسة.</summary>
    public static async Task<BillModel?> DocumentAsync(DataTransaction visible, DataTransaction ops, Guid invoice, Guid? note, CancellationToken ct)
    {
        var i = (await visible.Command("SELECT number, issued_at, due_on, period_start, period_end, subtotal_amount, tax_amount, seller::text, buyer::text FROM commerce.saas_invoice WHERE id = $1 AND e_invoice_status = 'cleared'", invoice)
            .ListAsync(r => new BillModel(r.GetString(0), r.GetFieldValue<DateTimeOffset>(1), r.GetFieldValue<DateOnly>(2), r.GetFieldValue<DateOnly>(3), r.GetFieldValue<DateOnly>(4), PartyDetails.Read(r.GetString(7)), PartyDetails.Read(r.GetString(8)),
                [], r.GetDecimal(5), r.GetDecimal(6), null), ct)).FirstOrDefault();
        if (i is null)
        {
            return null;
        }

        await using var cmd = ops.Command("SELECT qr FROM commerce.e_document WHERE invoice_id = $1 AND credit_note_id IS NOT DISTINCT FROM $2 AND status = 'cleared'", invoice, Sql.Null(note));
        var qr = await cmd.ExecuteScalarAsync(ct) as string;
        if (note is { } id)
        {
            return (await visible.Command("SELECT number, issued_at, subtotal_amount, tax_amount, reason, reason_en FROM commerce.credit_note WHERE id = $1 AND invoice_id = $2 AND e_invoice_status = 'cleared'", id, invoice)
                .ListAsync(r => i with
                {
                    Number = r.GetString(0),
                    IssuedAt = r.GetFieldValue<DateTimeOffset>(1),
                    DueOn = null,
                    Net = r.GetDecimal(2),
                    Tax = r.GetDecimal(3),
                    Reason = r.GetString(4),
                    CorrectedNumber = i.Number,
                    Qr = qr,
                    Lines = [new BillPdfLine(r.GetString(4), r.GetString(5) is { Length: > 0 } en ? en : $"Credit on invoice {i.Number}", r.GetDecimal(2))],
                }, ct)).FirstOrDefault();
        }

        return i with
        {
            Qr = qr,
            Lines = await visible.Command("SELECT description, description_en, amount FROM commerce.saas_invoice_line WHERE invoice_id = $1 ORDER BY kind = 'discount', kind = 'one_time', service_start, kind, description", invoice)
                .ListAsync(r => new BillPdfLine(r.GetString(0), r.GetString(1), r.GetDecimal(2)), ct),
        };
    }
}
