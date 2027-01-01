using EduErp.Platform;
using EduErp.Platform.Auth;
using EduErp.Platform.Data;
using EduErp.Sis.Contracts;

namespace EduErp.Sis.Fees.Billing;

/// <summary>رسوم المتقدم قبل تسجيله، وفاتورته الأولى بعده. بالمحرك والأقفال نفسها في إصدار الأقساط.</summary>
internal sealed class EnrollmentFees(TenantDataSource db, InvoiceIssuer issuer) : IEnrollmentFees
{
    public async Task<FeeQuote?> QuoteAsync(TenantTransaction tx, Guid academicYearId, Guid gradeId, bool isSaudi, CancellationToken cancellationToken)
    {
        var rules = await FeeRules.ReadAsync(tx, academicYearId, approvedOnly: true, cancellationToken);
        var items = rules.ItemsOf(gradeId);
        if (items.Count == 0)
        {
            return null;
        }

        var year = FeeCalculator.Lines(items, [], rules.CapPercent, new InstallmentShare(0, 100), isSaudi);
        var plans = new List<QuotePlan>();
        foreach (var plan in await FeeSetupStore.ReadPlansAsync(tx, academicYearId, cancellationToken))
        {
            var before = 0m;
            var installments = new List<QuoteInstallment>();
            foreach (var part in plan.Installments)
            {
                var lines = FeeCalculator.Lines(items, [], rules.CapPercent, new InstallmentShare(before, before += part.Percent), isSaudi);
                installments.Add(new QuoteInstallment(part.Seq, part.DueOn, lines.Sum(l => l.Net + l.TaxAmount)));
            }

            plans.Add(new QuotePlan(plan.Id!.Value, plan.Name, plan.IsDefault, installments));
        }

        return new FeeQuote([.. year.Select(l => new QuoteLine(rules.Items[l.ItemId].Name, l.Amount, l.TaxAmount))], year.Sum(l => l.Net + l.TaxAmount), plans);
    }

    public async Task<FirstInvoices> IssueFirstAsync(TenantId tenant, Guid studentId, CurrentUser user, CancellationToken cancellationToken)
    {
        await using var tx = await db.BeginAsync(tenant, cancellationToken);
        try
        {
            await InvoiceIssuer.LockAsync(tx, cancellationToken);
            if (await StudentFeesEndpoints.ReadEnrollmentAsync(tx, studentId, user, cancellationToken) is not { } enrollment)
            {
                return new FirstInvoices([], "not_enrolled");
            }

            var plans = await FeeSetupStore.ReadPlansAsync(tx, enrollment.YearId, cancellationToken);
            if ((plans.FirstOrDefault(p => p.Id == enrollment.PlanId) ?? plans.FirstOrDefault(p => p.IsDefault)) is not { Installments.Count: > 0 } plan)
            {
                return new FirstInvoices([], "fees_not_approved");
            }

            var (_, _, options) = await FeeSetupStore.ReadOptionsAsync(tx, cancellationToken);
            var reach = (await InvoiceIssuer.SchoolTodayAsync(tx, InvoiceIssuer.Now(), cancellationToken)).AddDays(options.InvoiceLeadDays);
            var now = plan.Installments.Where(i => i.DueOn <= reach).ToList();
            var blocked = 0;
            foreach (var part in now.Count > 0 ? now : [plan.Installments[0]])
            {
                blocked += (await issuer.IssueInstallmentAsync(tx, enrollment.YearId, part.DueOn, user, cancellationToken, onlyStudent: studentId)).Blocked;
            }

            var invoices = await tx.Command("""
                SELECT i.id, i.number, i.due_on, i.total FROM fees.billed_installment b JOIN fees.invoice i ON i.tenant_id = b.tenant_id AND i.id = b.invoice_id
                WHERE b.enrollment_id = $1 AND b.released_by IS NULL AND b.installment_seq > 0 ORDER BY b.installment_seq
                """, enrollment.Id).ListAsync(r => new FirstInvoice(r.GetGuid(0), r.GetString(1), r.GetFieldValue<DateOnly>(2), r.GetDecimal(3)), cancellationToken);
            await tx.CommitAsync(cancellationToken);
            return new FirstInvoices(invoices, invoices.Count > 0 ? null : blocked > 0 ? "student_blocked" : "nothing_to_bill");
        }
        catch (IssueRefusedException e)
        {
            return new FirstInvoices([], e.Code);
        }
        catch (FeeSetupConflictException e)
        {
            return new FirstInvoices([], e.Code);
        }
    }
}
