using EduErp.Platform.Data;

namespace EduErp.Core.Commerce.Billing;

/// <summary>مدرسة يغطيها الاشتراك، ونصيبها من العدد الملتزم. Since أول يوم لها فيه.</summary>
internal sealed record Covered(Guid Tenant, decimal Quantity, DateOnly? Since = null);

/// <summary>مدد المراحل كما اتُّفق عليها في العقد، لا كما صارت في الخطة بعده.</summary>
internal sealed record LifecyclePolicy(int Grace, int ReadOnly, int Suspended, int Retention, int TrialStudents, int TrialMessages);

/// <summary>
/// اشتراك مقفل لمعاملة. StateSince بيوم الرياض، وEnd غير داخل: أول يوم في الفترة التالية. Sold ما بيع عن هذه الفترة: لا ينقص بمغادرة مدرسة من عقد
/// المجموعة، فمكانها المدفوع لأختها. وGroup صاحب الحساب مجموعة، وOwner مستأجره.
/// </summary>
internal sealed record Subscription(
    Guid Id, Guid Account, string Product, Guid Plan, string PlanCode, string State, string StateReason, DateOnly StateSince, LifecyclePolicy Policy,
    DateOnly Start, DateOnly End, int Installments, bool CancelAtEnd, Guid? NextPlan, decimal? NextQuantity, DateOnly? HoldUntil, Guid? Contract, IReadOnlyList<Covered> Schools,
    decimal Sold, bool Group, Guid Owner, bool Live)
{
    public decimal Quantity => Schools.Sum(s => s.Quantity);

    /// <summary>يعمل كاملًا: تصدر له فواتير ويُجدد. وما بعد السماح لا تتراكم عليه فواتير جديدة.</summary>
    public bool Running => State is "active" or "grace";

    /// <summary>تجربة، أو عقد انتهى ولم يُجدد: يصح عليه عقد جديد.</summary>
    public bool Signable => State != "terminated" && (State == "trial" || StateReason == "ended");

    /// <summary>سبب اشتراك أُنشئ لتوقيع عقده في المعاملة نفسها: لم يسبقه حال.</summary>
    public const string New = "new";

    /// <summary>اشتراك مدرسة غادرت مجموعتها ولم توقع عقدها بعد: ليس تجربة، ولا عقد له.</summary>
    public bool LeftGroup => Live && Contract is null;

    public DateOnly StageEnds(int days) => StateSince.AddDays(days) is var ends && HoldUntil >= ends ? HoldUntil.Value.AddDays(1) : ends;

    public static async Task<Subscription?> LockAsync(DataTransaction tx, Guid id, CancellationToken ct)
    {
        await using (var cmd = tx.Command("SELECT 1 FROM commerce.subscription WHERE id = $1 FOR UPDATE", id))
        {
            if (await cmd.ExecuteScalarAsync(ct) is null)
            {
                return null;
            }
        }

        return await ReadAsync(tx, id, ct);
    }

    /// <summary>للعرض: بلا قفل، فلا تنتظر صفحة المدرسة المحرك ولا ينتظرها.</summary>
    public static async Task<Subscription?> ReadAsync(DataTransaction tx, Guid id, CancellationToken ct)
    {
        var schools = await tx.Command("""
            SELECT c.tenant_id, COALESCE(c.committed_quantity, s.committed_quantity, 1), c.valid_from
            FROM commerce.subscription_coverage c JOIN commerce.subscription s ON s.id = c.subscription_id
            WHERE c.subscription_id = $1 AND c.valid_to IS NULL ORDER BY c.valid_from, c.id
            """, id).ListAsync(r => new Covered(r.GetGuid(0), r.GetDecimal(1), r.GetFieldValue<DateOnly>(2)), ct);
        return (await tx.Command("""
            SELECT s.customer_account_id, s.product::text, s.plan_id, p.code, s.state::text, s.state_reason, (s.state_since AT TIME ZONE 'Asia/Riyadh')::date,
                   (s.lifecycle_policy->>'grace_days')::int, (s.lifecycle_policy->>'read_only_days')::int, (s.lifecycle_policy->>'suspended_days')::int, (s.lifecycle_policy->>'retention_days')::int,
                   s.current_period_start, s.current_period_end, s.installments, s.cancel_at_period_end, s.next_plan_id, s.next_quantity, s.hold_until, s.contract_id,
                   COALESCE((s.lifecycle_policy->>'trial_students')::int, 100), COALESCE((s.lifecycle_policy->>'trial_sms_parts')::int, 100),
                   s.committed_quantity, o.kind = 'education_group', t.id, s.live_since IS NOT NULL
            FROM commerce.subscription s JOIN commerce.plan p ON p.id = s.plan_id JOIN commerce.customer_account a ON a.id = s.customer_account_id
            JOIN org.organization o ON o.id = a.organization_id JOIN org.tenant t ON t.organization_id = o.id WHERE s.id = $1
            """, id).ListAsync(r => new Subscription(id, r.GetGuid(0), r.GetString(1), r.GetGuid(2), r.GetString(3), r.GetString(4), r.GetString(5), r.GetFieldValue<DateOnly>(6),
                new LifecyclePolicy(r.GetInt32(7), r.GetInt32(8), r.GetInt32(9), r.GetInt32(10), r.GetInt32(19), r.GetInt32(20)), r.GetFieldValue<DateOnly>(11), r.GetFieldValue<DateOnly>(12), r.GetInt16(13), r.GetBoolean(14),
                r.IsDBNull(15) ? null : r.GetGuid(15), r.IsDBNull(16) ? null : r.GetDecimal(16), r.IsDBNull(17) ? null : r.GetFieldValue<DateOnly>(17), r.IsDBNull(18) ? null : r.GetGuid(18), schools,
                r.Value<decimal>(21) ?? schools.Sum(c => c.Quantity), r.GetBoolean(22), r.GetGuid(23), r.GetBoolean(24)), ct)).FirstOrDefault();
    }

    /// <summary>يبدّل العدد الملتزم، لكل مدرسة ومجموعًا. مدرسة بيعت لها الفترة ثم غادرت تبقى في المجموع وحده.</summary>
    public async Task<Subscription> CommitToAsync(DataTransaction tx, IReadOnlyList<Covered> schools, CancellationToken ct)
    {
        await tx.Command("UPDATE commerce.subscription SET committed_quantity = $2, version = version + 1 WHERE id = $1", Id, schools.Sum(s => s.Quantity)).RunAsync(ct);
        foreach (var school in schools)
        {
            await tx.Command("UPDATE commerce.subscription_coverage SET committed_quantity = $3 WHERE subscription_id = $1 AND tenant_id = $2 AND valid_to IS NULL", Id, school.Tenant, school.Quantity).RunAsync(ct);
        }

        return this with { Sold = schools.Sum(s => s.Quantity), Schools = [.. Schools.Select(c => schools.FirstOrDefault(s => s.Tenant == c.Tenant) is { } now ? c with { Quantity = now.Quantity } : c)] };
    }
}

/// <summary>كل خطوة فوترة مرة واحدة لكل فترة: مفتاح الجدول يضمنها، لا ذاكرة المحرك.</summary>
internal static class Steps
{
    public static async Task<bool> DoneAsync(DataTransaction tx, Guid subscription, string kind, DateOnly period, int seq, CancellationToken ct)
    {
        await using var cmd = tx.Command("SELECT 1 FROM commerce.billing_step WHERE subscription_id = $1 AND kind = $2 AND period_start = $3 AND seq = $4", subscription, kind, period, (short)seq);
        return await cmd.ExecuteScalarAsync(ct) is not null;
    }

    public static Task RecordAsync(DataTransaction tx, Guid subscription, string kind, DateOnly period, int seq, string outcome, Guid? invoice, object? detail, DateTimeOffset now, CancellationToken ct) =>
        tx.Command("INSERT INTO commerce.billing_step (subscription_id, kind, period_start, seq, outcome, invoice_id, detail, done_at) VALUES ($1, $2, $3, $4, $5, $6, $7, $8)",
            subscription, kind, period, (short)seq, outcome, Sql.Null(invoice), Sql.JsonOf(detail ?? new { }), now.ToUniversalTime()).RunAsync(ct);
}
