using System.Globalization;
using System.IO.Compression;
using System.Text;
using System.Xml;

namespace EduErp.Core.Audit;

/// <summary>
/// ملف Excel بورقة واحدة يُكتب سطرًا بسطر إلى الاستجابة: خمسون ألف سطر لا تبقى في الذاكرة. القيم نصوص لا معادلات،
/// فلا يعمل ما كتبه أحد في اسمه حين يُفتح الملف.
/// </summary>
internal sealed class Spreadsheet : IAsyncDisposable
{
    public const string ContentType = "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet";
    private const string Main = "http://schemas.openxmlformats.org/spreadsheetml/2006/main";
    private const string Relations = "http://schemas.openxmlformats.org/officeDocument/2006/relationships";
    private const string Package = "http://schemas.openxmlformats.org/package/2006";
    private readonly ZipArchive _zip;
    private readonly XmlWriter _sheet;
    private int _row;

    private Spreadsheet(ZipArchive zip, XmlWriter sheet) => (_zip, _sheet) = (zip, sheet);

    public static async Task<Spreadsheet> CreateAsync(Stream output, string name, bool rightToLeft, IReadOnlyList<int> widths)
    {
        var zip = new ZipArchive(output, ZipArchiveMode.Create, leaveOpen: true);
        await PartAsync(zip, "[Content_Types].xml", $"""
            <Types xmlns="{Package}/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="{ContentType}.main+xml"/><Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/><Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/></Types>
            """);
        await PartAsync(zip, "_rels/.rels", $"""<Relationships xmlns="{Package}/relationships"><Relationship Id="r1" Type="{Relations}/officeDocument" Target="xl/workbook.xml"/></Relationships>""");
        await PartAsync(zip, "xl/_rels/workbook.xml.rels", $"""
            <Relationships xmlns="{Package}/relationships"><Relationship Id="r1" Type="{Relations}/worksheet" Target="worksheets/sheet1.xml"/><Relationship Id="r2" Type="{Relations}/styles" Target="styles.xml"/></Relationships>
            """);
        await PartAsync(zip, "xl/workbook.xml", $"""<workbook xmlns="{Main}" xmlns:r="{Relations}"><sheets><sheet name="{name}" sheetId="1" r:id="r1"/></sheets></workbook>""");
        await PartAsync(zip, "xl/styles.xml", $"""
            <styleSheet xmlns="{Main}"><fonts count="2"><font><sz val="11"/><name val="Arial"/></font><font><b/><sz val="11"/><name val="Arial"/></font></fonts><fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills><borders count="1"><border/></borders><cellStyleXfs count="1"><xf/></cellStyleXfs><cellXfs count="2"><xf/><xf fontId="1" applyFont="1"/></cellXfs></styleSheet>
            """);
        var sheet = XmlWriter.Create(await zip.CreateEntry("xl/worksheets/sheet1.xml", CompressionLevel.Fastest).OpenAsync(),
            new XmlWriterSettings { Async = true, CloseOutput = true, CheckCharacters = false, Encoding = new UTF8Encoding(false) });
        await sheet.WriteStartDocumentAsync();
        await sheet.WriteStartElementAsync(null, "worksheet", Main);
        await sheet.WriteRawAsync($"""<sheetViews><sheetView{(rightToLeft ? " rightToLeft=\"1\"" : "")} workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews><cols>""");
        for (var i = 0; i < widths.Count; i++)
        {
            await sheet.WriteRawAsync(string.Create(CultureInfo.InvariantCulture, $"""<col min="{i + 1}" max="{i + 1}" width="{widths[i]}" customWidth="1"/>"""));
        }

        await sheet.WriteRawAsync("</cols>");
        await sheet.WriteStartElementAsync(null, "sheetData", Main);
        return new Spreadsheet(zip, sheet);
    }

    public async Task RowAsync(IEnumerable<string?> values, bool head = false)
    {
        await _sheet.WriteStartElementAsync(null, "row", Main);
        await _sheet.WriteAttributeStringAsync(null, "r", null, (++_row).ToString(CultureInfo.InvariantCulture));
        foreach (var value in values)
        {
            await _sheet.WriteStartElementAsync(null, "c", Main);
            await _sheet.WriteAttributeStringAsync(null, "t", null, "inlineStr");
            if (head)
            {
                await _sheet.WriteAttributeStringAsync(null, "s", null, "1");
            }

            await _sheet.WriteStartElementAsync(null, "is", Main);
            await _sheet.WriteElementStringAsync(null, "t", Main, Clean(value));
            await _sheet.WriteEndElementAsync();
            await _sheet.WriteEndElementAsync();
        }

        await _sheet.WriteEndElementAsync();
    }

    /// <summary>حرف تحكم في اسم يفسد الملف كله.</summary>
    private static string Clean(string? value) => value is null ? "" : string.Concat(value.Where(XmlConvert.IsXmlChar));

    private static async Task PartAsync(ZipArchive zip, string path, string xml)
    {
        await using var writer = new StreamWriter(await zip.CreateEntry(path).OpenAsync(), new UTF8Encoding(false));
        await writer.WriteAsync("""<?xml version="1.0" encoding="UTF-8" standalone="yes"?>""" + "\n" + xml.Trim());
    }

    public async ValueTask DisposeAsync()
    {
        await _sheet.WriteEndElementAsync();
        await _sheet.WriteEndElementAsync();
        await _sheet.WriteEndDocumentAsync();
        await _sheet.DisposeAsync();
        await _zip.DisposeAsync();
    }
}
