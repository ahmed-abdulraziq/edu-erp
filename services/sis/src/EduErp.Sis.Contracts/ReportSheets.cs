using System.Globalization;
using EduErp.Platform;

namespace EduErp.Sis.Contracts;

public enum ReportFormat
{
    Text,
    Number,
    Money,
    Percent,
    Date,
    DateTime,
}

public sealed record ReportColumn(string Title, ReportFormat Format = ReportFormat.Text, double Width = 16);

/// <summary>
/// ورقة تقرير: عنوان وسطور تصف ما فيه، ثم جدول. القيم أرقام وتواريخ حقيقية لا نصوص، فتُجمع وتُفرز في Excel.
/// </summary>
public sealed record ReportSheet(
    string Name, string Title, IReadOnlyList<string> Notes, IReadOnlyList<ReportColumn> Columns, IReadOnlyList<IReadOnlyList<object?>> Rows, IReadOnlyList<object?>? Totals = null);

/// <summary>نص تقرير بلغة واحدة.</summary>
public readonly record struct ReportLanguage(bool Arabic)
{
    public static ReportLanguage Of(string? locale) => new(locale != "en");

    public string Pick(string ar, string en) => Arabic ? ar : en;

    public string Pick(Platform.LocalizedText? text) => (Arabic ? text?.Ar ?? text?.En : text?.En ?? text?.Ar) ?? "";

    /// <summary>التاريخان معًا كما تقررت التقارير.</summary>
    public string Day(DateOnly date) => Arabic
        ? $"{DualDate.GregorianText(date)} · {DualDate.HijriText(date)}"
        : $"{date.ToString("d MMMM yyyy", CultureInfo.InvariantCulture)} · {DualDate.HijriLocalized(date).En}";
}
