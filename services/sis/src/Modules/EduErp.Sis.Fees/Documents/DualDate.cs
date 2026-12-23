using System.Globalization;

namespace EduErp.Sis.Fees.Documents;

/// <summary>التاريخ ميلاديًا وهجريًا (تقويم أم القرى).</summary>
internal static class DualDate
{
    private static readonly UmAlQuraCalendar Hijri = new();

    private static readonly string[] MonthsAr =
        ["محرم", "صفر", "ربيع الأول", "ربيع الآخر", "جمادى الأولى", "جمادى الآخرة", "رجب", "شعبان", "رمضان", "شوال", "ذو القعدة", "ذو الحجة"];

    private static readonly string[] GregorianAr =
        ["يناير", "فبراير", "مارس", "أبريل", "مايو", "يونيو", "يوليو", "أغسطس", "سبتمبر", "أكتوبر", "نوفمبر", "ديسمبر"];

    public static string GregorianText(DateOnly date) => string.Create(CultureInfo.InvariantCulture, $"{date.Day} {GregorianAr[date.Month - 1]} {date.Year}");

    public static string HijriText(DateOnly date)
    {
        var at = date.ToDateTime(TimeOnly.MinValue);
        return string.Create(CultureInfo.InvariantCulture, $"{Hijri.GetDayOfMonth(at)} {MonthsAr[Hijri.GetMonth(at) - 1]} {Hijri.GetYear(at)}هـ");
    }

    public static string HijriIso(DateOnly date)
    {
        var at = date.ToDateTime(TimeOnly.MinValue);
        return string.Create(CultureInfo.InvariantCulture, $"{Hijri.GetYear(at):0000}-{Hijri.GetMonth(at):00}-{Hijri.GetDayOfMonth(at):00} AH");
    }
}
