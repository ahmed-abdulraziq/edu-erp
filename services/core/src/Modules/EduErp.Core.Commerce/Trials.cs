using EduErp.Core.Commerce.Billing;
using EduErp.Core.Contracts;
using EduErp.Platform.Data;

namespace EduErp.Core.Commerce;

/// <summary>
/// التجربة: كل ميزات الخطة ثلاثين يومًا وبحدود التجربة، حتى العقد الأول. المدرسة نفسها وفريقنا يبدآنها بالخطوات نفسها.
/// </summary>
internal sealed class Trials : ITrialStarter
{
    public async Task<(int Days, int Students)> TermsAsync(DataTransaction transaction, string plan, CancellationToken cancellationToken = default) =>
        (await transaction.Command("""
            SELECT (lifecycle_policy->>'trial_days')::int, (lifecycle_policy->>'trial_students')::int FROM commerce.plan
            WHERE product = 'sis' AND code = $1 AND status = 'published' ORDER BY plan_version DESC LIMIT 1
            """, plan).ListAsync(r => (r.GetInt32(0), r.GetInt32(1)), cancellationToken)).Single();

    public async Task<TrialOutcome> StartAsync(TenantTransaction transaction, NewTrial trial, CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(transaction);
        ArgumentNullException.ThrowIfNull(trial);
        var (tx, tenant, ct) = (transaction, transaction.Tenant.Value, cancellationToken);
        var school = (await tx.Command("""
            SELECT o.id, COALESCE(o.name->>'ar', o.name->>'en'),
                   EXISTS (SELECT 1 FROM commerce.subscription_coverage c WHERE c.tenant_id = t.id AND c.product = 'sis' AND (c.valid_to IS NULL OR c.valid_to > current_date))
            FROM org.tenant t JOIN org.organization o ON o.id = t.organization_id WHERE t.id = $1 AND o.kind = 'school'
            """, tenant).ListAsync(r => (Organization: r.GetGuid(0), Name: r.GetString(1), Subscribed: r.GetBoolean(2)), ct)).FirstOrDefault();
        if (school.Name is null)
        {
            return new TrialOutcome("not_found");
        }

        if (school.Subscribed)
        {
            return new TrialOutcome("already_subscribed");
        }

        // السجل التجاري لتجربة واحدة، ولا يبدأ به تجربة من تعاقد معنا من قبل
        if (trial.Registration is { } registration && await tx.Command("""
            INSERT INTO commerce.trial_registration (commercial_registration, tenant_id)
            SELECT $1, $2 WHERE NOT EXISTS (SELECT 1 FROM commerce.customer_account WHERE billing_address->>'commercial_registration' = $1)
            ON CONFLICT DO NOTHING
            """, registration, tenant).RunAsync(ct) == 0)
        {
            return new TrialOutcome("registration_used");
        }

        if (await Billing.Contracts.PlanAsync(tx, "sis", trial.Plan, ct) is not { } plan)
        {
            return new TrialOutcome("unknown_plan");
        }

        var started = (await tx.Command("""
            WITH account AS (
                INSERT INTO commerce.customer_account (organization_id, billing_name, billing_address, currency) VALUES ($1, $2, '{}', 'SAR') RETURNING id
            ), sub AS (
                INSERT INTO commerce.subscription (customer_account_id, product, plan_id, state, state_reason, lifecycle_policy, current_period_start, current_period_end, committed_quantity)
                SELECT account.id, 'sis', p.id, 'trial', $5, p.lifecycle_policy, current_date, current_date + (p.lifecycle_policy->>'trial_days')::int, $4
                FROM account, commerce.plan p WHERE p.id = $3 RETURNING id, current_period_end, (lifecycle_policy->>'trial_students')::int AS limit
            ), history AS (
                INSERT INTO commerce.subscription_state_history (subscription_id, from_state, to_state, reason, actor_person_id) SELECT id, NULL, 'trial', $5, $6 FROM sub
            ), coverage AS (
                INSERT INTO commerce.subscription_coverage (subscription_id, tenant_id, product, source, valid_from) SELECT id, $7, 'sis', 'own', current_date FROM sub
            )
            SELECT id, current_period_end, "limit" FROM sub
            """, school.Organization, school.Name, plan, (decimal)trial.Students, trial.Reason, Sql.Null(trial.By), tenant)
            .ListAsync(r => new TrialOutcome(null, r.GetGuid(0), r.GetFieldValue<DateOnly>(1), r.GetInt32(2)), ct)).Single();
        await Entitlements.ApplyAsync(tx, started.Subscription, ct);
        return started;
    }
}
