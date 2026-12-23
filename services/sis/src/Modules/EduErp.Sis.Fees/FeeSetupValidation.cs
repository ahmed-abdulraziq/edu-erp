using System.Text.RegularExpressions;

namespace EduErp.Sis.Fees;

/// <summary>فحص إعداد الرسوم قبل حفظه. مفاتيح الأخطاء مسارات الحقول كما في الطلب، فتضعها الواجهة عند حقولها.</summary>
internal static partial class FeeSetupValidation
{
    private static readonly string[] Kinds = ["sibling", "staff", "merit", "scholarship", "other"];

    public static Dictionary<string, string[]> Check(FeeSetupUpdate update)
    {
        var errors = new Dictionary<string, string[]>();
        if (update.Options is not { } options || update.Items is not { Count: > 0 } items || update.Grades is not { } grades
            || update.DiscountTypes is not { } discounts || update.Plans is not { Count: > 0 } plans)
        {
            errors["setup"] = ["options, items, grades, discount_types and plans are required."];
            return errors;
        }

        if (options.DiscountCapPercent is < 0 or > 100) errors["options.discount_cap_percent"] = ["Between 0 and 100."];
        if (options.InvoiceLeadDays is < 0 or > 60) errors["options.invoice_lead_days"] = ["Between 0 and 60."];
        if (options.WithdrawalPolicy is not ("cancel_unissued" or "prorate_credit")) errors["options.withdrawal_policy"] = ["cancel_unissued or prorate_credit."];
        if (options.ReminderDaysBefore is < 1 or > 60) errors["options.reminder_days_before"] = ["Between 1 and 60."];
        if (options.ReminderDaysAfter is < 1 or > 60) errors["options.reminder_days_after"] = ["Between 1 and 60."];

        CheckItems(items, errors);
        var codes = items.Select(i => i.Code).ToHashSet(StringComparer.Ordinal);
        for (var g = 0; g < grades.Count; g++)
        {
            foreach (var amount in grades[g].Amounts ?? [])
            {
                if (!codes.Contains(amount.ItemCode)) errors[$"grades[{g}].amounts"] = ["Unknown item."];
                else if (amount.Amount is < 0 or > 1_000_000 || decimal.Round(amount.Amount, 2) != amount.Amount) errors[$"grades[{g}].{amount.ItemCode}"] = ["0 to 1,000,000, two decimals."];
            }

            if ((grades[g].Amounts ?? []).GroupBy(a => a.ItemCode).Any(a => a.Count() > 1)) errors[$"grades[{g}].amounts"] = ["The same item twice."];
        }

        if (grades.GroupBy(g => g.GradeId).Any(g => g.Count() > 1)) errors["grades"] = ["The same grade twice."];
        CheckDiscounts(discounts, codes, errors);
        CheckPlans(plans, errors);
        if (update.Approve && !grades.Any(g => (g.Amounts ?? []).Any(a => a.Amount > 0))) errors["grades"] = ["Enter the fees of at least one grade."];
        return errors;
    }

    private static void CheckItems(IReadOnlyList<FeeItem> items, Dictionary<string, string[]> errors)
    {
        if (items.Count > 20) errors["items"] = ["At most 20 items."];
        for (var i = 0; i < items.Count; i++)
        {
            if (items[i].Code is null || !Code().IsMatch(items[i].Code)) errors[$"items[{i}].code"] = ["Lowercase letters, digits and _."];
            if (items[i].Name is not { IsValid: true }) errors[$"items[{i}].name"] = ["Arabic or English name is required."];
            if (items[i].TaxCategory is not (FeeItems.Education or FeeItems.Standard)) errors[$"items[{i}].tax_category"] = ["education or standard."];
            if (items[i].Billing is not (FeeItems.Installments or FeeItems.FirstInstallment)) errors[$"items[{i}].billing"] = ["installments or first_installment."];
        }

        if (items.GroupBy(i => i.Code).Any(g => g.Count() > 1)) errors["items"] = ["The same code twice."];
    }

    private static void CheckDiscounts(IReadOnlyList<DiscountType> discounts, HashSet<string> codes, Dictionary<string, string[]> errors)
    {
        if (discounts.Count > 30) errors["discount_types"] = ["At most 30 discount types."];
        for (var i = 0; i < discounts.Count; i++)
        {
            var d = discounts[i];
            var at = $"discount_types[{i}]";
            if (d.Code is null || !Code().IsMatch(d.Code)) errors[$"{at}.code"] = ["Lowercase letters, digits and _."];
            if (d.Name is not { IsValid: true }) errors[$"{at}.name"] = ["Arabic or English name is required."];
            if (!Kinds.Contains(d.Kind)) errors[$"{at}.kind"] = [string.Join(", ", Kinds)];
            if (d.Calc is not ("percent" or "amount")) errors[$"{at}.calc"] = ["percent or amount."];
            if (d.Value is <= 0 or > 1_000_000 || (d.Calc == "percent" && d.Value > 100)) errors[$"{at}.value"] = ["Above 0, and at most 100 for a percentage."];
            if (d.Value is null && d.Kind == "sibling") errors[$"{at}.value"] = ["The sibling discount needs a value."];
            if (d.Kind == "sibling" ? d.MinSiblingRank is null or < 2 or > 20 || d.MaxSiblingRank < d.MinSiblingRank : d.MinSiblingRank is not null || d.MaxSiblingRank is not null)
            {
                errors[$"{at}.min_sibling_rank"] = ["From the second sibling on, for the sibling discount only."];
            }

            if ((d.AppliesTo ?? []).Any(c => !codes.Contains(c))) errors[$"{at}.applies_to"] = ["Unknown item."];
        }

        if (discounts.GroupBy(d => d.Code).Any(g => g.Count() > 1)) errors["discount_types"] = ["The same code twice."];
    }

    private static void CheckPlans(IReadOnlyList<InstallmentPlan> plans, Dictionary<string, string[]> errors)
    {
        if (plans.Count > 10) errors["plans"] = ["At most 10 plans."];
        for (var i = 0; i < plans.Count; i++)
        {
            var p = plans[i];
            var at = $"plans[{i}]";
            if (p.Code is null || !Code().IsMatch(p.Code)) errors[$"{at}.code"] = ["Lowercase letters, digits and _."];
            if (p.Name is not { IsValid: true }) errors[$"{at}.name"] = ["Arabic or English name is required."];
            var parts = p.Installments ?? [];
            if (parts.Count is 0 or > 12) errors[$"{at}.installments"] = ["1 to 12 installments."];
            else if (parts.Any(x => x.Percent is <= 0 or > 100 || decimal.Round(x.Percent, 2) != x.Percent) || parts.Sum(x => x.Percent) != 100) errors[$"{at}.installments"] = ["Percentages must sum to 100."];
            else if (parts.Zip(parts.Skip(1)).Any(x => x.First.DueOn >= x.Second.DueOn)) errors[$"{at}.installments"] = ["Due dates must be in order."];
        }

        if (plans.GroupBy(p => p.Code).Any(g => g.Count() > 1)) errors["plans"] = ["The same code twice."];
        else if (plans.Count(p => p.IsDefault) != 1) errors["plans"] = ["Exactly one default plan."];
    }

    [GeneratedRegex("^[a-z0-9_]{1,30}$")]
    private static partial Regex Code();
}
