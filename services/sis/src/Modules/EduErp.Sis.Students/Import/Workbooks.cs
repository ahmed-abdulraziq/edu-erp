using System.Globalization;
using System.IO.Compression;
using ClosedXML.Excel;
using static EduErp.Sis.Students.Import.ImportText;

namespace EduErp.Sis.Students.Import;

internal sealed record SheetRow(int Number, IReadOnlyList<string?> Cells);

internal sealed record Sheet(int HeaderRow, IReadOnlyList<string> Columns, IReadOnlyList<SheetRow> Rows);

/// <summary>ملف لا يُقرأ أصلًا: ليس xlsx، أو تالف، أو أكبر من الحد. الرمز تترجمه الواجهة.</summary>
internal sealed class WorkbookException(string code) : Exception(code)
{
    public string Code { get; } = code;
}

/// <summary>قراءة ملف Excel المرفوع: نصوص كما تظهر، والتواريخ بصيغة واحدة. الملف من خارجنا، فحجمه بعد فك الضغط محدود.</summary>
internal static class WorkbookReader
{
    public const int MaxBytes = 5 * 1024 * 1024;
    public const int MaxRows = 5000;
    private const int MaxColumns = 60;
    private const long MaxExpandedBytes = 200L * 1024 * 1024;

    public static Sheet Read(MemoryStream file) => Read(file, c => ImportFields.Match(c) is not null);

    public static Sheet Read(MemoryStream file, Func<string?, bool> knownHeader)
    {
        EnsureSafe(file);
        file.Position = 0;
        XLWorkbook workbook;
        try
        {
            workbook = new XLWorkbook(file);
        }
#pragma warning disable CA1031 // ملف المستخدم قد يكون أي شيء، وكل ما لا تفهمه المكتبة ملف غير صالح
        catch (Exception)
#pragma warning restore CA1031
        {
            throw new WorkbookException("import_file_unreadable");
        }

        using (workbook)
        {
            var sheet = workbook.Worksheets.FirstOrDefault(w => w.Visibility == XLWorksheetVisibility.Visible && w.LastCellUsed(XLCellsUsedOptions.Contents) is not null)
                ?? throw new WorkbookException("import_file_empty");
            var width = sheet.LastColumnUsed(XLCellsUsedOptions.Contents)!.ColumnNumber();
            if (width > MaxColumns)
            {
                throw new WorkbookException("import_too_many_columns");
            }

            var rows = new List<SheetRow>();
            foreach (var row in sheet.RowsUsed(XLCellsUsedOptions.Contents))
            {
                var cells = Enumerable.Range(1, width).Select(c => Text(row.Cell(c))).ToList();
                if (cells.Any(c => c is not null))
                {
                    rows.Add(new SheetRow(row.RowNumber(), cells));
                }

                if (rows.Count > MaxRows + 10)
                {
                    throw new WorkbookException("import_too_many_rows");
                }
            }

            // ملفات المدارس قد تبدأ بعنوان وتاريخ قبل رؤوس الأعمدة: الصف الأكثر أسماء معروفة في أول عشرة هو الرؤوس
            if (rows.Count == 0)
            {
                throw new WorkbookException("import_file_empty");
            }

            var header = rows.Take(10).MaxBy(r => r.Cells.Count(knownHeader))!;
            var data = rows.Where(r => r.Number > header.Number).ToList();
            return data.Count == 0 ? throw new WorkbookException("import_file_empty")
                : data.Count > MaxRows ? throw new WorkbookException("import_too_many_rows")
                : new Sheet(header.Number, [.. header.Cells.Select(c => Clean(c))], data);
        }
    }

    private static string? Text(IXLCell cell)
    {
        var value = cell.HasFormula ? cell.CachedValue : cell.Value;
        var text = value.Type switch
        {
            XLDataType.DateTime => value.GetDateTime().ToString("yyyy-MM-dd", CultureInfo.InvariantCulture),
            XLDataType.Number => value.GetNumber() is var n && Math.Abs(n) < 1e15 && n == Math.Truncate(n)
                ? ((long)n).ToString(CultureInfo.InvariantCulture) : value.GetNumber().ToString("R", CultureInfo.InvariantCulture),
            XLDataType.Blank or XLDataType.Error => null,
            _ => value.ToString(CultureInfo.InvariantCulture),
        };
        text = Clean(text);
        return text.Length == 0 ? null : text.Length > 500 ? text[..500] : text;
    }

    /// <summary>xlsx ملف مضغوط: ملف صغير قد ينفك إلى جيجابايتات. يُفك مرة بلا حفظ، ويُرفض ما يتجاوز الحد.</summary>
    private static void EnsureSafe(MemoryStream file)
    {
        try
        {
            using var zip = new ZipArchive(file, ZipArchiveMode.Read, leaveOpen: true);
            if (zip.GetEntry("[Content_Types].xml") is null)
            {
                throw new WorkbookException("import_file_unreadable");
            }

            var buffer = new byte[81920];
            long total = 0;
            foreach (var entry in zip.Entries)
            {
                using var stream = entry.Open();
                int read;
                while ((read = stream.Read(buffer)) > 0)
                {
                    total += read;
                    if (total > MaxExpandedBytes)
                    {
                        throw new WorkbookException("import_file_too_large");
                    }
                }
            }
        }
        catch (InvalidDataException)
        {
            throw new WorkbookException("import_file_unreadable");
        }
    }
}

/// <summary>ما يُنزَّل من صفحة الاستيراد: القالب بقوائم المدرسة نفسها، وملف الأخطاء.</summary>
internal static class WorkbookWriter
{
    public const string ContentType = "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet";

    public static readonly IReadOnlyDictionary<string, (string Ar, string En)[]> Choices = new Dictionary<string, (string, string)[]>
    {
        [ImportFields.Gender] = [("ذكر", "Male"), ("أنثى", "Female")],
        [ImportFields.IdType] = [("هوية وطنية", "National ID"), ("إقامة", "Iqama"), ("جواز سفر", "Passport"), ("هوية خليجية", "GCC ID")],
        [ImportFields.GuardianRelationship] = [("أب", "Father"), ("أم", "Mother"), ("ولي", "Guardian"), ("أخرى", "Other")],
    };

    /// <summary>القالب: صف رؤوس، وقوائم اختيار بصفوف المدرسة وشعبها، وورقة إرشادات بمثال.</summary>
    public static byte[] Template(bool arabic, IReadOnlyList<string> grades, IReadOnlyList<string> sections)
    {
        using var workbook = new XLWorkbook { RightToLeft = arabic };
        var sheet = workbook.AddWorksheet(arabic ? "الطلاب" : "Students");
        var lists = workbook.AddWorksheet(arabic ? "القوائم" : "Lists");
        var help = workbook.AddWorksheet(arabic ? "إرشادات" : "Instructions");
        lists.Visibility = XLWorksheetVisibility.Hidden;

        for (var i = 0; i < ImportFields.All.Count; i++)
        {
            var field = ImportFields.All[i];
            var cell = sheet.Cell(1, i + 1);
            cell.SetValue((arabic ? field.Label.Ar : field.Label.En) + (field.Required ? " *" : ""));
            Header(cell, field.Required);
            sheet.Column(i + 1).Width = field.Code is ImportFields.NameAr or ImportFields.NameEn or ImportFields.GuardianName or ImportFields.Guardian2Name ? 30 : 20;
            sheet.Column(i + 1).Style.NumberFormat.Format = "@"; // نص: لا يضيع الصفر من أول الجوال

            var choices = field.Code switch
            {
                ImportFields.Grade => grades,
                ImportFields.Section => sections,
                ImportFields.Guardian2Relationship => Labels(ImportFields.GuardianRelationship, arabic),
                _ when Choices.ContainsKey(field.Code) => Labels(field.Code, arabic),
                _ => [],
            };
            if (choices.Count > 0)
            {
                for (var r = 0; r < choices.Count; r++)
                {
                    lists.Cell(r + 1, i + 1).SetValue(choices[r]);
                }

                var validation = sheet.Range(2, i + 1, WorkbookReader.MaxRows + 1, i + 1).CreateDataValidation();
                validation.List(lists.Range(1, i + 1, choices.Count, i + 1), true);
                validation.ErrorStyle = XLErrorStyle.Warning;
            }
        }

        sheet.SheetView.FreezeRows(1);

        string[] lines = arabic
            ? ["اكتب كل طالب في صف في ورقة «الطلاب». الأعمدة المعلّمة بنجمة مطلوبة.",
               "تاريخ الميلاد: 2016-03-14 أو 14/03/2016، أو هجري مثل 1437/06/05 فيُحوّل.",
               "الجوال: 05XXXXXXXX، أو رقم دولي يبدأ بـ +.",
               "الصف كما في الهيكل الأكاديمي (اسمه أو رمزه)، والشعبة برمزها أو اتركها فارغة وتُوزَّع لاحقًا.",
               "الإخوة: اكتب جوال ولي الأمر نفسه في صف كل منهم، فيُعرفون إخوة.",
               "ولي الأمر الأول هو المسؤول ماليًا وجهة الاتصال الأولى. الثاني اختياري.",
               "لا يُستورد الملف وفيه خطأ واحد: صحّح ما في ملف الأخطاء وأعد رفعه."]
            : ["One student per row in the “Students” sheet. Columns with a star are required.",
               "Birth date: 2016-03-14 or 14/03/2016 (day first), or Hijri such as 1437/06/05, which is converted.",
               "Mobile: 05XXXXXXXX, or an international number starting with +.",
               "Grade as in the academic structure (name or code). Section by its code, or leave it empty and place later.",
               "Siblings: use the same guardian mobile in each row, and they become siblings.",
               "The first guardian pays the fees and is the primary contact. The second is optional.",
               "A file with any error is not imported: correct the rows in the error file and upload it again."];
        for (var i = 0; i < lines.Length; i++)
        {
            help.Cell(i + 1, 1).SetValue(lines[i]);
        }

        help.Column(1).Width = 110;
        return Save(workbook);
    }

    /// <summary>صفوف الملف كلها كما رُفعت، والخلايا التي فيها مشكلة ملوّنة، والمشكلة والمطلوب في آخر الصف. يُصحَّح ويُرفع نفسه.</summary>
    public static byte[] Report(bool arabic, IReadOnlyList<string> columns, IReadOnlyDictionary<string, int> mapping,
        IEnumerable<(int Row, IReadOnlyList<string?> Cells, IReadOnlyList<ImportIssue> Issues)> rows)
    {
        using var workbook = new XLWorkbook { RightToLeft = arabic };
        var sheet = workbook.AddWorksheet(arabic ? "الطلاب" : "Students");
        string[] added = arabic ? ["نتيجة الفحص", "المطلوب"] : ["Check result", "What to do"];
        for (var i = 0; i < columns.Count + added.Length; i++)
        {
            var cell = sheet.Cell(1, i + 1);
            cell.SetValue(i < columns.Count ? columns[i] : added[i - columns.Count]);
            Header(cell, required: false);
            sheet.Column(i + 1).Width = i < columns.Count ? 20 : 50;
            sheet.Column(i + 1).Style.NumberFormat.Format = "@";
        }

        var line = 2;
        foreach (var (_, cells, issues) in rows)
        {
            for (var i = 0; i < cells.Count; i++)
            {
                if (cells[i] is { } text)
                {
                    sheet.Cell(line, i + 1).SetValue(text); // نص دائمًا: ما يبدأ بـ = لا يصير معادلة
                }
            }

            foreach (var issue in issues.OrderBy(i => i.Severity == ImportIssue.Error ? 1 : 0))
            {
                if (issue.Field is not null && mapping.TryGetValue(issue.Field, out var column))
                {
                    sheet.Cell(line, column + 1).Style.Fill.BackgroundColor =
                        XLColor.FromHtml(issue.Severity == ImportIssue.Error ? "#FCE8E6" : "#FDF1DC");
                }
            }

            string Join(Func<ImportIssue, Platform.LocalizedText> pick) =>
                string.Join(" · ", issues.OrderBy(i => i.Severity == ImportIssue.Error ? 0 : 1).Select(i => (arabic ? pick(i).Ar : pick(i).En)!).Distinct());
            sheet.Cell(line, columns.Count + 1).SetValue(Join(i => i.Message));
            sheet.Cell(line, columns.Count + 2).SetValue(Join(i => i.Fix));
            line++;
        }

        sheet.SheetView.FreezeRows(1);
        return Save(workbook);
    }

    /// <summary>ملف بسيط: رؤوس وصفوف نصية، وورقة إرشادات إن وُجدت.</summary>
    public static byte[] Simple(bool rightToLeft, string sheetName, IReadOnlyList<(string Title, bool Required)> columns, IReadOnlyList<IReadOnlyList<string?>> rows, IReadOnlyList<string> help)
    {
        using var workbook = new XLWorkbook { RightToLeft = rightToLeft };
        var sheet = workbook.AddWorksheet(sheetName);
        for (var i = 0; i < columns.Count; i++)
        {
            var cell = sheet.Cell(1, i + 1);
            cell.SetValue(columns[i].Title + (columns[i].Required ? " *" : ""));
            Header(cell, columns[i].Required);
            sheet.Column(i + 1).Width = 26;
            sheet.Column(i + 1).Style.NumberFormat.Format = "@";
        }

        for (var r = 0; r < rows.Count; r++)
        {
            for (var c = 0; c < rows[r].Count; c++)
            {
                if (rows[r][c] is { } text)
                {
                    sheet.Cell(r + 2, c + 1).SetValue(text); // نص دائمًا: ما يبدأ بـ = لا يصير معادلة
                }
            }
        }

        sheet.SheetView.FreezeRows(1);
        if (help.Count > 0)
        {
            var page = workbook.AddWorksheet(rightToLeft ? "إرشادات" : "Instructions");
            for (var i = 0; i < help.Count; i++)
            {
                page.Cell(i + 1, 1).SetValue(help[i]);
            }

            page.Column(1).Width = 110;
        }

        return Save(workbook);
    }

    private static List<string> Labels(string field, bool arabic) => [.. Choices[field].Select(c => arabic ? c.Ar : c.En)];

    private static void Header(IXLCell cell, bool required)
    {
        cell.Style.Font.Bold = true;
        cell.Style.Font.FontColor = XLColor.White;
        cell.Style.Fill.BackgroundColor = XLColor.FromHtml(required ? "#0E6E66" : "#5B6472");
        cell.Style.Alignment.WrapText = true;
    }

    private static byte[] Save(XLWorkbook workbook)
    {
        using var stream = new MemoryStream();
        workbook.SaveAs(stream);
        return stream.ToArray();
    }
}
