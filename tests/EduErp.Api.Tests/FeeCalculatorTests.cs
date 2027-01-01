using EduErp.Sis.Fees;

namespace EduErp.Api.Tests;

/// <summary>
/// قواعد الرسوم المعتمدة (المرحلة الأولى 4.3) جداولَ، والأرقام التي في لوحة التصميم: أسرة القحطاني وأسر معاينة القسط الثاني،
/// ومدرسة المثال (الدراسية والأنشطة بنسب الخطة، والكتب كاملة مع القسط الأول).
/// </summary>
public sealed class FeeCalculatorTests
{
    private static readonly Guid Tuition = Guid.NewGuid(), Books = Guid.NewGuid(), Activities = Guid.NewGuid();
    private static readonly Guid SiblingType = Guid.NewGuid(), Merit = Guid.NewGuid(), Staff = Guid.NewGuid(), Grant = Guid.NewGuid();

    // هيكل اللوحة: التمهيدي، والأول – الثالث، والرابع – السادس، والمتوسط
    private static readonly Dictionary<string, (decimal Tuition, decimal Books)> Board = new()
    {
        ["KG"] = (12000, 500),
        ["G1-3"] = (13000, 700),
        ["G4-6"] = (15000, 900),
        ["G7-9"] = (17000, 1100),
    };

    private static YearlyItem[] Items(string grade, string educationTax = "education") =>
    [
        new(Tuition, Board[grade].Tuition, true, educationTax, "installments"),
        new(Books, Board[grade].Books, false, "education", "first_installment"),
        new(Activities, 600, false, "education", "installments"),
    ];

    private static InstallmentShare Termly(int seq) => seq switch { 1 => new(0, 40), 2 => new(40, 70), _ => new(70, 100) };

    private static EntitledDiscount Percent(Guid type, decimal value, bool stackable, params Guid[] items) => new(type, "percent", value, stackable, items);

    private static EntitledDiscount[] Sibling(int rank) => rank switch
    {
        1 => [],
        2 => [Percent(SiblingType, 10, true)],
        _ => [Percent(SiblingType, 15, true)],
    };

    private static (decimal Net, decimal Tax) Sum(IEnumerable<CalculatedLine> lines) =>
        lines.Aggregate((0m, 0m), (sum, l) => (sum.Item1 + l.Net, sum.Item2 + l.TaxAmount));

    [Theory]
    // القسط الأول 40% لأسرة القحطاني: 8,140 و6,540 و5,360 (المجموع 20,040)
    [InlineData("G7-9", 1, 1, 8140)]
    [InlineData("G4-6", 2, 1, 6540)]
    [InlineData("G1-3", 3, 1, 5360)]
    // القسط الثاني 30% للأسرة نفسها: المجموع 13,005
    [InlineData("G7-9", 1, 2, 5280)]
    [InlineData("G4-6", 2, 2, 4230)]
    [InlineData("G1-3", 3, 2, 3495)]
    // العتيبي: طالبان، 8,370
    [InlineData("G4-6", 1, 2, 4680)]
    [InlineData("G1-3", 2, 2, 3690)]
    // الشمري: طالبة، 4,080
    [InlineData("G1-3", 1, 2, 4080)]
    public void The_design_board_numbers(string grade, int rank, int installment, int expected) =>
        Assert.Equal(((decimal)expected, 0m), Sum(FeeCalculator.Lines(Items(grade), Sibling(rank), 30, Termly(installment), isCitizen: true)));

    [Theory]
    [InlineData("G4-6", 4680, 702)] // أحمد يوسف: 5,382
    [InlineData("KG", 3780, 567)]   // محمد إقبال: 4,347
    public void Non_citizens_pay_15_percent(string grade, int net, int tax) =>
        Assert.Equal(((decimal)net, (decimal)tax), Sum(FeeCalculator.Lines(Items(grade), [], 30, Termly(2), isCitizen: false)));

    [Fact]
    public void The_first_installment_lists_books_in_full_without_discount()
    {
        var lines = FeeCalculator.Lines(Items("G4-6"), Sibling(2), 30, Termly(1), isCitizen: true);

        Assert.Equal([(Tuition, 6000m, 600m), (Books, 900m, 0m), (Activities, 240m, 0m)], lines.Select(l => (l.ItemId, l.Amount, l.Discount)));
        Assert.Equal([SiblingType], lines[0].DiscountTypeIds);
        Assert.Empty(lines[1].DiscountTypeIds);
        Assert.DoesNotContain(FeeCalculator.Lines(Items("G4-6"), [], 30, Termly(2), isCitizen: true), l => l.ItemId == Books);
    }

    public static TheoryData<string, object, decimal, decimal> DiscountRules() => new()
    {
        // الدراسية 17,000 والأنشطة 600 والكتب 1,100، دفعة واحدة، وحد التراكم 30%
        { "الأكبر وحده حين لا يتراكم أي منهما", new[] { Percent(Staff, 50, false), Percent(Merit, 5, false) }, 30, 8500 },
        { "المتراكمة تُجمع", new[] { Percent(SiblingType, 15, true), Percent(Merit, 5, true) }, 30, 3400 },
        { "والمجموع حتى الحد", new[] { Percent(SiblingType, 15, true), Percent(Merit, 20, true) }, 30, 5100 },
        { "ثم يُقارن بالأكبر من غيرها: الموظف أكبر", new[] { Percent(SiblingType, 15, true), Percent(Merit, 20, true), Percent(Staff, 50, false) }, 30, 8500 },
        { "ثم يُقارن بالأكبر من غيرها: المجموع أكبر", new[] { Percent(SiblingType, 15, true), Percent(Merit, 5, true), Percent(Staff, 10, false) }, 30, 3400 },
        { "الحد لا يسري على ما لا يتراكم", new[] { Percent(Staff, 50, false) }, 30, 8500 },
        { "المنحة على الدراسية والأنشطة المسماتين", new[] { Percent(Grant, 50, false, Tuition, Activities) }, 30, 8800 },
        { "مبلغ ثابت سنوي", new[] { new EntitledDiscount(Grant, "amount", 1000, false, null) }, 30, 1000 },
        { "مبلغ ثابت لا يتجاوز ما يسري عليه", new[] { new EntitledDiscount(Grant, "amount", 50000, false, null) }, 30, 17000 },
        { "حد صفر يوقف التراكم", new[] { Percent(Merit, 5, true) }, 0, 0 },
    };

    [Theory]
    [MemberData(nameof(DiscountRules))]
    public void Discount_rules(string rule, object discounts, decimal cap, decimal expected)
    {
        var lines = FeeCalculator.Lines(Items("G7-9"), (EntitledDiscount[])discounts, cap, new InstallmentShare(0, 100), isCitizen: true);
        Assert.True(expected == lines.Sum(l => l.Discount), $"{rule}: {lines.Sum(l => l.Discount)}, not {expected}");
    }

    [Theory]
    [InlineData("0.05", "0.01")]   // 0.0075 → 0.01 (النصف إلى الأعلى)
    [InlineData("10.10", "1.52")]  // 1.515 → 1.52
    [InlineData("333.33", "50.00")]
    public void Tax_rounds_to_the_nearest_halala_on_each_line(string amount, string tax)
    {
        var lines = FeeCalculator.Lines([new(Books, D(amount), false, "standard", "installments")], [], 30, new InstallmentShare(0, 100), isCitizen: true);
        Assert.Equal((D(tax), "VAT_STANDARD"), (lines[0].TaxAmount, lines[0].TaxCode));
    }

    [Theory]
    [InlineData("12345.67", 10)]
    [InlineData("9999.99", 3)]
    [InlineData("0.07", 10)]
    public void Installments_sum_to_the_yearly_amount_exactly(string yearly, int count)
    {
        var step = Math.Round(100m / count, 2);
        decimal total = 0, before = 0;
        for (var i = 1; i <= count; i++)
        {
            var after = i == count ? 100 : before + step;
            total += FeeCalculator.Lines([new(Tuition, D(yearly), true, "education", "installments")], [], 30, new InstallmentShare(before, after), true).Sum(l => l.Amount);
            before = after;
        }

        Assert.Equal(D(yearly), total);
    }

    [Theory]
    [InlineData("education", true, "VAT_EDU_CITIZEN", 0)]
    [InlineData("education", false, "VAT_STANDARD", 15)]
    [InlineData("standard", true, "VAT_STANDARD", 15)]
    [InlineData("standard", false, "VAT_STANDARD", 15)]
    public void Tax_follows_the_item_category_and_nationality(string category, bool citizen, string code, int rate) =>
        Assert.Equal((code, (decimal)rate), TaxCodes.For(category, citizen));

    private static decimal D(string value) => decimal.Parse(value, System.Globalization.CultureInfo.InvariantCulture);
}
