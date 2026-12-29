using EduErp.Core.Contracts;
using EduErp.Platform;
using EduErp.Platform.Data;

namespace EduErp.Core.Commerce.Billing;

/// <summary>
/// مدرسة مرتبطة بالمجموعة وموقعها من عقدها. Status: covered يغطيها، أو own_contract لها عقدها القائم فلا تدخل فيه، أو open يصح ضمها الآن.
/// </summary>
internal sealed record GroupMember(Guid TenantId, string ShortCode, LocalizedText Name, string Status, decimal? Enrolled, decimal? Expected, DateOnly? OwnContractUntil);

/// <summary>انضمام مدرسة أثناء السنة: فرق السعر على المجموع الجديد عن الأشهر الباقية. صفر: مكان مدفوع تركته مدرسة غادرت.</summary>
internal sealed record JoinOffer(decimal Students, decimal TotalBefore, decimal TotalAfter, int MonthsLeft, decimal Net, decimal Tax, decimal Total);

/// <summary>
/// عقد المجموعة: حساب باسمها، واشتراك واحد يغطي مدارسها، وسعره على مجموع طلابها. المدرسة ذات العقد القائم تبقى على عقدها ولا تدخل في المجموع.
/// </summary>
internal static class GroupContracts
{
    public static async Task<IReadOnlyList<GroupMember>> MembersAsync(DataTransaction tx, Guid group, CancellationToken ct) => await tx.Command("""
        SELECT v.school_tenant_id, o.short_code, o.name::text, c.source = 'group', s.contract_id IS NOT NULL AND s.state_reason <> 'ended' AND s.state <> 'terminated', s.current_period_end,
               (SELECT u.value FROM commerce.usage_snapshot u WHERE u.tenant_id = v.school_tenant_id AND u.metric = 'enrolled_students' ORDER BY u.measured_on DESC LIMIT 1), c.committed_quantity, s.committed_quantity
        FROM org.v_group_school v JOIN org.organization o ON o.id = v.school_org_id
        LEFT JOIN commerce.subscription_coverage c ON c.tenant_id = v.school_tenant_id AND c.product = 'sis' AND c.valid_to IS NULL
        LEFT JOIN commerce.subscription s ON s.id = c.subscription_id
        WHERE v.group_tenant_id = $1 ORDER BY v.valid_from, o.short_code
        """, group).ListAsync(r =>
    {
        var covered = r.Value<bool>(3) ?? false;
        var own = !covered && (r.Value<bool>(4) ?? false);
        return new GroupMember(r.GetGuid(0), r.GetString(1), r.Text(2), covered ? "covered" : own ? "own_contract" : "open", r.Value<decimal>(6), r.Value<decimal>(7) ?? r.Value<decimal>(8), own ? r.Value<DateOnly>(5) : null);
    }, ct);

    /// <summary>حساب مستأجر المعاملة، ويُنشأ إن لم يكن له.</summary>
    public static async Task<Guid> AccountAsync(TenantTransaction tx, CancellationToken ct) => (await tx.Command("""
        WITH mine AS (SELECT t.organization_id AS org, COALESCE(o.name->>'ar', o.name->>'en') AS name FROM org.tenant t JOIN org.organization o ON o.id = t.organization_id WHERE t.id = $1),
             known AS (SELECT a.id FROM commerce.customer_account a JOIN mine ON mine.org = a.organization_id ORDER BY a.created_at DESC, a.id LIMIT 1),
             made AS (INSERT INTO commerce.customer_account (organization_id, billing_name, billing_address, currency) SELECT org, name, '{}', 'SAR' FROM mine WHERE NOT EXISTS (SELECT 1 FROM known) RETURNING id)
        SELECT id FROM known UNION ALL SELECT id FROM made
        """, tx.Tenant.Value).ListAsync(r => r.GetGuid(0), ct)).Single();

    /// <summary>العقد الأول، أو عقد جديد بعد انتهاء ما قبله. معاملته في مستأجر المجموعة.</summary>
    public static async Task<(Guid Subscription, IReadOnlyList<Guid> Joined)> SignAsync(
        TenantTransaction tx, Guid plan, ContractTerms terms, IReadOnlyList<Covered> schools, IReadOnlyList<Guid> setups, string? documentRef, Guid? by, DateTimeOffset now, CancellationToken ct)
    {
        var members = await LockedMembersAsync(tx, ct);
        Check(members, schools);
        if (members.FirstOrDefault(m => m.Status == "covered" && schools.All(s => s.Tenant != m.TenantId)) is { } forgotten)
        {
            throw new BillingException("school_missing", $"{forgotten.ShortCode} is covered now: include it, or let it leave the group first.");
        }

        var account = await AccountAsync(tx, ct);
        await using (var ready = tx.Command("SELECT billing_address ? 'commercial_registration' FROM commerce.customer_account WHERE id = $1", account))
        {
            if (await ready.ExecuteScalarAsync(ct) is not true)
            {
                throw new BillingException("billing_details_missing", "The tax invoice needs the group's registered name and address.");
            }
        }

        var id = await SubscriptionReader.OwnAsync(tx, tx.Tenant.Value, ct);
        if (id is null)
        {
            id = Guid.CreateVersion7();
            await tx.Command("""
                INSERT INTO commerce.subscription (id, customer_account_id, product, plan_id, state, state_reason, lifecycle_policy, current_period_start, current_period_end)
                SELECT $1, $2, 'sis', p.id, 'trial', $4, p.lifecycle_policy, $5, $6 FROM commerce.plan p WHERE p.id = $3
                """, id.Value, account, plan, Subscription.New, terms.StartsOn, terms.StartsOn.AddYears(1)).RunAsync(ct);
        }

        var joined = new List<Guid>();
        foreach (var school in schools.Where(s => members.Single(m => m.TenantId == s.Tenant).Status != "covered"))
        {
            await CoverAsync(tx, id.Value, school, by, now, ct);
            joined.Add(school.Tenant);
        }

        await Contracts.SignAsync(tx, id.Value, plan, terms, schools, setups, documentRef, by, now, ct);
        return (id.Value, joined);
    }

    /// <summary>يقفل عقد المجموعة قبل قراءة مدارسه: توقيعان معًا يمران بالترتيب.</summary>
    private static async Task<IReadOnlyList<GroupMember>> LockedMembersAsync(TenantTransaction tx, CancellationToken ct)
    {
        await tx.Command("SELECT pg_advisory_xact_lock(hashtext('group_contract'), hashtext($1))", tx.Tenant.ToString()).RunAsync(ct);
        return await MembersAsync(tx, tx.Tenant.Value, ct);
    }

    private static void Check(IReadOnlyList<GroupMember> members, IReadOnlyList<Covered> schools)
    {
        foreach (var school in schools)
        {
            var member = members.FirstOrDefault(m => m.TenantId == school.Tenant) ?? throw new BillingException("school_not_linked", "Link the school to the group first.");
            if (member.Status == "own_contract")
            {
                throw new BillingException("school_has_contract", $"{member.ShortCode} keeps its own contract until {member.OwnContractUntil:yyyy-MM-dd}.");
            }
        }
    }

    /// <summary>تنتقل المدرسة من تجربتها أو اشتراكها المنتهي إلى عقد المجموعة. بياناتها كما هي، وما تجرّبت به يُحذف كما في أول عقد لأي مدرسة.</summary>
    private static async Task CoverAsync(TenantTransaction tx, Guid subscription, Covered school, Guid? by, DateTimeOffset now, CancellationToken ct)
    {
        var today = Days.Of(now);
        foreach (var id in await tx.Command("SELECT subscription_id FROM commerce.subscription_coverage WHERE tenant_id = $1 AND product = 'sis' AND valid_to IS NULL FOR UPDATE", school.Tenant).ListAsync(r => r.GetGuid(0), ct))
        {
            var own = (await Subscription.LockAsync(tx, id, ct))!;
            await EndCoverageAsync(tx, id, school.Tenant, today, ct);
            await tx.Command("UPDATE commerce.saas_order SET status = 'replaced' WHERE subscription_id = $1 AND status = 'open'", id).RunAsync(ct);
            if (own.State != "terminated")
            {
                await Lifecycle.MoveAsync(tx, own, "terminated", "covered", by, now, ct);
                await Notices.QueueAsync(tx, id, "state_changed", Notices.Covered, new Dictionary<string, string>(), now, ct);
            }
        }

        await tx.Command("INSERT INTO commerce.subscription_coverage (subscription_id, tenant_id, product, source, valid_from, committed_quantity) VALUES ($1, $2, 'sis', 'group', $3, $4)", subscription, school.Tenant, today, school.Quantity).RunAsync(ct);
    }

    /// <summary>تنتهي التغطية في يومها. وما بدأ اليوم نفسه لم يكن.</summary>
    public static async Task EndCoverageAsync(DataTransaction tx, Guid subscription, Guid school, DateOnly today, CancellationToken ct)
    {
        await tx.Command("DELETE FROM commerce.subscription_coverage WHERE subscription_id = $1 AND tenant_id = $2 AND valid_to IS NULL AND valid_from >= $3", subscription, school, today).RunAsync(ct);
        await tx.Command("UPDATE commerce.subscription_coverage SET valid_to = $3 WHERE subscription_id = $1 AND tenant_id = $2 AND valid_to IS NULL", subscription, school, today).RunAsync(ct);
    }

    // ---------------------------------------------------------------- مدرسة تنضم أثناء السنة

    private static async Task<(Subscription Subscription, JoinOffer Offer, decimal List, decimal Off)> JoinPriceAsync(TenantTransaction tx, Covered school, DateOnly today, CancellationToken ct)
    {
        Check(await LockedMembersAsync(tx, ct), [school]);
        var s = await SubscriptionReader.OwnAsync(tx, tx.Tenant.Value, ct) is { } id ? await Subscription.LockAsync(tx, id, ct) : null;
        if (s is not { State: "active", Contract: not null } || today >= s.End)
        {
            throw new BillingException("subscription_not_active", "The group has no running contract, or has something to pay first.");
        }

        if (s.Schools.Any(c => c.Tenant == school.Tenant))
        {
            throw new BillingException("already_covered", "The contract already covers this school.");
        }

        if (await BillingEngine.RenewalInvoiceAsync(tx, s, ct) is { Paid: > 0 })
        {
            throw new BillingException("renewal_paid", "Next year is already paid: the school joins on its first day.");
        }

        // ما بيع عن السنة يبقى للمجموعة: مدرسة غادرت تركت مكانًا مدفوعًا
        var total = s.Quantity + school.Quantity;
        var period = (await Contracts.PeriodsAsync(tx, s.Id, ct)).Single(p => p.Start == s.Start);
        var months = Pricing.MonthsLeft(s.Start, s.End, today);
        var difference = total <= s.Sold ? 0 : await Pricing.ListAsync(tx, s.Plan, total, ct) - await Pricing.ListAsync(tx, s.Plan, s.Sold, ct);
        var price = Pricing.Apply(Pricing.Round(difference * months / 12m), new Discount("", period.DiscountPercent, period.DiscountReason ?? ""));
        return (s, new JoinOffer(school.Quantity, s.Quantity, total, months, price.Net, Pricing.Tax(price.Net), price.Net + Pricing.Tax(price.Net)), price.List, price.DiscountAmount);
    }

    public static async Task<JoinOffer> JoinOfferAsync(TenantTransaction tx, Covered school, DateTimeOffset now, CancellationToken ct) => (await JoinPriceAsync(tx, school, Days.Of(now), ct)).Offer;

    public static async Task<Guid> JoinAsync(TenantTransaction tx, Covered school, Guid? by, DateTimeOffset now, CancellationToken ct)
    {
        var today = Days.Of(now);
        var (s, offer, list, off) = await JoinPriceAsync(tx, school, today, ct);
        await CoverAsync(tx, s.Id, school, by, now, ct);
        await tx.Command("UPDATE commerce.subscription SET committed_quantity = $2, version = version + 1 WHERE id = $1", s.Id, Math.Max(s.Sold, offer.TotalAfter)).RunAsync(ct);
        var from = today > s.Start ? today : s.Start;
        var percent = list == 0 ? 0 : off * 100 / list;
        await Invoices.IssueAsync(tx, s, "school_added", from, s.End, today.AddDays(Pricing.DueDays),
        [
            new BillLine(school.Tenant, "proration", $"انضمام إلى العقد بعدد {school.Quantity:0} طالب: فرق السعر عن {offer.MonthsLeft} من 12 شهرًا", $"Joined the contract with {school.Quantity:0} students: the difference for {offer.MonthsLeft} of 12 months",
                from, s.End, school.Quantity, list),
            new BillLine(school.Tenant, "discount", $"خصم {percent:0.##}%", $"Discount {percent:0.##}%", from, s.End, 1, -off),
        ], now, ct);
        return s.Id;
    }
}

/// <summary>المدرسة تغادر مجموعتها: لا يغطيها عقدها من اليوم، ولها اشتراك باسمها يعمل كاملًا مدة السماح حتى توقع عقدها.</summary>
internal sealed class GroupCoverage : IGroupCoverage
{
    public Task<bool> LeaveAsync(TenantTransaction transaction, Guid? by, CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(transaction);
        return LeaveAsync(transaction, by, DateTimeOffset.UtcNow, cancellationToken);
    }

    internal static async Task<bool> LeaveAsync(TenantTransaction tx, Guid? by, DateTimeOffset now, CancellationToken ct)
    {
        var school = tx.Tenant.Value;
        var today = Days.Of(now);
        var covered = (await tx.Command("""
            SELECT c.subscription_id, s.plan_id, COALESCE(c.committed_quantity, 1), (p.lifecycle_policy->>'grace_days')::int FROM commerce.subscription_coverage c JOIN commerce.subscription s ON s.id = c.subscription_id JOIN commerce.plan p ON p.id = s.plan_id
            WHERE c.tenant_id = $1 AND c.product = 'sis' AND c.valid_to IS NULL AND c.source = 'group' FOR UPDATE OF c, s
            """, school).ListAsync(r => (Subscription: r.GetGuid(0), Plan: r.GetGuid(1), Students: r.GetDecimal(2), Grace: r.GetInt32(3)), ct)).Select(c => ((Guid Subscription, Guid Plan, decimal Students, int Grace)?)c).FirstOrDefault();
        if (covered is not { } was)
        {
            return false; // لها عقدها، أو لم تشترك بعد
        }

        await GroupContracts.EndCoverageAsync(tx, was.Subscription, school, today, ct);
        var id = Guid.CreateVersion7();
        await tx.Command("""
            INSERT INTO commerce.subscription (id, customer_account_id, product, plan_id, state, state_reason, state_since, live_since, lifecycle_policy, current_period_start, current_period_end, committed_quantity)
            SELECT $1, $2, 'sis', p.id, 'grace', 'ended', $4, $4, p.lifecycle_policy, $5, $6, $7 FROM commerce.plan p WHERE p.id = $3
            """, id, await GroupContracts.AccountAsync(tx, ct), was.Plan, now.ToUniversalTime(), today, today.AddDays(was.Grace), was.Students).RunAsync(ct);
        await tx.Command("INSERT INTO commerce.subscription_state_history (subscription_id, from_state, to_state, reason, occurred_at, actor_person_id) VALUES ($1, NULL, 'grace', 'left_group', $2, $3)", id, now.ToUniversalTime(), Sql.Null(by)).RunAsync(ct);
        await tx.Command("INSERT INTO commerce.subscription_coverage (subscription_id, tenant_id, product, source, valid_from) VALUES ($1, $2, 'sis', 'own', $3)", id, school, today).RunAsync(ct);
        await Entitlements.ApplyAsync(tx, id, ct);
        await Notices.QueueAsync(tx, id, "state_changed", Notices.LeftGroup, new Dictionary<string, string> { ["until"] = today.AddDays(was.Grace).Text() }, now, ct);
        return true;
    }
}
