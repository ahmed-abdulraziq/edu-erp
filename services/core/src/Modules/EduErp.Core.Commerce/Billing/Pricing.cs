using EduErp.Platform.Data;

namespace EduErp.Core.Commerce.Billing;

internal sealed record Discount(string Kind, decimal Percent, string Reason);

/// <summary>سعر فترة: سعر الكتالوج، ثم الخصم سطرًا مستقلًا. قبل الضريبة.</summary>
internal sealed record PeriodPrice(decimal List, decimal DiscountPercent, decimal DiscountAmount, string? DiscountReason)
{
    public decimal Net => List - DiscountAmount;
}

/// <summary>حساب السعر في مكان واحد: العرض والفاتورة والترقية والزيادة تسأله، فلا يختلف رقمان (نموذج التسعير).</summary>
internal static class Pricing
{
    public const string Currency = "SAR";
    public const decimal TaxRate = 15m;
    public const decimal AssistedSetup = 2500m;

    /// <summary>يوم العد من أول الفترة، ومهلة سداد ما يفوتر بعده.</summary>
    public const int CountAfterDays = 45;
    public const int DueDays = 15;

    public static decimal Round(decimal value) => Math.Round(value, 2, MidpointRounding.AwayFromZero);

    public static decimal Tax(decimal net) => Round(net * TaxRate / 100m);

    public static async Task<decimal> ListAsync(DataTransaction tx, Guid plan, decimal quantity, CancellationToken ct)
    {
        await using var cmd = tx.Command("SELECT commerce.price_for($1, 'SAR', $2)", plan, quantity);
        return (decimal)(await cmd.ExecuteScalarAsync(ct))!;
    }

    public static async Task<Discount?> DiscountAsync(DataTransaction tx, Guid subscription, DateOnly day, CancellationToken ct) =>
        (await tx.Command("SELECT kind, percent_off, reason FROM commerce.subscription_discount WHERE subscription_id = $1 AND percent_off IS NOT NULL AND valid_from <= $2 AND (valid_to IS NULL OR valid_to > $2)", subscription, day)
            .ListAsync(r => new Discount(r.GetString(0), r.GetDecimal(1), r.GetString(2)), ct)).FirstOrDefault();

    public static PeriodPrice Apply(decimal list, Discount? discount) =>
        new(list, discount?.Percent ?? 0, Round(list * (discount?.Percent ?? 0) / 100m), discount?.Reason);

    /// <summary>يقسم مبلغًا على المدارس بنسبة طلابها. باقي التقريب للأخيرة، فالمجموع هو المبلغ دائمًا.</summary>
    public static decimal[] Split(decimal amount, IReadOnlyList<decimal> weights)
    {
        var total = weights.Sum();
        var parts = weights.Select(w => total == 0 ? 0 : Round(amount * w / total)).ToArray();
        parts[^1] += amount - parts.Sum();
        return parts;
    }

    /// <summary>القسطان نصفان، وفرق الهللة في الثاني.</summary>
    public static decimal Installment(decimal amount, int of, int number) =>
        of == 1 ? amount : number == 1 ? Round(amount / 2m) : amount - Round(amount / 2m);

    /// <summary>الأشهر الباقية من الفترة، والشهر الذي بدأ محسوب.</summary>
    public static int MonthsLeft(DateOnly start, DateOnly end, DateOnly today)
    {
        var all = 0;
        while (start.AddMonths(all) < end)
        {
            all++;
        }

        var gone = 0;
        while (gone < all && start.AddMonths(gone + 1) <= today)
        {
            gone++;
        }

        return all - gone;
    }
}
