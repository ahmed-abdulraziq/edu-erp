using System.Globalization;
using EduErp.Platform;
using EduErp.Platform.Data;
using Microsoft.Extensions.Logging;

namespace EduErp.Core.Commerce.Billing;

/// <summary>
/// دور يومي لكل اشتراك: القسط الثاني، والعد، والتسوية، والتجديد، ثم المرحلة والتذكير. كل خطوة تسأل القاعدة أتمت،
/// فتشغيله مرتين في اليوم، أو من نسختين، أو بعد انقطاع أيام، يعطي النتيجة نفسها. الوقت يصله ولا يسأل عنه: السنة كلها تُختبر في دقيقة.
/// </summary>
internal sealed partial class BillingEngine(OpsDataSource db, ILogger<BillingEngine> logger)
{
    private const int RenewalOfferDays = 60;
    private const int RenewalInvoiceDays = 30;
    private const int SecondInstallmentDays = 30;

    /// <summary>قراءة يوم العد قد تتأخر: ننتظرها، ثم نأخذ آخر قراءة قبله بأسبوع. بلا قراءة لا فاتورة، وتنبيه.</summary>
    private const int ReadingWaitDays = 3;
    private const int ReadingFallbackDays = 7;

    public async Task<int> RunAsync(DateTimeOffset now, CancellationToken ct)
    {
        List<(Guid Id, Guid Tenant)> subscriptions;
        await using (var tx = await db.BeginWithoutTenantAsync(ct))
        {
            subscriptions = await tx.Command("""
                SELECT s.id, t.id FROM commerce.subscription s JOIN commerce.customer_account a ON a.id = s.customer_account_id JOIN org.tenant t ON t.organization_id = a.organization_id
                WHERE s.state <> 'terminated' ORDER BY s.id
                """).ListAsync(r => (r.GetGuid(0), r.GetGuid(1)), ct);
        }

        foreach (var (id, tenant) in subscriptions)
        {
            try
            {
                await RunOneAsync(id, new TenantId(tenant), now, ct);
            }
#pragma warning disable CA1031 // اشتراك متعثر لا يوقف غيره، ويعود في الدور التالي
            catch (Exception e) when (!ct.IsCancellationRequested)
#pragma warning restore CA1031
            {
                LogFailed(logger, id, e);
            }
        }

        return subscriptions.Count;
    }

    /// <summary>دور اشتراك واحد. مستأجره صاحب الحساب: المدرسة، أو المجموعة، ثم ميزات كل مدرسة يغطيها.</summary>
    public async Task RunOneAsync(Guid id, TenantId tenant, DateTimeOffset now, CancellationToken ct)
    {
        IReadOnlyList<Covered> schools;
        await using (var tx = await db.BeginAsync(tenant, ct))
        {
            if (await Subscription.LockAsync(tx, id, ct) is not { State: not "terminated" } subscription)
            {
                return;
            }

            if (subscription.Contract is not null)
            {
                subscription = await BillAsync(tx, subscription, now, ct);
            }

            subscription = await Lifecycle.StepAsync(tx, subscription, now, ct);
            await Lifecycle.RemindAsync(tx, subscription, now, ct);
            await tx.Command("""
                UPDATE commerce.saas_invoice SET status = 'overdue' WHERE customer_account_id = $1 AND status IN ('issued', 'partially_paid') AND due_on < $2 AND outstanding > 0 AND e_invoice_status = 'cleared'
                """, subscription.Account, Days.Of(now)).RunAsync(ct);
            await tx.CommitAsync(ct);
            schools = subscription.Schools;
        }

        foreach (var school in schools)
        {
            await using var tx = await db.BeginAsync(new TenantId(school.Tenant), ct);
            await Entitlements.ApplyAsync(tx, id, ct);
            await tx.CommitAsync(ct);
        }
    }

    private async Task<Subscription> BillAsync(TenantTransaction tx, Subscription s, DateTimeOffset now, CancellationToken ct)
    {
        var today = Days.Of(now);
        foreach (var period in await Contracts.PeriodsAsync(tx, s.Id, ct))
        {
            var current = period.Start == s.Start;
            var middle = period.Start.AddMonths(6);
            if (current && s.Running && period.Installments == 2 && today >= middle.AddDays(-SecondInstallmentDays) && today < period.End)
            {
                await Contracts.InstallmentAsync(tx, s, period.Start, 2, middle > today.AddDays(Pricing.DueDays) ? middle : today.AddDays(Pricing.DueDays), [], now, ct);
            }

            if (current && s.Running && today > period.Start.AddDays(Pricing.CountAfterDays) && today < period.End)
            {
                s = await CountAsync(tx, s, period, now, ct);
            }

            if (today >= period.End)
            {
                await SettleAsync(tx, s, period, now, ct);
            }
        }

        return await RenewAsync(tx, s, now, ct);
    }

    // ---------------------------------------------------------------- العد بعد 45 يومًا

    /// <summary>
    /// الطلاب المقيدون يوم العد. زادوا على الالتزام: فرق السعر للسنة كاملة بفاتورة واحدة، ويصير العدد هو الالتزام. نقصوا: لا شيء يُرد، ويُخفض عند التجديد.
    /// </summary>
    private async Task<Subscription> CountAsync(TenantTransaction tx, Subscription s, Contracts.Period period, DateTimeOffset now, CancellationToken ct)
    {
        if (await Steps.DoneAsync(tx, s.Id, "count", period.Start, 1, ct))
        {
            return s;
        }

        var today = Days.Of(now);
        var day = period.Start.AddDays(Pricing.CountAfterDays);
        var readings = await ReadingsAsync(tx, s, today > day.AddDays(ReadingWaitDays) ? day.AddDays(-ReadingFallbackDays) : day, day, ct);
        if (readings is null)
        {
            if (today > day.AddDays(ReadingWaitDays))
            {
                LogNoReading(logger, s.Id, day);
            }

            return s;
        }

        var (counted, committed) = (readings.Sum(r => r.Quantity), s.Sold);
        var lines = new List<BillLine>();
        if (counted > committed)
        {
            var discount = new Discount("", period.DiscountPercent, period.DiscountReason ?? "");
            var extra = Pricing.Apply(await Pricing.ListAsync(tx, s.Plan, counted, ct) - await Pricing.ListAsync(tx, s.Plan, committed, ct), discount);
            // الزيادة على من زاد: مدرسة نقص عددها في المجموعة لا تتحمل زيادة أختها
            var weights = readings.Select(r => Math.Max(r.Quantity - s.Schools.Single(c => c.Tenant == r.Tenant).Quantity, 0)).ToList();
            var (list, off) = (Pricing.Split(extra.List, weights), Pricing.Split(extra.DiscountAmount, weights));
            for (var i = 0; i < readings.Count; i++)
            {
                lines.Add(new BillLine(readings[i].Tenant, "overage", $"زيادة {weights[i]:0} طالب على {committed:0}، بعد العد في {day.Ar()}", $"{weights[i]:0} students above {committed:0}, counted on {day.En()}",
                    period.Start, period.End, Math.Max(weights[i], 1), list[i], day));
                lines.Add(new BillLine(readings[i].Tenant, "discount", $"خصم {extra.DiscountPercent:0.##}%: {extra.DiscountReason}", $"Discount {extra.DiscountPercent:0.##}%", period.Start, period.End, 1, -off[i]));
            }

            s = await s.CommitToAsync(tx, readings, ct);
        }

        var messages = await MessagesAsync(tx, s, period, day.AddDays(1), 0, ct);
        lines.AddRange(messages.Lines);
        var invoice = await Invoices.IssueAsync(tx, s, "count", period.Start, period.End, today.AddDays(Pricing.DueDays), lines, now, ct);
        await Steps.RecordAsync(tx, s.Id, "count", period.Start, 1, invoice is not null ? "invoiced" : counted > committed ? "free" : "within_commitment", invoice?.Id,
            new { counted, committed, counted_on = day.Text(), sms_used = messages.Used, sms_included = messages.Included, sms_billed = messages.Billed }, now, ct);
        return s;
    }

    /// <summary>آخر قراءة لكل مدرسة في المدة. فارغ إن غابت قراءة واحدة: عدد ناقص يظلم المدرسة أو يظلمنا.</summary>
    private static async Task<IReadOnlyList<Covered>?> ReadingsAsync(DataTransaction tx, Subscription s, DateOnly from, DateOnly to, CancellationToken ct)
    {
        var found = await tx.Command("""
            SELECT DISTINCT ON (tenant_id) tenant_id, value FROM commerce.usage_snapshot
            WHERE tenant_id = ANY ($1) AND metric = 'enrolled_students' AND measured_on BETWEEN $2 AND $3 ORDER BY tenant_id, measured_on DESC
            """, s.Schools.Select(c => c.Tenant).ToArray(), from, to).ListAsync(r => new Covered(r.GetGuid(0), r.GetDecimal(1)), ct);
        return found.Count == s.Schools.Count ? [.. s.Schools.Select(c => found.Single(f => f.Tenant == c.Tenant))] : null;
    }

    // ---------------------------------------------------------------- الرسائل النصية

    private sealed record MessageBill(decimal Used, decimal Included, decimal Billed, IReadOnlyList<BillLine> Lines);

    /// <summary>ما زاد من الرسائل على المشمول في السنة كلها، مطروحًا منه ما فُوتر قبلها.</summary>
    private static async Task<MessageBill> MessagesAsync(DataTransaction tx, Subscription s, Contracts.Period period, DateOnly until, decimal billedBefore, CancellationToken ct)
    {
        var terms = (await tx.Command("""
            SELECT COALESCE(limit_value, 0) + COALESCE(limit_per_unit, 0) * $2, overage_unit_price FROM commerce.plan_feature
            WHERE plan_id = $1 AND feature_code = 'sis.sms_messages' AND overage = 'bill' AND overage_unit_price IS NOT NULL
            """, s.Plan, s.Sold).ListAsync(r => (Included: r.GetDecimal(0), Price: r.GetDecimal(1)), ct)).FirstOrDefault();
        var used = new List<decimal>();
        foreach (var school in s.Schools)
        {
            await using var cmd = tx.Command("SELECT commerce.sms_used($1, $2, $3)", school.Tenant, school.Since > period.Start ? school.Since.Value : period.Start, until); // ما أرسلته قبل أن تنضم ليس على المجموعة
            used.Add((long)(await cmd.ExecuteScalarAsync(ct))!);
        }

        var extra = Math.Max(used.Sum() - terms.Included, 0) - billedBefore;
        if (terms.Price == 0 || extra <= 0 || used.Count == 0)
        {
            return new MessageBill(used.Sum(), terms.Included, 0, []);
        }

        var shares = Pricing.Split(extra, used).Select(e => Math.Round(e)).ToArray();
        shares[^1] += extra - shares.Sum();
        return new MessageBill(used.Sum(), terms.Included, extra, [.. s.Schools.Select((school, i) => new BillLine(school.Tenant, "overage",
            string.Create(CultureInfo.InvariantCulture, $"{shares[i]:#,##0} رسالة نصية فوق المشمول في الاشتراك ({terms.Included:#,##0})، بسعر {terms.Price:0.00} ر.س"),
            string.Create(CultureInfo.InvariantCulture, $"{shares[i]:#,##0} text messages above the {terms.Included:#,##0} included, at SAR {terms.Price:0.00}"),
            period.Start, period.End, Math.Max(shares[i], 1), Pricing.Round(shares[i] * terms.Price)))]);
    }

    /// <summary>بعد نهاية الفترة: ما زاد من رسائلها بعد العد.</summary>
    private static async Task SettleAsync(DataTransaction tx, Subscription s, Contracts.Period period, DateTimeOffset now, CancellationToken ct)
    {
        if (await Steps.DoneAsync(tx, s.Id, "settlement", period.Start, 1, ct))
        {
            return;
        }

        await using var before = tx.Command("SELECT (detail->>'sms_billed')::numeric FROM commerce.billing_step WHERE subscription_id = $1 AND kind = 'count' AND period_start = $2", s.Id, period.Start);
        var messages = await MessagesAsync(tx, s, period, period.End, await before.ExecuteScalarAsync(ct) as decimal? ?? 0, ct);
        var invoice = await Invoices.IssueAsync(tx, s, "settlement", period.Start, period.End, Days.Of(now).AddDays(Pricing.DueDays), messages.Lines, now, ct);
        await Steps.RecordAsync(tx, s.Id, "settlement", period.Start, 1, invoice is null ? "nothing_due" : "invoiced", invoice?.Id,
            new { sms_used = messages.Used, sms_included = messages.Included, sms_billed = messages.Billed }, now, ct);
    }

    // ---------------------------------------------------------------- التجديد

    /// <summary>عرض قبل 60 يومًا بآخر قراءة، وفاتورة قبل 30 تستحق يوم التجديد، ثم فترة جديدة في يومها. من أوقف التجديد لا يصله منها شيء.</summary>
    private static async Task<Subscription> RenewAsync(TenantTransaction tx, Subscription s, DateTimeOffset now, CancellationToken ct)
    {
        var today = Days.Of(now);
        var end = s.End;
        if (s.Group && today < end)
        {
            await FollowSchoolsAsync(tx, s, now, ct);
        }

        if (s.Schools.Count == 0)
        {
            return s; // غادرتها مدارسها كلها: ينتهي العقد في يومه
        }

        if (s.Running && !s.CancelAtEnd && today >= end.AddDays(-RenewalOfferDays) && today < end && !await Steps.DoneAsync(tx, s.Id, "renewal_offer", end, 1, ct))
        {
            var next = await NextAsync(tx, s, today, null, ct);
            await Steps.RecordAsync(tx, s.Id, "renewal_offer", end, 1, "offered", null, new { quantity = next.Schools.Sum(x => x.Quantity), shares = next.Schools.ToDictionary(x => x.Tenant, x => x.Quantity) }, now, ct);
            await Notices.QueueAsync(tx, s.Id, "offer", "billing.renewal_offer", new Dictionary<string, string>
            {
                ["until"] = end.Text(),
                ["students"] = next.Schools.Sum(x => x.Quantity).ToString("#,##0", CultureInfo.InvariantCulture),
                ["amount"] = next.Price.Net.Text(),
            }, now, ct);
        }

        if (s.Running && !s.CancelAtEnd && today >= end.AddDays(-RenewalInvoiceDays) && !await Steps.DoneAsync(tx, s.Id, "installment", end, 1, ct))
        {
            var next = await NextAsync(tx, s, today, await OfferedAsync(tx, s, ct), ct);
            await Contracts.PeriodAsync(tx, s, end, next.Plan, next.Schools, s.Installments, now, ct);
            await Contracts.InstallmentAsync(tx, s, end, 1, end > today ? end : today.AddDays(Pricing.DueDays), [], now, ct);
        }

        if (today < end || (await Contracts.PeriodsAsync(tx, s.Id, ct)).FirstOrDefault(p => p.Start == end) is not { } period)
        {
            return s;
        }

        await tx.Command("""
            UPDATE commerce.subscription SET current_period_start = $2, current_period_end = $3, renews_on = $3, plan_id = $4, next_plan_id = NULL, next_quantity = NULL, version = version + 1 WHERE id = $1
            """, s.Id, period.Start, period.End, period.Plan).RunAsync(ct);
        s = await (await Subscription.LockAsync(tx, s.Id, ct))!.CommitToAsync(tx, period.Schools, ct);
        await Steps.RecordAsync(tx, s.Id, "renewed", period.Start, 1, "renewed", null, null, now, ct);
        await Entitlements.ApplyAsync(tx, s.Id, ct);
        return s;
    }

    /// <summary>فاتورة تجديد صدرت ثم تغيرت مدارس العقد قبل أن تُدفع: تُلغى، وتصدر بمدارسه الآن. وما دُفع يبقى كما دُفع.</summary>
    private static async Task FollowSchoolsAsync(TenantTransaction tx, Subscription s, DateTimeOffset now, CancellationToken ct)
    {
        if ((await Contracts.PeriodsAsync(tx, s.Id, ct)).FirstOrDefault(p => p.Start == s.End) is { } next && !next.Schools.Select(c => c.Tenant).ToHashSet().SetEquals(s.Schools.Select(c => c.Tenant))
            && await RenewalInvoiceAsync(tx, s, ct) is null or { Paid: 0, Clearance: "cleared" })
        {
            await WithdrawRenewalAsync(tx, s, "تغيّرت مدارس العقد قبل التجديد: يصدر بمدارسه الآن", "The schools in the contract changed before renewal: reissued", null, now, ct);
        }
    }

    internal sealed record Next(Guid Plan, IReadOnlyList<Covered> Schools, PeriodPrice Price);

    /// <summary>الفترة التالية كما ستُباع: ما طلبته المدرسة، وإلا ما عُرض عليها، وإلا آخر قراءة، وإلا العدد الحالي. وقبل يوم العد العدد المتعاقد عليه: ما زالت تُدخل طلابها.</summary>
    internal static async Task<Next> NextAsync(DataTransaction tx, Subscription s, DateOnly today, IReadOnlyList<Covered>? offered, CancellationToken ct)
    {
        var plan = s.NextPlan ?? s.Plan;
        var schools = offered ?? (today < s.Start.AddDays(Pricing.CountAfterDays) ? null : await ReadingsAsync(tx, s, today.AddDays(-30), today, ct)) ?? s.Schools;
        schools = [.. s.Schools.Select(c => schools.FirstOrDefault(o => o.Tenant == c.Tenant) ?? c)]; // العرض قد يسبق مدرسة انضمت أو غادرت
        if (schools.Any(c => c.Quantity < 1))
        {
            schools = s.Schools; // مدرسة لم تُدخل طلابها بعد: لا نجدد على صفر
        }

        if (s.NextQuantity is { } asked)
        {
            schools = schools.Count == 1 ? [schools[0] with { Quantity = asked }] : schools;
        }

        return new Next(plan, schools, Pricing.Apply(await Pricing.ListAsync(tx, plan, schools.Sum(c => c.Quantity), ct), await Pricing.DiscountAsync(tx, s.Id, s.End, ct)));
    }

    internal static async Task<IReadOnlyList<Covered>?> OfferedAsync(DataTransaction tx, Subscription s, CancellationToken ct)
    {
        await using var cmd = tx.Command("SELECT detail->>'shares' FROM commerce.billing_step WHERE subscription_id = $1 AND kind = 'renewal_offer' AND period_start = $2", s.Id, s.End);
        return await cmd.ExecuteScalarAsync(ct) is string shares
            ? [.. System.Text.Json.JsonSerializer.Deserialize<Dictionary<Guid, decimal>>(shares)!.Select(x => new Covered(x.Key, x.Value))] : null;
    }

    // ---------------------------------------------------------------- ما تطلبه المدرسة

    /// <summary>ترقية فورية: الفرق بين الخطتين عن الأشهر الباقية، بخصم الفترة نفسه. الفترة وقسطها الثاني كما بيعا.</summary>
    public static async Task<(int Months, PeriodPrice Price)> UpgradePriceAsync(DataTransaction tx, Subscription s, Guid plan, DateOnly today, CancellationToken ct)
    {
        var period = (await Contracts.PeriodsAsync(tx, s.Id, ct)).Single(p => p.Start == s.Start);
        var months = Pricing.MonthsLeft(s.Start, s.End, today);
        var difference = await Pricing.ListAsync(tx, plan, s.Sold, ct) - await Pricing.ListAsync(tx, s.Plan, s.Sold, ct);
        return difference <= 0 ? throw new BillingException("not_an_upgrade", "A smaller plan starts at renewal.")
            : (months, Pricing.Apply(Pricing.Round(difference * months / 12m), new Discount("", period.DiscountPercent, period.DiscountReason ?? "")));
    }

    public static async Task<IssuedInvoice?> UpgradeAsync(TenantTransaction tx, Subscription s, Guid plan, DateTimeOffset now, CancellationToken ct)
    {
        var today = Days.Of(now);
        if (s.State != "active" || s.Contract is null)
        {
            throw new BillingException("subscription_not_active", "Pay what is due before upgrading.");
        }

        if (s.Schools.Count == 0)
        {
            throw new BillingException("subscription_not_active", "No school is covered.");
        }

        var (months, price) = await UpgradePriceAsync(tx, s, plan, today, ct);
        await WithdrawRenewalAsync(tx, s, "ترقية قبل التجديد: يصدر بالخطة الجديدة", "Upgraded before renewal: reissued with the new plan", null, now, ct);
        var name = (await tx.Command("SELECT name->>'ar', name->>'en' FROM commerce.plan WHERE id = $1", plan).ListAsync(r => (Ar: r.GetString(0), En: r.GetString(1)), ct)).Single();
        var weights = s.Schools.Select(c => c.Quantity).ToList();
        var (list, off) = (Pricing.Split(price.List, weights), Pricing.Split(price.DiscountAmount, weights));
        var from = today > s.Start ? today : s.Start;
        var invoice = await Invoices.IssueAsync(tx, s, "upgrade", from, s.End, today.AddDays(Pricing.DueDays),
        [
            .. s.Schools.Select((c, i) => new BillLine(c.Tenant, "proration", $"ترقية إلى الخطة {name.Ar}: فرق السعر عن {months} من 12 شهرًا، {c.Quantity:0} طالب",
                $"Upgrade to the {name.En} plan: the difference for {months} of 12 months, {c.Quantity:0} students", from, s.End, c.Quantity, list[i])),
            .. s.Schools.Select((c, i) => new BillLine(c.Tenant, "discount", $"خصم {price.DiscountPercent:0.##}%: {price.DiscountReason}", $"Discount {price.DiscountPercent:0.##}%", from, s.End, 1, -off[i])),
        ], now, ct);
        await tx.Command("UPDATE commerce.subscription SET plan_id = $2, next_plan_id = NULL, version = version + 1 WHERE id = $1", s.Id, plan).RunAsync(ct);
        await Entitlements.ApplyAsync(tx, s.Id, ct);
        return invoice;
    }

    /// <summary>
    /// إيقاف التجديد أو العودة عنه قبل نهاية الفترة. فاتورة تجديد صدرت ولم يُدفع منها شيء تُلغى بإشعار دائن كامل، وتصدر من جديد إن عادت.
    /// </summary>
    public static async Task SetRenewalAsync(TenantTransaction tx, Subscription s, bool renew, Guid? by, DateTimeOffset now, CancellationToken ct)
    {
        if (!s.Running || s.Contract is null || Days.Of(now) >= s.End)
        {
            throw new BillingException("subscription_not_active", "There is nothing to renew.");
        }

        if (!renew)
        {
            await WithdrawRenewalAsync(tx, s, "إيقاف التجديد قبل بدايته", "Renewal cancelled before it started", by, now, ct);
        }

        await tx.Command("UPDATE commerce.subscription SET cancel_at_period_end = $2, version = version + 1 WHERE id = $1", s.Id, !renew).RunAsync(ct);
    }

    /// <summary>ما تطلبه للسنة التالية: خطة أو عدد. فاتورة تجديد صدرت بغيره تُلغى وتصدر به.</summary>
    public static async Task PlanNextAsync(TenantTransaction tx, Subscription s, Guid? plan, decimal? quantity, Guid? by, DateTimeOffset now, CancellationToken ct)
    {
        if (!s.Running || s.Contract is null || Days.Of(now) >= s.End)
        {
            throw new BillingException("subscription_not_active", "There is nothing to renew.");
        }

        await WithdrawRenewalAsync(tx, s, "تعديل التجديد بطلب المدرسة", "Renewal changed at the school's request", by, now, ct);
        await tx.Command("UPDATE commerce.subscription SET next_plan_id = $2, next_quantity = $3, version = version + 1 WHERE id = $1", s.Id, Sql.Null(plan == s.Plan ? null : plan), Sql.Null(quantity)).RunAsync(ct);
    }

    internal sealed record RenewalInvoice(Guid Id, decimal Paid, string Clearance);

    /// <summary>فاتورة الفترة التالية إن صدرت.</summary>
    internal static async Task<RenewalInvoice?> RenewalInvoiceAsync(DataTransaction tx, Subscription s, CancellationToken ct) => (await tx.Command("""
        SELECT i.id, i.amount_paid, i.e_invoice_status FROM commerce.billing_step b JOIN commerce.saas_invoice i ON i.id = b.invoice_id
        WHERE b.subscription_id = $1 AND b.kind = 'installment' AND b.period_start = $2
        """, s.Id, s.End).ListAsync(r => new RenewalInvoice(r.GetGuid(0), r.GetDecimal(1), r.GetString(2)), ct)).FirstOrDefault();

    private static async Task WithdrawRenewalAsync(TenantTransaction tx, Subscription s, string reason, string reasonEn, Guid? by, DateTimeOffset now, CancellationToken ct)
    {
        if (await RenewalInvoiceAsync(tx, s, ct) is { } issued)
        {
            await (issued.Paid > 0 ? throw new BillingException("renewal_paid", "The renewal is already paid; contact us to cancel it.")
                : Invoices.CreditAsync(tx, issued.Id, null, reason, reasonEn, by, now, ct));
        }

        await tx.Command("DELETE FROM commerce.billing_step WHERE subscription_id = $1 AND kind = 'installment' AND period_start = $2", s.Id, s.End).RunAsync(ct);
        await tx.Command("DELETE FROM commerce.subscription_period WHERE subscription_id = $1 AND starts_on = $2", s.Id, s.End).RunAsync(ct);
    }

    [LoggerMessage(Level = LogLevel.Error, Message = "Billing of subscription {Subscription} failed; it will be tried again.")]
    private static partial void LogFailed(ILogger logger, Guid subscription, Exception exception);

    [LoggerMessage(Level = LogLevel.Error, Message = "Subscription {Subscription} has no usage reading around {Day}; the count is waiting.")]
    private static partial void LogNoReading(ILogger logger, Guid subscription, DateOnly day);
}
