namespace EduErp.Sis.Contracts;

public sealed record SpreadsheetRow(int Number, IReadOnlyList<string?> Cells);

public sealed record SpreadsheetData(IReadOnlyList<string> Columns, IReadOnlyList<SpreadsheetRow> Rows);

/// <summary>ملف لا يُقرأ: الرمز تترجمه الواجهة، وهو نفسه في كل شاشات الاستيراد.</summary>
public sealed class SpreadsheetException(string code) : Exception(code)
{
    public string Code { get; } = code;
}

/// <summary>قراءة ملفات Excel المرفوعة بحدودها، وكتابة القوالب والتقارير، في مكان واحد (وحدة الطلاب).</summary>
public interface ISpreadsheets
{
    const string ContentType = "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet";

    /// <summary><paramref name="knownHeader"/>: هل هذا الاسم لعمود معروف؟ به يُعرف صف الرؤوس إن سبقه عنوان.</summary>
    SpreadsheetData Read(MemoryStream file, Func<string?, bool> knownHeader);

    byte[] Write(bool rightToLeft, string sheetName, IReadOnlyList<(string Title, bool Required)> columns, IReadOnlyList<IReadOnlyList<string?>> rows, IReadOnlyList<string> help);

    byte[] WriteReport(ReportLanguage language, IReadOnlyList<ReportSheet> sheets);

    /// <summary>مفتاح مقارنة لنص مكتوب باليد: بلا تشكيل ولا مسافات، وبهمزات وأرقام موحّدة.</summary>
    string Key(string? text);

    /// <summary>تاريخ ميلادي أو هجري كما يُقبل في استيراد الطلاب.</summary>
    DateOnly? ParseDate(string text);
}
