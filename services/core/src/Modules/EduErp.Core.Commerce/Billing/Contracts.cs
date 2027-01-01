using System.Text.Json;
using EduErp.Platform.Data;

namespace EduErp.Core.Commerce.Billing;

/// <summary>ما يُتفق عليه في العقد. Students مجموع المدارس، وSetups كم مدرسة نجهزها نحن. Percent للخصم المتفاوض عليه وحده؛ التجريبي والمدة نسبهما ثابتة في نموذج التسعير.</summary>
internal sealed record ContractTerms(
    string Plan, decimal Students, DateOnly StartsOn, int TermYears, int Installments, int Setups, string? DiscountKind, decimal? DiscountPercent, string? DiscountReason, string? ApprovedBy);

internal sealed record PlannedInvoice(string Kind, DateOnly DueOn, decimal Net, decimal Tax, decimal Total);

internal sealed record Quote(decimal List, decimal DiscountPercent, decimal Discount, string? DiscountReason, decimal Setup, decimal Net, decimal Tax, decimal Total, IReadOnlyList<PlannedInvoice> Invoices);

/// <summary>توقيع العقد: الخطة والعدد والخصم والأقساط، ثم الفترة الأولى وفاتورتها في المعاملة نفسها.</summary>
internal static class Contracts
{
    /// <summary>أقصى خصم يعطيه فريق المبيعات وحده.</summary>
    public const decimal NegotiatedLimit = 15m;

    public static IReadOnlyList<(Discount Discount, DateOnly From, DateOnly To)> Discounts(ContractTerms terms) => terms.DiscountKind switch
    {
        // مدرسة تجريبية: السنة الأولى علينا، والثانية نصفها
        "pilot" => [(new Discount("pilot", 100, "مدرسة تجريبية: السنة الأولى مجانية"), terms.StartsOn, terms.StartsOn.AddYears(1)),
            (new Discount("pilot", 50, "مدرسة تجريبية: السنة الثانية بنصف السعر"), terms.StartsOn.AddYears(1), terms.StartsOn.AddYears(2))],
        "negotiated" => [(new Discount("negotiated", terms.DiscountPercent!.Value, terms.DiscountReason!.Trim()), terms.StartsOn, terms.StartsOn.AddYears(terms.TermYears))],
        _ when terms.TermYears > 1 => [(new Discount("term", terms.TermYears == 2 ? 5 : 10, terms.TermYears == 2 ? "عقد سنتين" : "عقد ثلاث سنوات"), terms.StartsOn, terms.StartsOn.AddYears(terms.TermYears))],
        _ => [],
    };

    public static async Task<Quote> QuoteAsync(DataTransaction tx, Guid plan, ContractTerms terms, DateOnly today, CancellationToken ct)
    {
        var price = Pricing.Apply(await Pricing.ListAsync(tx, plan, terms.Students, ct), Discounts(terms).Select(d => d.Discount).FirstOrDefault());
        var setup = terms.Setups * Pricing.AssistedSetup;
        var invoices = Enumerable.Range(1, terms.Installments).Select(n =>
        {
            var net = Pricing.Installment(price.List, terms.Installments, n) - Pricing.Installment(price.DiscountAmount, terms.Installments, n) + (n == 1 ? setup : 0);
            return new PlannedInvoice("installment", n == 1 ? FirstDue(terms.StartsOn, today) : terms.StartsOn.AddMonths(6), net, Pricing.Tax(net), net + Pricing.Tax(net));
        }).ToList();
        return new Quote(price.List, price.DiscountPercent, price.DiscountAmount, price.DiscountReason, setup, price.Net + setup, invoices.Sum(i => i.Tax), invoices.Sum(i => i.Total), invoices);
    }

    public static DateOnly FirstDue(DateOnly start, DateOnly today) => start > today.AddDays(Pricing.DueDays) ? start : today.AddDays(Pricing.DueDays);

    public static async Task<Guid?> PlanAsync(DataTransaction tx, string product, string code, CancellationToken ct)
    {
        await using var cmd = tx.Command("SELECT id FROM commerce.plan WHERE product = $1::identity.product_code AND code = $2 AND status = 'published' ORDER BY plan_version DESC LIMIT 1", product, code);
        return await cmd.ExecuteScalarAsync(ct) as Guid?;
    }

    /// <summary>
    /// التجربة أو الاشتراك المنتهي يصير عقدًا على الاشتراك نفسه: بيانات المدرسة كما هي. والعقد القائم لا يُبدَّل بعقد فوقه.
    /// schools مدارس عقد المجموعة بأعدادها، وكلها مغطاة من قبل، وفارغ لعقد مدرسة واحدة بعدد الشروط. وsetups من نجهزها نحن.
    /// </summary>
    /// <returns>الفاتورة الأولى. فارغ: لا شيء يُفوتر.</returns>
    public static async Task<IssuedInvoice?> SignAsync(TenantTransaction tx, Guid subscriptionId, Guid plan, ContractTerms terms, IReadOnlyList<Covered>? schools, IReadOnlyList<Guid> setups, string? documentRef, Guid? by, DateTimeOffset now, CancellationToken ct)
    {
        var subscription = await Subscription.LockAsync(tx, subscriptionId, ct) ?? throw new BillingException("no_subscription", "The school has no subscription.");
        if (!subscription.Signable)
        {
            throw new BillingException("already_contracted", "The school has a running contract.");
        }

        schools ??= [new Covered(subscription.Schools[0].Tenant, terms.Students)];
        var tenants = schools.Select(s => s.Tenant).ToArray();
        await using (var deleting = tx.Command("SELECT 1 FROM commerce.deletion_request WHERE tenant_id = ANY ($1) AND status NOT IN ('rejected', 'requested')", tenants))
        {
            if (await deleting.ExecuteScalarAsync(ct) is not null)
            {
                throw new BillingException("being_deleted", "The data of this school is being deleted.");
            }
        }

        // طلب حذف لم يُوافق عليه يسقط: المدرسة عادت
        await tx.Command("UPDATE commerce.deletion_request SET status = 'rejected' WHERE tenant_id = ANY ($1) AND status = 'requested'", tenants).RunAsync(ct);
        var contract = Guid.CreateVersion7();
        await tx.Command("""
            INSERT INTO commerce.contract (id, customer_account_id, reference, starts_on, ends_on, document_ref, term_years, installments, assisted_setup, signed_by)
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
            """, contract, subscription.Account, await Invoices.NextNumberAsync(tx, "contract", "CON", now, ct), terms.StartsOn, terms.StartsOn.AddYears(terms.TermYears), Sql.Null(documentRef),
            (short)terms.TermYears, (short)terms.Installments, setups.Count > 0, Sql.Null(by)).RunAsync(ct);
        await tx.Command("DELETE FROM commerce.subscription_discount WHERE subscription_id = $1 AND valid_from >= $2", subscriptionId, terms.StartsOn).RunAsync(ct);
        await tx.Command("UPDATE commerce.subscription_discount SET valid_to = $2 WHERE subscription_id = $1 AND (valid_to IS NULL OR valid_to > $2)", subscriptionId, terms.StartsOn).RunAsync(ct);
        foreach (var (discount, from, to) in Discounts(terms))
        {
            await tx.Command("""
                INSERT INTO commerce.subscription_discount (subscription_id, percent_off, valid_from, valid_to, reason, kind, approved_by, recorded_by) VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
                """, subscriptionId, discount.Percent, from, to, discount.Reason, discount.Kind, Sql.Null(terms.ApprovedBy), Sql.Null(by)).RunAsync(ct);
        }

        await tx.Command("""
            UPDATE commerce.subscription SET contract_id = $2, plan_id = $3, installments = $4, cancel_at_period_end = false, next_plan_id = NULL, next_quantity = NULL, hold_until = NULL, hold_reason = NULL,
                   current_period_start = $5, current_period_end = $6, renews_on = $6,
                   lifecycle_policy = (SELECT lifecycle_policy FROM commerce.plan WHERE id = $3), version = version + 1
            WHERE id = $1
            """, subscriptionId, contract, plan, (short)terms.Installments, terms.StartsOn, terms.StartsOn.AddYears(1)).RunAsync(ct);
        subscription = (await Subscription.LockAsync(tx, subscriptionId, ct))!;
        subscription = await subscription.CommitToAsync(tx, schools, ct);
        await PeriodAsync(tx, subscription, terms.StartsOn, plan, subscription.Schools, terms.Installments, now, ct);
        await Lifecycle.MoveAsync(tx, subscription, "active", "contract", by, now, ct);
        return await InstallmentAsync(tx, subscription, terms.StartsOn, 1, FirstDue(terms.StartsOn, Days.Of(now)), setups, now, ct);
    }

    /// <summary>يثبّت سعر الفترة في أولها. ما يتغير بعدها (زيادة، ترقية) له فاتورته، ولا يعدّل هذه.</summary>
    public static async Task PeriodAsync(DataTransaction tx, Subscription subscription, DateOnly start, Guid plan, IReadOnlyList<Covered> schools, int installments, DateTimeOffset now, CancellationToken ct)
    {
        var quantity = schools.Sum(s => s.Quantity);
        var price = Pricing.Apply(await Pricing.ListAsync(tx, plan, quantity, ct), await Pricing.DiscountAsync(tx, subscription.Id, start, ct));
        await tx.Command("""
            INSERT INTO commerce.subscription_period (subscription_id, starts_on, ends_on, plan_id, quantity, shares, list_amount, discount_percent, discount_amount, discount_reason, installments, created_at)
            VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12)
            """, subscription.Id, start, start.AddYears(1), plan, quantity, Sql.JsonOf(schools.ToDictionary(s => s.Tenant, s => s.Quantity)), price.List, price.DiscountPercent, price.DiscountAmount,
            Sql.Null(price.DiscountReason), (short)installments, now.ToUniversalTime()).RunAsync(ct);
    }

    internal sealed record Period(DateOnly Start, DateOnly End, Guid Plan, LocalizedPlan Name, IReadOnlyList<Covered> Schools, decimal List, decimal Discount, decimal DiscountPercent, string? DiscountReason, int Installments);

    internal sealed record LocalizedPlan(string Ar, string En);

    public static async Task<IReadOnlyList<Period>> PeriodsAsync(DataTransaction tx, Guid subscription, CancellationToken ct) =>
        await tx.Command("""
            SELECT p.starts_on, p.ends_on, p.plan_id, pl.name->>'ar', pl.name->>'en', p.shares::text, p.list_amount, p.discount_amount, p.discount_percent, p.discount_reason, p.installments
            FROM commerce.subscription_period p JOIN commerce.plan pl ON pl.id = p.plan_id WHERE p.subscription_id = $1 ORDER BY p.starts_on
            """, subscription).ListAsync(r => new Period(r.GetFieldValue<DateOnly>(0), r.GetFieldValue<DateOnly>(1), r.GetGuid(2), new LocalizedPlan(r.GetString(3), r.GetString(4)),
                [.. JsonSerializer.Deserialize<Dictionary<Guid, decimal>>(r.GetString(5))!.Select(s => new Covered(s.Key, s.Value))], r.GetDecimal(6), r.GetDecimal(7), r.GetDecimal(8), r.Str(9), r.GetInt16(10)), ct);

    /// <summary>فاتورة قسط: سطر لكل مدرسة، وسطر خصم لها إن وُجد، والتجهيز المدفوع مع القسط الأول.</summary>
    public static async Task<IssuedInvoice?> InstallmentAsync(DataTransaction tx, Subscription subscription, DateOnly start, int number, DateOnly due, IReadOnlyList<Guid> setups, DateTimeOffset now, CancellationToken ct)
    {
        if (await Steps.DoneAsync(tx, subscription.Id, "installment", start, number, ct))
        {
            return null;
        }

        var period = (await PeriodsAsync(tx, subscription.Id, ct)).Single(p => p.Start == start);
        var weights = period.Schools.Select(s => s.Quantity).ToList();
        var (list, off) = (Pricing.Split(period.List, weights), Pricing.Split(period.Discount, weights));
        var middle = start.AddMonths(6);
        var (from, to) = period.Installments == 1 ? (period.Start, period.End) : number == 1 ? (period.Start, middle) : (middle, period.End);
        var (partAr, partEn) = period.Installments == 1 ? ("", "") : ($"، القسط {number} من 2", $", installment {number} of 2");
        var lines = new List<BillLine>();
        for (var i = 0; i < period.Schools.Count; i++)
        {
            var school = period.Schools[i];
            lines.Add(new BillLine(school.Tenant, "recurring", $"اشتراك الخطة {period.Name.Ar}، {school.Quantity:0} طالب، من {period.Start.Ar()} إلى {period.End.AddDays(-1).Ar()}{partAr}", $"{period.Name.En} plan, {school.Quantity:0} students, {period.Start.En()} to {period.End.AddDays(-1).En()}{partEn}",
                from, to, school.Quantity, Pricing.Installment(list[i], period.Installments, number)));
            lines.Add(new BillLine(school.Tenant, "discount", $"خصم {period.DiscountPercent:0.##}%: {period.DiscountReason}", $"Discount {period.DiscountPercent:0.##}%", from, to, 1,
                -Pricing.Installment(off[i], period.Installments, number)));
        }

        foreach (var school in setups)
        {
            lines.Add(new BillLine(school, "one_time", "تجهيز بمساعدة فريقنا، مرة واحدة", "Assisted setup, one time", start, start.AddDays(1), 1, Pricing.AssistedSetup));
        }

        var invoice = await Invoices.IssueAsync(tx, subscription, "installment", from, to, due, lines, now, ct);
        await Steps.RecordAsync(tx, subscription.Id, "installment", start, number, invoice is null ? "free" : "invoiced", invoice?.Id, null, now, ct);
        return invoice;
    }
}
