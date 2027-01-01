using EduErp.Platform;

namespace EduErp.Sis.Fees;

/// <summary>خيارات المدرسة. التذكير: قبل الاستحقاق بأيام، ويومه، وبعده بأيام (الإرسال في المرحلة 4).</summary>
internal sealed record FeeOptions(
    decimal DiscountCapPercent, int InvoiceLeadDays, bool AutoIssue, string WithdrawalPolicy,
    int? ReminderDaysBefore, bool ReminderOnDueDay, int? ReminderDaysAfter);

internal sealed record FeeItem(string Code, LocalizedText Name, bool Discountable, string TaxCategory, string Billing);

internal sealed record ItemAmount(string ItemCode, decimal Amount);

/// <summary>رسوم صف في العام. صف بلا مبالغ لا هيكل له، وطلابه لا تصدر لهم فاتورة.</summary>
internal sealed record GradeFees(Guid GradeId, LocalizedText? StageName, LocalizedText? GradeName, IReadOnlyList<ItemAmount> Amounts);

/// <summary>القيمة فارغة للمنحة: تُحدد عند منحها. AppliesTo فارغ: كل بند قابل للخصم.</summary>
internal sealed record DiscountType(
    string Code, LocalizedText Name, string Kind, string Calc, decimal? Value, bool Stackable,
    int? MinSiblingRank, int? MaxSiblingRank, IReadOnlyList<string>? AppliesTo);

internal sealed record PlanInstallment(int Seq, DateOnly DueOn, decimal Percent, bool Issued);

internal sealed record InstallmentPlan(Guid? Id, string Code, LocalizedText Name, bool IsDefault, IReadOnlyList<PlanInstallment> Installments);

/// <summary>إعداد رسوم العام. الحالة: template (مقترح لم يُحفظ)، أو draft، أو approved.</summary>
internal sealed record FeeSetup(
    Guid YearId, string YearCode, string YearStatus, int Version, string Status, int IssuedInvoices, string Currency, FeeOptions Options,
    IReadOnlyList<FeeItem> Items, IReadOnlyList<GradeFees> Grades, IReadOnlyList<DiscountType> DiscountTypes, IReadOnlyList<InstallmentPlan> Plans);

/// <summary>ConfirmRaise: رأى التنبيه إلى أن رفع الرسوم أثناء العام ممنوع بقرار الوزير، وأكد.</summary>
internal sealed record FeeSetupUpdate(
    int Version, bool Approve, FeeOptions? Options, IReadOnlyList<FeeItem>? Items, IReadOnlyList<GradeFees>? Grades,
    IReadOnlyList<DiscountType>? DiscountTypes, IReadOnlyList<InstallmentPlan>? Plans, bool ConfirmRaise = false);

/// <summary>
/// القالب الافتراضي لعام بلا إعداد: بنود المرحلة الأولى وفئاتها (قرار 22 ديسمبر 2026: الدراسية تعليم، وما عداها 15%)،
/// والخصومات التي في اللوحة، والخطط الثلاث بتواريخها المعتمدة. المدرسة تكتب المبالغ وتعدّل ما تشاء.
/// </summary>
internal static class FeeTemplate
{
    public static readonly IReadOnlyList<FeeItem> Items =
    [
        new("tuition", new("الرسوم الدراسية", "Tuition"), true, FeeItems.Education, FeeItems.Installments),
        new("books", new("الكتب", "Books"), false, FeeItems.Standard, FeeItems.FirstInstallment),
        new("activities", new("الأنشطة", "Activities"), false, FeeItems.Standard, FeeItems.Installments),
        new("uniform", new("الزي المدرسي", "Uniform"), false, FeeItems.Standard, FeeItems.FirstInstallment),
    ];

    public static readonly IReadOnlyList<DiscountType> DiscountTypes =
    [
        new("sibling_2", new("الإخوة: الثاني", "Siblings: second"), "sibling", "percent", 10, true, 2, 2, ["tuition"]),
        new("sibling_3", new("الإخوة: الثالث فأكثر", "Siblings: third and later"), "sibling", "percent", 15, true, 3, null, ["tuition"]),
        new("merit", new("التفوق", "Merit"), "merit", "percent", 5, true, null, null, ["tuition"]),
        new("staff", new("أبناء الموظفين", "Staff children"), "staff", "percent", 50, false, null, null, ["tuition"]),
        new("scholarship", new("منحة", "Scholarship"), "scholarship", "percent", null, false, null, null, ["tuition", "activities"]),
    ];

    /// <summary>فصلية 40/30/30 (15 سبتمبر، و17 يناير، و15 مارس)، ودفعة واحدة، وشهرية من سبتمبر إلى يونيو يوم 15.</summary>
    public static IReadOnlyList<InstallmentPlan> Plans(int startYear)
    {
        DateOnly Day(int month, int day) => new(month >= 7 ? startYear : startYear + 1, month, day);
        return
        [
            new(null, "termly", new("فصلية", "Termly"), true, [new(1, Day(9, 15), 40, false), new(2, Day(1, 17), 30, false), new(3, Day(3, 15), 30, false)]),
            new(null, "single", new("دفعة واحدة", "Single payment"), false, [new(1, Day(9, 15), 100, false)]),
            new(null, "monthly", new("شهرية", "Monthly"), false, [.. Enumerable.Range(0, 10).Select(i => new PlanInstallment(i + 1, Day(9, 15).AddMonths(i), 10, false))]),
        ];
    }
}
