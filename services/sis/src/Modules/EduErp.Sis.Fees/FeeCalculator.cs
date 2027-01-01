namespace EduErp.Sis.Fees;

/// <summary>بند لطالب بمبلغه السنوي من هيكل صفه.</summary>
internal sealed record YearlyItem(Guid ItemId, decimal Amount, bool Discountable, string TaxCategory, string Billing);

/// <summary>خصم يستحقه الطالب: الإخوة بترتيبه، أو ممنوح له. القيمة نهائية (قيمة المنحة من قرارها).</summary>
internal sealed record EntitledDiscount(Guid TypeId, string Calc, decimal Value, bool Stackable, IReadOnlyList<Guid>? AppliesTo);

/// <summary>القسط من خطة الطالب: ما فُوتر قبله من العام، وما يصير مفوترًا به (بالمئة).</summary>
internal sealed record InstallmentShare(decimal BeforePercent, decimal AfterPercent)
{
    public bool IsFirst => BeforePercent == 0;
}

internal sealed record CalculatedLine(Guid ItemId, decimal Amount, decimal Discount, IReadOnlyList<Guid> DiscountTypeIds, string TaxCode, decimal TaxRate, decimal TaxAmount)
{
    public decimal Net => Amount - Discount;
}

/// <summary>رموز الضريبة في الفاتورة والأحداث، ونسبها.</summary>
internal static class TaxCodes
{
    public const string Standard = "VAT_STANDARD";
    public const string CitizenEducation = "VAT_EDU_CITIZEN";
    public const string OpeningBalance = "OUT_OF_SCOPE";
    public const decimal StandardRate = 15m;

    /// <summary>التعليم للمواطن بنسبة الصفر (تتحمله الدولة)، وكل ما عداه 15% (قرار 22 ديسمبر 2026).</summary>
    public static (string Code, decimal Rate) For(string taxCategory, bool isCitizen) => taxCategory switch
    {
        FeeItems.Education when isCitizen => (CitizenEducation, 0m),
        FeeItems.OpeningBalance => (OpeningBalance, 0m),
        _ => (Standard, StandardRate),
    };
}

/// <summary>
/// حساب سطور الطالب في قسط (قواعد المرحلة الأولى 4.3)، بلا قاعدة ولا وقت:
/// - الخصومات لا تتراكم: يُطبَّق الأكبر. ما وُسم بالتراكم يُجمع حتى حد المدرسة، ثم يُقارن مجموعه بأكبر ما لا يتراكم.
/// - المقارنة بأثر الخصم على العام كله، فلا يتبدل الخصم المطبق بين قسط وآخر.
/// - كل سطر يُقرَّب وحده لأقرب هللة. القسط هو الفرق بين تراكمي ما بعده وما قبله، فمجموع الأقساط يساوي السنوي بالضبط.
/// - الضريبة على الصافي بعد الخصم.
/// </summary>
internal static class FeeCalculator
{
    public static IReadOnlyList<CalculatedLine> Lines(
        IReadOnlyList<YearlyItem> items, IReadOnlyList<EntitledDiscount> discounts, decimal capPercent, InstallmentShare share, bool isCitizen)
    {
        var applied = Choose(items, discounts, capPercent);
        var lines = new List<CalculatedLine>();
        foreach (var item in items)
        {
            var amount = item.Billing == FeeItems.FirstInstallment
                ? share.IsFirst ? item.Amount : 0
                : Round(item.Amount * share.AfterPercent / 100m) - Round(item.Amount * share.BeforePercent / 100m);
            if (amount == 0)
            {
                continue;
            }

            var rate = applied.Rates.GetValueOrDefault(item.ItemId);
            var discount = Math.Min(Round(amount * rate), amount);
            var (code, percent) = TaxCodes.For(item.TaxCategory, isCitizen);
            lines.Add(new CalculatedLine(item.ItemId, amount, discount,
                discount == 0 ? [] : [.. applied.Types.Where(t => Applies(t, item)).Select(t => t.TypeId)],
                code, percent, Round((amount - discount) * percent / 100m)));
        }

        return lines;
    }

    /// <summary>جزء صافيه <paramref name="net"/> من سطور بند واحد، بنسبة الخصم نفسها وضريبته محسوبة عليه.</summary>
    public static CalculatedLine Part(IReadOnlyList<CalculatedLine> lines, decimal net)
    {
        var amount = Round(net * lines.Sum(l => l.Amount) / lines.Sum(l => l.Net));
        var first = lines[0];
        return first with { Amount = amount, Discount = amount - net, DiscountTypeIds = [.. lines.SelectMany(l => l.DiscountTypeIds).Distinct()], TaxAmount = Round(net * first.TaxRate / 100m) };
    }

    /// <summary>نسبة الخصم المطبقة على كل بند (0 إلى 1)، والأنواع التي أنتجتها.</summary>
    private static (Dictionary<Guid, decimal> Rates, IReadOnlyList<EntitledDiscount> Types) Choose(
        IReadOnlyList<YearlyItem> items, IReadOnlyList<EntitledDiscount> discounts, decimal capPercent)
    {
        var candidates = new List<(Dictionary<Guid, decimal> Rates, IReadOnlyList<EntitledDiscount> Types)>();
        var stackable = discounts.Where(d => d.Stackable).ToList();
        if (stackable.Count > 0)
        {
            var all = stackable.Select(d => Rates(items, d)).ToList();
            candidates.Add((items.ToDictionary(i => i.ItemId, i => Math.Min(all.Sum(r => r[i.ItemId]), capPercent / 100m)), stackable));
        }

        candidates.AddRange(discounts.Where(d => !d.Stackable).Select(d => (Rates(items, d), (IReadOnlyList<EntitledDiscount>)[d])));
        return candidates.Count == 0
            ? ([], [])
            : candidates.MaxBy(c => items.Sum(i => i.Amount * c.Rates[i.ItemId]));
    }

    /// <summary>أثر نوع واحد نسبةً على كل بند. المبلغ الثابت سنوي، ويتوزع على البنود التي يسري عليها بقدر مبالغها.</summary>
    private static Dictionary<Guid, decimal> Rates(IReadOnlyList<YearlyItem> items, EntitledDiscount discount)
    {
        var target = items.Where(i => Applies(discount, i)).ToList();
        var basis = target.Sum(i => i.Amount);
        var rate = discount.Calc == "percent" ? discount.Value / 100m : basis == 0 ? 0 : Math.Min(discount.Value / basis, 1m);
        return items.ToDictionary(i => i.ItemId, i => target.Contains(i) ? rate : 0m);
    }

    /// <summary>البنود المسماة للنوع تحكم (المنحة على الدراسية والأنشطة)، وبلا تسمية يسري على ما وُسم قابلًا للخصم.</summary>
    private static bool Applies(EntitledDiscount discount, YearlyItem item) =>
        discount.AppliesTo is { Count: > 0 } named ? named.Contains(item.ItemId) : item.Discountable;

    public static decimal Round(decimal value) => Math.Round(value, 2, MidpointRounding.AwayFromZero);
}

/// <summary>قيم حقول البند كما في القاعدة.</summary>
internal static class FeeItems
{
    public const string Education = "education";
    public const string Standard = "standard";
    public const string OpeningBalance = "opening_balance";
    public const string Installments = "installments";
    public const string FirstInstallment = "first_installment";
}
