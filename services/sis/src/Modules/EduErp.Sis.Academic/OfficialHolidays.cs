using EduErp.Platform;

namespace EduErp.Sis.Academic;

/// <summary>إجازة مقترحة من تقويم الوزارة. EndsOn آخر يوم فيها.</summary>
internal sealed record SuggestedHoliday(LocalizedText Name, DateOnly StartsOn, DateOnly EndsOn);

/// <summary>
/// إجازات تقويم وزارة التعليم، تقترحها المنصة وتراجعها المدرسة قبل حفظها. البدايات من صفحة التقويم على موقع الوزارة
/// (قُرئت في 24 ديسمبر 2026)، وهي لا تذكر النهايات؛ فالنهايات من تقاويم منشورة غير رسمية. والعيدان يتبعان الرؤية.
/// عام لا تقويم له هنا لا يُقترح له شيء: لا تخمين.
/// </summary>
internal static class OfficialHolidays
{
    private static readonly Dictionary<string, IReadOnlyList<SuggestedHoliday>> Years = new()
    {
        ["2026-2027"] =
        [
            new(new("إجازة اليوم الوطني", "National Day"), new(2026, 9, 23), new(2026, 9, 26)),
            new(new("إجازة الخريف", "Autumn break"), new(2026, 11, 20), new(2026, 11, 28)),
            new(new("إجازة منتصف العام", "Mid-year break"), new(2027, 1, 8), new(2027, 1, 16)),
            new(new("إجازة يوم التأسيس", "Founding Day"), new(2027, 2, 19), new(2027, 2, 22)),
            new(new("إجازة عيد الفطر", "Eid al-Fitr"), new(2027, 2, 26), new(2027, 3, 13)),
            new(new("إجازة عيد الأضحى", "Eid al-Adha"), new(2027, 5, 7), new(2027, 5, 22)),
        ],
    };

    public static IReadOnlyList<SuggestedHoliday> For(string yearCode) => Years.GetValueOrDefault(yearCode, []);
}
