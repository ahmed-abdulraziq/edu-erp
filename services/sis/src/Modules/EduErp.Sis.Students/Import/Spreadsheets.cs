using EduErp.Sis.Contracts;

namespace EduErp.Sis.Students.Import;

/// <summary>قارئ ملفات الاستيراد وكاتبها للوحدات الأخرى (<see cref="ISpreadsheets"/>)، بالحدود نفسها.</summary>
internal sealed class Spreadsheets : ISpreadsheets
{
    public SpreadsheetData Read(MemoryStream file, Func<string?, bool> knownHeader)
    {
        try
        {
            var sheet = WorkbookReader.Read(file, knownHeader);
            return new SpreadsheetData(sheet.Columns, [.. sheet.Rows.Select(r => new SpreadsheetRow(r.Number, r.Cells))]);
        }
        catch (WorkbookException ex)
        {
            throw new SpreadsheetException(ex.Code);
        }
    }

    public byte[] Write(bool rightToLeft, string sheetName, IReadOnlyList<(string Title, bool Required)> columns, IReadOnlyList<IReadOnlyList<string?>> rows, IReadOnlyList<string> help) =>
        WorkbookWriter.Simple(rightToLeft, sheetName, columns, rows, help);

    public byte[] WriteReport(ReportLanguage language, IReadOnlyList<ReportSheet> sheets) => ReportWriter.Write(language.Arabic, sheets);

    public string Key(string? text) => ImportText.Key(text);

    public DateOnly? ParseDate(string text) => ImportRowParser.ParseDate(text)?.Date;
}
