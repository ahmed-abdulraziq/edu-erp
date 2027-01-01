using EduErp.Platform.Data;

namespace EduErp.Core.Commerce.Billing;

/// <summary>ما تأخر من فواتير الاشتراك المعتمدة، وأول ما يستحق مما بقي. ما لم تعتمده الهيئة لم تره المدرسة، فلا يؤخرها.</summary>
internal sealed record Debt(decimal Overdue, DateOnly? NextDue, decimal Unpaid);

/// <summary>
/// مراحل الاشتراك: عامل، ثم سماح، ثم قراءة فقط، ثم تعليق، ثم إنهاء تُحفظ بعده البيانات مدتها. السداد يعيده من أي مرحلة قبل الحذف،
/// وما انتهى عقده لا يعيده إلا عقد جديد. لا يُحذف شيء هنا: الحذف بشخصين.
/// </summary>
internal static class Lifecycle
{
    public static async Task<Debt> DebtAsync(DataTransaction tx, Subscription subscription, DateOnly today, CancellationToken ct) =>
        (await tx.Command("""
            SELECT coalesce(sum(i.outstanding) FILTER (WHERE i.due_on < $3), 0), min(i.due_on) FILTER (WHERE i.due_on >= $3), coalesce(sum(i.outstanding), 0)
            FROM commerce.saas_invoice i
            WHERE i.customer_account_id = $1 AND i.status IN ('issued', 'partially_paid', 'overdue') AND i.outstanding > 0 AND i.e_invoice_status = 'cleared'
              AND EXISTS (SELECT 1 FROM commerce.saas_invoice_line l WHERE l.invoice_id = i.id AND l.subscription_id = $2)
            """, subscription.Account, subscription.Id, today).ListAsync(r => new Debt(r.GetDecimal(0), r.Value<DateOnly>(1), r.GetDecimal(2)), ct)).Single();

    /// <summary>ينقل المرحلة: التاريخ، والصلاحيات في كل منتج، ومن يُبلَّغ. الرسالة الأولى للمرحلة منها، والتذكير بعدها من المحرك.</summary>
    public static async Task<Subscription> MoveAsync(TenantTransaction tx, Subscription subscription, string to, string reason, Guid? by, DateTimeOffset now, CancellationToken ct)
    {
        var stateReason = to is "active" ? "contract" : reason;
        if (subscription.State != to)
        {
            await tx.Command("""
                INSERT INTO commerce.subscription_state_history (subscription_id, from_state, to_state, reason, occurred_at, actor_person_id)
                VALUES ($1, $2::commerce.lifecycle_state, $3::commerce.lifecycle_state, $4, $5, $6)
                """, subscription.Id, Sql.Null(subscription.StateReason == Subscription.New ? null : subscription.State), to, reason, now.ToUniversalTime(), Sql.Null(by)).RunAsync(ct);
        }

        await tx.Command("""
            UPDATE commerce.subscription SET state = $2::commerce.lifecycle_state, state_reason = $3, version = version + 1,
                   state_since = CASE WHEN state = $2::commerce.lifecycle_state THEN state_since ELSE $4 END,
                   live_since = CASE WHEN $2 = 'active' THEN COALESCE(live_since, $4) ELSE live_since END,
                   hold_until = CASE WHEN $2 = 'active' THEN NULL ELSE hold_until END, hold_reason = CASE WHEN $2 = 'active' THEN NULL ELSE hold_reason END
            WHERE id = $1
            """, subscription.Id, to, stateReason, now.ToUniversalTime()).RunAsync(ct);
        await Entitlements.ApplyAsync(tx, subscription.Id, ct); // مدارس المجموعة الأخرى يلحقها المحرك في الدور نفسه
        return (await Subscription.LockAsync(tx, subscription.Id, ct))!;
    }

    /// <summary>انتقال واحد على الأكثر في الدور.</summary>
    public static async Task<Subscription> StepAsync(TenantTransaction tx, Subscription s, DateTimeOffset now, CancellationToken ct)
    {
        var today = Days.Of(now);
        var debt = await DebtAsync(tx, s, today, ct);
        async Task<Subscription> To(string state, string reason, string? template, int lasts)
        {
            var moved = await MoveAsync(tx, s, state, reason, null, now, ct);
            if (template is not null)
            {
                await Notices.QueueAsync(tx, s.Id, "state_changed", template, new Dictionary<string, string>
                {
                    ["amount"] = debt.Overdue.Text(),
                    ["until"] = moved.StageEnds(lasts).Text(),
                    ["days"] = $"{s.Policy.Retention}",
                }, now, ct);
            }

            if (s.Group && state is "read_only" or "suspended" or "cancelled")
            {
                await Notices.QueueAsync(tx, s.Id, "state_changed", Notices.GroupStage, new Dictionary<string, string> { ["until"] = moved.StageEnds(lasts).Text() }, now, ct);
            }

            return moved;
        }

        switch (s.State)
        {
            case "trial" when today >= s.End:
                return await To("read_only", "ended", "billing.read_only", s.Policy.ReadOnly);
            case "grace" when s.LeftGroup: // غادرت مجموعتها: مهلة كاملة حتى تشترك وحدها
                return today >= s.StageEnds(s.Policy.Grace) ? await To("read_only", "ended", "billing.read_only", s.Policy.ReadOnly) : s;
            case "active" or "grace" when today >= s.End: // لا فترة تالية: أُوقف التجديد
                return await To("read_only", "ended", "billing.read_only", s.Policy.ReadOnly);
            case "active" when debt.Overdue > 0 && !(s.HoldUntil >= today):
                return await To("grace", "unpaid", "billing.overdue", s.Policy.Grace);
            case "grace" or "read_only" or "suspended" or "cancelled" when s.StateReason == "unpaid" && debt.Overdue == 0:
                if (today < s.End)
                {
                    return await To("active", "paid", "billing.active", 0);
                }

                // سدد ما عليه بعد أن انتهت فترته: يبقى في مرحلته، ويعود بعقد جديد
                await tx.Command("UPDATE commerce.subscription SET state_reason = 'ended' WHERE id = $1", s.Id).RunAsync(ct);
                return s with { StateReason = "ended" };
            case "grace" when today >= s.StageEnds(s.Policy.Grace):
                return await To("read_only", "unpaid", "billing.read_only", s.Policy.ReadOnly);
            case "read_only" when today >= s.StageEnds(s.Policy.ReadOnly):
                return await To("suspended", s.StateReason, "billing.suspended", s.Policy.Suspended);
            case "suspended" when today >= s.StageEnds(s.Policy.Suspended):
                return await To("cancelled", s.StateReason, "billing.ended", s.Policy.Retention);
            default:
                return s;
        }
    }

    /// <summary>التذكير: قبل الاستحقاق، وكل يوم في السماح، وقبل كل انتقال إلى أشد، وقبل الحذف.</summary>
    public static async Task RemindAsync(DataTransaction tx, Subscription s, DateTimeOffset now, CancellationToken ct)
    {
        var today = Days.Of(now);
        if (s.StateSince == today)
        {
            return; // رسالة الانتقال وصلت اليوم
        }

        var debt = await DebtAsync(tx, s, today, ct);
        async Task Queue(string step, string template, decimal amount, DateOnly until, DateOnly? due = null) =>
            await Notices.QueueAsync(tx, s.Id, step, template, new Dictionary<string, string>
            {
                ["amount"] = amount.Text(),
                ["until"] = until.Text(),
                ["due"] = (due ?? until).Text(),
                ["days"] = $"{s.Policy.Retention}",
            }, now, ct);
        static int Left(DateOnly until, DateOnly today) => until.DayNumber - today.DayNumber;

        if (s.State is "active" or "grace" && debt.NextDue is { } due && Left(due, today) is 14 or 7 or 1 or 0)
        {
            await Queue("reminder", "billing.due_soon", debt.Unpaid - debt.Overdue, due, due);
        }

        switch (s.State)
        {
            case "trial" when Left(s.End, today) is 7 or 3 or 1:
                await Queue("warning", "billing.trial_ending", 0, s.End);
                break;
            case "grace" when s.LeftGroup:
                if (Left(s.StageEnds(s.Policy.Grace), today) is 14 or 7 or 3 or 1)
                {
                    await Queue("warning", Notices.LeftGroup, 0, s.StageEnds(s.Policy.Grace));
                }

                break;
            case "grace":
                await Queue("reminder", "billing.overdue", debt.Overdue, s.StageEnds(s.Policy.Grace));
                break;
            case "read_only" when Left(s.StageEnds(s.Policy.ReadOnly), today) is 30 or 7 or 1:
                await Queue("warning", "billing.read_only", debt.Overdue, s.StageEnds(s.Policy.ReadOnly));
                break;
            case "suspended" when Left(s.StageEnds(s.Policy.Suspended), today) is 30 or 7 or 1:
                await Queue("warning", "billing.suspended", debt.Overdue, s.StageEnds(s.Policy.Suspended));
                break;
            case "cancelled" when Left(s.StageEnds(s.Policy.Retention), today) is 90 or 30 or 7 or 1:
                await Queue("warning", "billing.ended", debt.Overdue, s.StageEnds(s.Policy.Retention));
                break;
        }
    }
}
