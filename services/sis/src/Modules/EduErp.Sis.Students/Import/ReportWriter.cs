using ClosedXML.Excel;
using EduErp.Sis.Contracts;

namespace EduErp.Sis.Students.Import;

/// <summary>يكتب أوراق التقرير بتنسيق واحد: العنوان، ثم ما يصفه، ثم جدول بترشيح وصف إجمالي.</summary>
internal static class ReportWriter
{
    public static byte[] Write(bool rightToLeft, IReadOnlyList<ReportSheet> sheets)
    {
        using var workbook = new XLWorkbook { RightToLeft = rightToLeft };
        foreach (var sheet in sheets)
        {
            Write(workbook.AddWorksheet(Name(sheet.Name, workbook)), sheet);
        }

        using var stream = new MemoryStream();
        workbook.SaveAs(stream);
        return stream.ToArray();
    }

    /// <summary>اسم الورقة في Excel: 31 حرفًا بلا رموز ممنوعة ولا تكرار. اسم مادة تكتبه المدرسة قد يخالفها.</summary>
    private static string Name(string wanted, XLWorkbook workbook)
    {
        var clean = string.Concat(wanted.Select(c => c is ':' or '\\' or '/' or '?' or '*' or '[' or ']' ? '-' : c)).Trim('\'', ' ');
        clean = clean.Length == 0 ? "-" : clean[..Math.Min(31, clean.Length)];
        for (var (name, n) = (clean, 2); ; n++)
        {
            if (!workbook.Worksheets.Contains(name))
            {
                return name;
            }

            var tail = $" {n}";
            name = clean[..Math.Min(31 - tail.Length, clean.Length)] + tail;
        }
    }

    private static void Write(IXLWorksheet page, ReportSheet sheet)
    {
        page.Cell(1, 1).SetValue(sheet.Title).Style.Font.SetBold().Font.SetFontSize(14);
        for (var i = 0; i < sheet.Notes.Count; i++)
        {
            page.Cell(i + 2, 1).SetValue(sheet.Notes[i]).Style.Font.SetFontColor(XLColor.FromHtml("#5B6472"));
        }

        var head = sheet.Notes.Count + 3;
        for (var c = 0; c < sheet.Columns.Count; c++)
        {
            var cell = page.Cell(head, c + 1);
            cell.SetValue(sheet.Columns[c].Title);
            cell.Style.Font.SetBold().Font.SetFontColor(XLColor.White).Fill.SetBackgroundColor(XLColor.FromHtml("#0E6E66")).Alignment.SetWrapText();
            page.Column(c + 1).Width = sheet.Columns[c].Width;
        }

        for (var r = 0; r < sheet.Rows.Count; r++)
        {
            Row(page, head + 1 + r, sheet.Columns, sheet.Rows[r]);
        }

        if (sheet.Totals is { } totals)
        {
            var line = head + 1 + sheet.Rows.Count;
            Row(page, line, sheet.Columns, totals);
            page.Range(line, 1, line, sheet.Columns.Count).Style.Font.SetBold().Border.SetTopBorder(XLBorderStyleValues.Thin);
        }

        if (sheet.Rows.Count > 0)
        {
            page.Range(head, 1, head + sheet.Rows.Count, sheet.Columns.Count).SetAutoFilter(); // بلا صف الإجمالي
        }

        page.SheetView.FreezeRows(head);
        page.PageSetup.PageOrientation = XLPageOrientation.Landscape;
        page.PageSetup.FitToPages(1, 0);
        page.PageSetup.SetRowsToRepeatAtTop(head, head);
    }

    private static void Row(IXLWorksheet page, int line, IReadOnlyList<ReportColumn> columns, IReadOnlyList<object?> values)
    {
        for (var c = 0; c < values.Count; c++)
        {
            if (values[c] is not { } value)
            {
                continue;
            }

            var cell = page.Cell(line, c + 1);
            cell.Value = value switch
            {
                string text => text, // نص دائمًا: ما يبدأ بـ = لا يصير معادلة
                int number => number,
                decimal number => number,
                DateOnly day => day.ToDateTime(TimeOnly.MinValue),
                DateTime at => at,
                _ => throw new ArgumentException($"No cell for {value.GetType().Name}."),
            };
            cell.Style.NumberFormat.Format = columns[c].Format switch
            {
                ReportFormat.Number when value is not string => "#,##0",
                ReportFormat.Money when value is not string => "#,##0.00",
                ReportFormat.Percent when value is not string => "0.0%",
                ReportFormat.Date when value is not string => "yyyy-mm-dd",
                ReportFormat.DateTime when value is not string => "yyyy-mm-dd hh:mm",
                _ => "@",
            };
        }
    }
}
