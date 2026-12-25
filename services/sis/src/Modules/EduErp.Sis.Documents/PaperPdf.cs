using System.Globalization;
using EduErp.Platform;
using EduErp.Platform.Pdf;
using EduErp.Sis.Contracts;
using SkiaSharp;

namespace EduErp.Sis.Documents;

/// <summary>
/// ورق المدرسة A4: شعارها واسمها، والبيانات بلغتين والتاريخ بالتقويمين، ثم المحتوى، ثم التوقيع ورمز التحقق. يُرسم من اللقطة وحدها، فالورقة نفسها تخرج كل مرة.
/// </summary>
internal sealed class PaperPdf(Uri verifyPage) : IDisposable
{
    private const float Width = 595;
    private const float Height = 842;
    private const float Margin = 39;
    private const float Right = Width - Margin;
    private const float Wide = Right - Margin;

    /// <summary>التوقيع والرمز يبدآن هنا في آخر صفحة.</summary>
    private const float Closing = 684;

    /// <summary>آخر المحتوى في صفحة لها ما بعدها.</summary>
    private const float PageEnd = 790;

    private static readonly SKColor Ink = new(0x1B, 0x24, 0x30);
    private static readonly SKColor Muted = new(0x5B, 0x67, 0x77);
    private static readonly SKColor Rule = new(0xDD, 0xE2, 0xE9);
    private static readonly SKColor Shade = new(0xF6, 0xF8, 0xFA);
    private static readonly SKColor Brand = new(0x0E, 0x6E, 0x66);

    private readonly PdfFonts _fonts = new();
    private PdfText? _made;

    private PdfText Type => _made ??= new PdfText(_fonts);

    /// <summary>وثيقة أو أكثر في ملف واحد (دفعة للطباعة). المحرّك واحد لكل من يطلبه معًا، فتُرسم واحدة بعد أخرى.</summary>
    public byte[] Render(IReadOnlyList<Paper> papers, IReadOnlyDictionary<Guid, byte[]?> logos)
    {
        lock (_fonts)
        {
            // الشعار يُضمَّن مرة واحدة مهما تكررت صفحاته
            var images = logos.Where(l => l.Value is not null).ToDictionary(l => l.Key, l => SKImage.FromEncodedData(l.Value!));
            using var stream = new SKDynamicMemoryWStream();
            var made = papers[0].IssuedAt.UtcDateTime;
            using (var pdf = SKDocument.CreatePdf(stream, new SKDocumentPdfMetadata { Title = papers.Count == 1 ? papers[0].Number : $"{papers[0].Number} - {papers[^1].Number}", Creation = made, Modified = made }))
            {
                foreach (var paper in papers)
                {
                    foreach (var page in Pages(paper, paper.LogoFileId is { } logo ? images.GetValueOrDefault(logo) : null))
                    {
                        page(pdf.BeginPage(Width, Height));
                        pdf.EndPage();
                    }
                }

                pdf.Close();
            }

            foreach (var image in images.Values)
            {
                image.Dispose();
            }

            using var data = stream.DetachAsData();
            return data.ToArray();
        }
    }

    /// <summary>الصفحات صورًا، للمراجعة بالعين.</summary>
    public IReadOnlyList<byte[]> RenderImages(Paper paper, byte[]? logo, float scale = 2)
    {
        lock (_fonts)
        {
            using var image = logo is null ? null : SKImage.FromEncodedData(logo);
            return [.. Pages(paper, image).Select(page =>
            {
                using var surface = SKSurface.Create(new SKImageInfo((int)(Width * scale), (int)(Height * scale)));
                surface.Canvas.Clear(SKColors.White);
                surface.Canvas.Scale(scale);
                page(surface.Canvas);
                using var shot = surface.Snapshot();
                using var png = shot.Encode(SKEncodedImageFormat.Png, 100);
                return png.ToArray();
            })];
        }
    }

    // ---------------------------------------------------------------- الصفحات

    /// <summary>المحتوى خطوات بارتفاعها: ما لا تسعه الصفحة ينتقل كاملًا إلى التي بعدها ومعه رأس جدوله (Head)، والتوقيع والرمز في آخر صفحة.</summary>
    private sealed record Block(float Height, Action<SKCanvas, float> Draw, Block? Head = null);

    private List<Action<SKCanvas>> Pages(Paper paper, SKImage? logo)
    {
        var blocks = paper.Kind switch
        {
            DocumentKinds.ResultNotice => ResultBlocks(paper),
            DocumentKinds.Transcript => TranscriptBlocks(paper),
            _ => CertificateBlocks(paper),
        };
        var pages = new List<List<(Block Block, float Y)>> { new() };
        var y = 214f;
        for (var i = 0; i < blocks.Count; i++)
        {
            // يكفي الباقي كله هذه الصفحة مع التوقيع؟ وإلا فالحد آخر الورقة
            var rest = blocks.Skip(i).Sum(b => b.Height);
            if (y + rest > Closing && y + blocks[i].Height > PageEnd)
            {
                pages.Add([]);
                y = 60;
                if (blocks[i].Head is { } head)
                {
                    pages[^1].Add((head, y));
                    y += head.Height;
                }
            }

            pages[^1].Add((blocks[i], y));
            y += blocks[i].Height;
        }

        if (y > Closing)
        {
            pages.Add([]);
        }

        return [.. pages.Select((page, i) => (Action<SKCanvas>)(canvas =>
        {
            if (i == 0)
            {
                Header(canvas, paper, logo);
                Who(canvas, paper);
            }
            else
            {
                Text(canvas, $"{Title(paper).Ar} · {paper.Student.Name.Ar ?? paper.Student.Name.En}", Right, 38, 9, SKTextAlign.Right, Muted);
            }

            foreach (var (block, at) in page)
            {
                block.Draw(canvas, at);
            }

            if (i == pages.Count - 1)
            {
                Close(canvas, paper);
            }

            Line(canvas, Height - 30);
            Text(canvas, paper.Number, Margin, Height - 18, 7.5f, SKTextAlign.Left, Muted);
            if (pages.Count > 1)
            {
                Text(canvas, string.Create(CultureInfo.InvariantCulture, $"صفحة {i + 1} من {pages.Count}"), Right, Height - 18, 7.5f, SKTextAlign.Right, Muted);
            }

            if (paper.Trial)
            {
                PdfMark.Trial(canvas, Type, Width, Height);
            }
        }))];
    }

    private static LocalizedText Title(Paper paper) => paper.Result is { } r ? PaperWords.ResultTitle(r.Kind) : DocumentKinds.Title(paper.Kind);

    private void Header(SKCanvas canvas, Paper paper, SKImage? logo)
    {
        var x = Right;
        if (logo is not null)
        {
            const float Box = 46;
            var scale = Math.Min(Box * 1.6f / logo.Width, Box / logo.Height);
            var (w, h) = (logo.Width * scale, logo.Height * scale);
            canvas.DrawImage(logo, new SKRect(Right - w, 34 + ((Box - h) / 2), Right, 34 + ((Box + h) / 2)), new SKSamplingOptions(SKFilterMode.Linear, SKMipmapMode.Linear));
            x -= w + 12;
        }

        Text(canvas, Type.Fit(paper.School.Ar ?? paper.School.En ?? "", 290, 14, bold: true), x, 57, 14, SKTextAlign.Right, Ink, bold: true);
        if (paper.School is { Ar: not null, En: { } en })
        {
            Text(canvas, Type.Fit(en, 290, 9), x, 71, 9, SKTextAlign.Right, Muted);
        }

        var title = Title(paper);
        Text(canvas, title.Ar!, Margin, 50, 15, SKTextAlign.Left, Ink, bold: true);
        Text(canvas, title.En!, Margin, 64, 9, SKTextAlign.Left, Muted);
        Text(canvas, paper.Number, Margin, 78, 9.5f, SKTextAlign.Left, Ink, bold: true);
        using var paint = new SKPaint { Color = Brand, StrokeWidth = 1.4f };
        canvas.DrawLine(Margin, 95, Right, 95, paint);
    }

    /// <summary>بيانات الطالب والوثيقة: ستة حقول في صفين.</summary>
    private void Who(SKCanvas canvas, Paper paper)
    {
        var s = paper.Student;
        const float C1 = Right;
        const float C2 = 333;
        const float C3 = 180;
        Field(canvas, s.Female ? "الطالبة" : "الطالب", "Student", s.Name.Ar ?? s.Name.En ?? "", s.Name.Ar is null ? null : s.Name.En, C1, 118, 212);
        var issued = DateOnly.FromDateTime(paper.IssuedAt.ToOffset(TimeSpan.FromHours(3)).DateTime);
        var id = s.IdType switch { "iqama" => ("رقم الإقامة", "Residence ID"), "passport" => ("رقم الجواز", "Passport no"), _ => ("رقم الهوية", "ID number") };
        Field(canvas, id.Item1, id.Item2, paper.Result is null ? s.IdNumber : s.MaskedId, null, C1, 166, 212);
        Field(canvas, "تاريخ الإصدار", "Issued", DualDate.GregorianText(issued), DualDate.HijriText(issued), C2, 166, 145);
        if (paper.Result is { } result)
        {
            Field(canvas, "الصف", "Grade", $"{result.Grade.Ar ?? result.Grade.En} / {result.Section}", result.Grade.Ar is null ? null : result.Grade.En, C2, 118, 145);
            Field(canvas, "الفصل", "Term", PaperWords.Term(result.TermCode, true), paper.ResultYear, C3, 118, 141);
            if (result.Kind != "mid")
            {
                var outcome = PaperWords.Outcome(result.Outcome, result.Basis == "term", s.Female);
                Field(canvas, "الحكم", "Standing", outcome.Ar!, outcome.En, C3, 166, 141);
            }

            return;
        }

        if (paper.Place is { } place)
        {
            Field(canvas, place.EndedOn is null ? "الصف" : "آخر صف", place.EndedOn is null ? "Grade" : "Last grade",
                (place.Grade.Ar ?? place.Grade.En) + (place.Section is { } section ? $" / {section}" : ""), place.Grade.Ar is null ? null : place.Grade.En, C2, 118, 145);
            Field(canvas, "العام الدراسي", "Academic year", place.AcademicYear, null, C3, 118, 141);
        }

        Field(canvas, "تاريخ الميلاد", "Born", DualDate.GregorianText(s.BirthDate), DualDate.HijriText(s.BirthDate), C3, 166, 141);
    }

    /// <summary>التوقيع يسارًا، ورمز التحقق يمينًا، وتحتهما ما ليست إياه هذه الورقة.</summary>
    private void Close(SKCanvas canvas, Paper paper)
    {
        Line(canvas, Closing + 4);
        const float Code = 78;
        PdfQr.Draw(canvas, new Uri(verifyPage, paper.VerifyCode).AbsoluteUri, Right - Code, Closing + 14, Code);
        const float X = Right - Code - 12;
        Text(canvas, "للتحقق امسح الرمز · Scan to verify", X, Closing + 38, 9, SKTextAlign.Right, Ink, bold: true);
        Text(canvas, $"أو افتح {verifyPage.Host}{verifyPage.AbsolutePath.TrimEnd('/')} واكتب", X, Closing + 53, 8.5f, SKTextAlign.Right, Muted);
        Text(canvas, VerifyCode.Show(paper.VerifyCode), X, Closing + 69, 9.5f, SKTextAlign.Right, Ink, bold: true);
        const float Center = Margin + 70;
        if (paper.Signer is { } signer)
        {
            Text(canvas, Type.Fit(signer.Title.Ar ?? signer.Title.En ?? "", 150, 10, bold: true), Center, Closing + 26, 10, SKTextAlign.Center, Ink, bold: true);
            Text(canvas, Type.Fit(signer.Name.Ar ?? signer.Name.En ?? "", 150, 10), Center, Closing + 41, 10, SKTextAlign.Center, Ink);
            if (signer is { Name: { Ar: not null, En: { } name }, Title.En: { } title })
            {
                Text(canvas, Type.Fit($"{name}, {title}", 150, 7.5f), Center, Closing + 53, 7.5f, SKTextAlign.Center, Muted);
            }
        }

        Text(canvas, "التوقيع والختم · Signature and stamp", Center, Closing + 88, 7.5f, SKTextAlign.Center, Muted);
        if (paper.Kind is DocumentKinds.ResultNotice or DocumentKinds.Transcript)
        {
            Text(canvas, "هذه الوثيقة من المدرسة وليست الشهادة الرسمية؛ الشهادة الرسمية رقمية من نظام نور.", Right, Closing + 106, 8, SKTextAlign.Right, Muted);
            Text(canvas, "Not the official certificate, which is issued by Noor.", Margin, Closing + 106, 7, SKTextAlign.Left, Muted);
        }
    }

    // ---------------------------------------------------------------- إشعار النتيجة

    private sealed record Column(string Ar, string En, float Width);

    private List<Block> ResultBlocks(Paper paper)
    {
        var r = paper.Result!;
        var blocks = new List<Block>();
        if (r.Kind == "mid")
        {
            blocks.Add(Head([new("المادة", "Subject", 190), new("أعمال الفصل", "Coursework", Wide - 190)], wideLast: true));
            var row = Math.Clamp((Closing - 214 - 28 - 60) / Math.Max(1, r.Subjects.Count), 18, 27);
            blocks.AddRange(r.Subjects.Select(line => new Block(row, (canvas, y) =>
            {
                Subject(canvas, line.Subject, null, y, row, 182);
                var done = line.Model == "levels" ? PaperWords.Level(line.Level) : string.Join(" · ", line.Parts.Select(p => $"{p.Name?.Ar ?? p.Name?.En} {p.Absence switch { "absent" => "غائب", "excused" => "بعذر", _ => $"{PaperWords.Number(p.Score)}/{PaperWords.Number(p.Max)}" }}"));
                Text(canvas, Type.Fit(done, Wide - 198, 9), Right - 198, y + (row / 2) + 3, 9, SKTextAlign.Right, Ink);
                Line(canvas, y + row);
            })));
            blocks.Add(Space(14));
            blocks.Add(Boxes([("أيام الغياب بلا عذر", "Unexcused days", r.AbsentDays.ToString(CultureInfo.InvariantCulture))]));
            return blocks;
        }

        var parts = new[] { ("tasks", "المهام", "Tasks"), ("tests", "التقويمات", "Tests"), ("final", "النهائي", "Final") }.Where(p => r.Subjects.Any(s => s.Parts.Any(x => x.Code == p.Item1))).ToList();
        var year = r.YearComplete && r.Subjects.Any(s => s.YearMark is not null);
        var columns = parts.Select(p => new Column(p.Item2, p.Item3, 54)).ToList();
        columns.Add(new("الدرجة", "Mark", 50));
        columns.Add(new("التقدير", "Grade", 50));
        if (year)
        {
            columns.Add(new("العام", "Year", 44));
            columns.Add(new("تقديره", "Grade", 44));
        }

        var first = Wide - columns.Sum(c => c.Width);
        columns.Insert(0, new("المادة", "Subject", first));
        var top = Head(columns);
        blocks.Add(top);
        var height = Math.Clamp((Closing - 214 - 28 - 76) / Math.Max(1, r.Subjects.Count), 18, 28);
        blocks.AddRange(r.Subjects.Select(line => new Block(height, (canvas, y) =>
        {
            Subject(canvas, line.Subject, PaperWords.Note(line), y, height, first - 8);
            var x = Right - first;
            foreach (var part in parts)
            {
                var value = line.Parts.FirstOrDefault(p => p.Code == part.Item1);
                Cell(value is null ? "—" : value.Absence switch { "absent" => "غائب", "excused" => "بعذر", _ => PaperWords.Number(value.Score) }, 54);
            }

            var levels = line.Model == "levels";
            Cell(levels ? "—" : PaperWords.Number(line.Mark), 50, bold: true);
            Cell(levels ? PaperWords.Level(line.Level) : PaperWords.Letter(line.Grade), 50);
            if (year)
            {
                Cell(PaperWords.Number(line.YearMark), 44, bold: true);
                Cell(PaperWords.Letter(line.YearGrade), 44);
            }

            Line(canvas, y + height);

            void Cell(string text, float width, bool bold = false)
            {
                Text(canvas, text, x - (width / 2), y + (height / 2) + 3.5f, 9.5f, SKTextAlign.Center, Ink, bold);
                x -= width;
            }
        }, top)));
        var boxes = new List<(string, string, string)>();
        if (paper.Total is { } total)
        {
            boxes.Add(("مجموع الدرجات", "Total", total.ToString(CultureInfo.InvariantCulture)));
        }

        if (r.Average is { } average)
        {
            boxes.Add(("معدل الفصل", "Term avg", PaperWords.Number(average)));
        }

        if (r.YearAverage is { } yearly)
        {
            boxes.Add(("معدل العام", "Year average", PaperWords.Number(yearly)));
        }

        if (r.Conduct is { } conduct)
        {
            boxes.Add(("السلوك", "Conduct", conduct.ToString(CultureInfo.InvariantCulture)));
        }

        boxes.Add(r.Attendance is { } attendance ? ("المواظبة", "Attendance", attendance.ToString(CultureInfo.InvariantCulture)) : ("أيام الغياب بلا عذر", "Unexcused days", r.AbsentDays.ToString(CultureInfo.InvariantCulture)));
        blocks.Add(Space(14));
        blocks.Add(Boxes(boxes));
        return blocks;
    }

    // ---------------------------------------------------------------- السجل الأكاديمي

    private List<Block> TranscriptBlocks(Paper paper)
    {
        const float Row = 16;
        var record = paper.Record!;
        var blocks = new List<Block>();
        foreach (var year in record.Years)
        {
            var terms = year.Terms.Select(t => new Column(PaperWords.Term(t, true), PaperWords.Term(t, false), 62)).ToList();
            var columns = terms.ToList();
            if (year.Basis != "term")
            {
                columns.Add(new("العام", "Year", 50));
            }

            columns.Add(new("التقدير", "Grade", 48));
            columns.Add(new("الحالة", "Status", 66));
            var first = Wide - columns.Sum(c => c.Width);
            columns.Insert(0, new("المادة", "Subject", first));
            // العنوان ورأس الجدول وأول صفين معًا، فلا يبقى عنوان وحده آخر الصفحة
            var head = Head(columns);
            var title = new Block(24 + head.Height, (canvas, y) =>
            {
                var outcome = PaperWords.Outcome(year.Outcome, year.Basis == "term", paper.Student.Female);
                Text(canvas, $"{year.Grade.Ar ?? year.Grade.En} · {year.Code}", Right, y + 14, 11, SKTextAlign.Right, Ink, bold: true);
                Text(canvas, outcome.Ar + (year.Average is { } average ? $" · المعدل {PaperWords.Number(average)}" : ""), Margin, y + 14, 10, SKTextAlign.Left, Ink, bold: true);
                head.Draw(canvas, y + 24);
            });
            blocks.Add(new Block(title.Height + (Row * Math.Min(2, year.Subjects.Count)), (canvas, y) =>
            {
                title.Draw(canvas, y);
                for (var i = 0; i < Math.Min(2, year.Subjects.Count); i++)
                {
                    Line(canvas, year.Subjects[i], y + title.Height + (Row * i));
                }
            }));
            blocks.AddRange(year.Subjects.Skip(2).Select(s => new Block(Row, (canvas, y) => Line(canvas, s, y), title)));
            blocks.Add(Space(12));

            void Line(SKCanvas canvas, RecordSubject s, float y)
            {
                Subject(canvas, s.Subject, null, y, Row, first - 8);
                var x = Right - first;
                foreach (var term in year.Terms)
                {
                    var mark = s.Marks.FirstOrDefault(m => m.TermCode == term);
                    Cell(mark is null ? "" : mark.Mark is { } m ? m.ToString(CultureInfo.InvariantCulture) : mark.Absence is null ? "—" : "غائب", 62);
                }

                if (year.Basis != "term")
                {
                    Cell(PaperWords.Number(s.YearMark), 50, bold: true);
                }

                Cell(s.Level is not null ? PaperWords.Level(s.Level) : PaperWords.Letter(s.YearGrade ?? (s.Marks.Count > 0 ? s.Marks[^1].Grade : null)), 48);
                Cell(PaperWords.SubjectStatus(s.Status).Ar!, 66);
                PaperPdf.Line(canvas, y + Row);

                void Cell(string text, float width, bool bold = false)
                {
                    Text(canvas, text, x - (width / 2), y + 11.5f, 8.5f, SKTextAlign.Center, Ink, bold);
                    x -= width;
                }
            }
        }

        if (record.Cumulative is { Value: { } value } cumulative)
        {
            var boxes = new List<(string, string, string)> { (cumulative.Complete ? "المعدل التراكمي" : "المعدل التراكمي حتى الآن", cumulative.Complete ? "Cumulative" : "So far", PaperWords.Number(value)) };
            boxes.AddRange(cumulative.Years.Where(y => y.Source is not "missing").Select(y => (y.GradeOrder switch { 10 => "الأول الثانوي", 11 => "الثاني الثانوي", _ => "الثالث الثانوي" },
                $"{y.Weight}%", y.Source == "excluded" ? "خارج المملكة" : PaperWords.Number(y.Average))));
            blocks.Add(Boxes(boxes));
            blocks.Add(Space(8));
        }

        if (record.Volunteer is { Hours: > 0 } volunteer)
        {
            blocks.Add(new Block(18, (canvas, y) => Text(canvas, $"العمل التطوعي: {PaperWords.Number(volunteer.Hours)} ساعة، ودرجته {PaperWords.Number(volunteer.Score)} من 100، ولا تدخل في المعدل. · Volunteer work", Right, y + 11, 9, SKTextAlign.Right, Ink)));
        }

        return blocks;
    }

    // ---------------------------------------------------------------- الشهادات والإفادة

    private List<Block> CertificateBlocks(Paper paper)
    {
        var (arabic, english) = PaperWords.Certificate(paper);
        var blocks = new List<Block> { Space(26) };
        foreach (var paragraph in arabic)
        {
            blocks.AddRange(Type.Wrap(paragraph, Wide, 13, 40).Select(line => new Block(24, (canvas, y) => Text(canvas, line, Right, y + 14, 13, SKTextAlign.Right, Ink))));
            blocks.Add(Space(8));
        }

        blocks.Add(Space(14));
        foreach (var paragraph in english)
        {
            blocks.AddRange(Type.Wrap(paragraph, Wide, 10, 40).Select(line => new Block(16, (canvas, y) => Text(canvas, line, Margin, y + 10, 10, SKTextAlign.Left, Muted))));
            blocks.Add(Space(6));
        }

        return blocks;
    }

    // ---------------------------------------------------------------- أدوات

    private static Block Space(float height) => new(height, (_, _) => { });

    private Block Head(IReadOnlyList<Column> columns, bool wideLast = false) => new(28, (canvas, y) =>
    {
        using (var shade = new SKPaint { Color = Shade })
        {
            canvas.DrawRect(Margin, y, Wide, 28, shade);
        }

        var x = Right;
        for (var i = 0; i < columns.Count; i++)
        {
            var c = columns[i];
            var start = i == 0 || (wideLast && i == columns.Count - 1);
            var (at, align) = start ? (x - 8, SKTextAlign.Right) : (x - (c.Width / 2), SKTextAlign.Center);
            Text(canvas, c.Ar, at, y + 12, 8.5f, align, Ink, bold: true);
            Text(canvas, c.En, at, y + 22.5f, 7, align, Muted);
            x -= c.Width;
        }

        Line(canvas, y + 28);
    });

    /// <summary>اسم المادة وبجانبه الإنجليزي، وتحته الملاحظة إن وُجدت.</summary>
    private void Subject(SKCanvas canvas, LocalizedText subject, string? note, float y, float row, float width)
    {
        var name = Type.Fit(subject.Ar ?? subject.En ?? "", width, 9.5f, bold: true);
        var baseline = note is null || row < 24 ? y + (row / 2) + 3.5f : y + (row / 2) - 1;
        Text(canvas, name, Right - 8, baseline, 9.5f, SKTextAlign.Right, Ink, bold: true);
        var used = Type.Measure(name, 9.5f, bold: true) + 6;
        var aside = note is not null && row < 24 ? note : subject.Ar is null ? null : subject.En;
        if (aside is not null && width - used > 30)
        {
            Text(canvas, Type.Fit(aside, width - used, 7.5f), Right - 8 - used, baseline, 7.5f, SKTextAlign.Right, Muted);
        }

        if (note is not null && row >= 24)
        {
            Text(canvas, Type.Fit(note, width, 7.5f), Right - 8, baseline + 10.5f, 7.5f, SKTextAlign.Right, Muted);
        }
    }

    private Block Boxes(List<(string Ar, string En, string Value)> boxes) => new(50, (canvas, y) =>
    {
        const float Gap = 9;
        var width = Math.Min(160, (Wide - (Gap * (boxes.Count - 1))) / boxes.Count);
        using var border = new SKPaint { Color = Rule, StrokeWidth = 0.8f, Style = SKPaintStyle.Stroke, IsAntialias = true };
        for (var i = 0; i < boxes.Count; i++)
        {
            var right = Right - (i * (width + Gap));
            canvas.DrawRoundRect(right - width, y, width, 48, 6, 6, border);
            Text(canvas, Type.Fit($"{boxes[i].Ar} · {boxes[i].En}", width - 14, 7.5f), right - 8, y + 16, 7.5f, SKTextAlign.Right, Muted);
            Text(canvas, Type.Fit(boxes[i].Value, width - 14, 15, bold: true), right - 8, y + 36, 15, SKTextAlign.Right, Ink, bold: true);
        }
    });

    private void Field(SKCanvas canvas, string ar, string en, string value, string? second, float right, float y, float width)
    {
        Text(canvas, $"{ar} · {en}", right, y, 7.5f, SKTextAlign.Right, Muted);
        Text(canvas, Type.Fit(value, width, 10.5f, bold: true), right, y + 14, 10.5f, SKTextAlign.Right, Ink, bold: true);
        if (second is not null)
        {
            Text(canvas, Type.Fit(second, width, 8), right, y + 26, 8, SKTextAlign.Right, Muted);
        }
    }

    private void Text(SKCanvas canvas, string text, float x, float y, float size, SKTextAlign align, SKColor color, bool bold = false) => Type.Draw(canvas, text, x, y, size, align, color, bold);

    private static void Line(SKCanvas canvas, float y)
    {
        using var paint = new SKPaint { Color = Rule, StrokeWidth = 0.7f };
        canvas.DrawLine(Margin, y, Right, y, paint);
    }

    public void Dispose()
    {
        _made?.Dispose();
        _fonts.Dispose();
    }
}
