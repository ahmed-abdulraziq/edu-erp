using System.Globalization;
using EduErp.Platform;

namespace EduErp.Sis.Fees.Documents;

/// <summary>التاريخ ميلاديًا وهجريًا (تقويم أم القرى).</summary>
internal static class DualDate
{
    private static readonly UmAlQuraCalendar Hijri = new();

    private static readonly string[] MonthsAr =
        ["محرم", "صفر", "ربيع الأول", "ربيع الآخر", "جمادى الأولى", "جمادى الآخرة", "رجب", "شعبان", "رمضان", "شوال", "ذو القعدة", "ذو الحجة"];

    private static readonly string[] MonthsEn =
        ["Muharram", "Safar", "Rabi I", "Rabi II", "Jumada I", "Jumada II", "Rajab", "Shaban", "Ramadan", "Shawwal", "Dhul Qidah", "Dhul Hijjah"];

    private static readonly string[] GregorianAr =
        ["يناير", "فبراير", "مارس", "أبريل", "مايو", "يونيو", "يوليو", "أغسطس", "سبتمبر", "أكتوبر", "نوفمبر", "ديسمبر"];

    public static string GregorianText(DateOnly date) => string.Create(CultureInfo.InvariantCulture, $"{date.Day} {GregorianAr[date.Month - 1]} {date.Year}");

    public static string HijriText(DateOnly date)
    {
        var at = date.ToDateTime(TimeOnly.MinValue);
        return string.Create(CultureInfo.InvariantCulture, $"{Hijri.GetDayOfMonth(at)} {MonthsAr[Hijri.GetMonth(at) - 1]} {Hijri.GetYear(at)}هـ");
    }

    public static LocalizedText HijriLocalized(DateOnly date)
    {
        var at = date.ToDateTime(TimeOnly.MinValue);
        return new LocalizedText(HijriText(date), string.Create(CultureInfo.InvariantCulture, $"{Hijri.GetDayOfMonth(at)} {MonthsEn[Hijri.GetMonth(at) - 1]} {Hijri.GetYear(at)} AH"));
    }
}
