using HarfBuzzSharp;
using SkiaSharp;
using SkiaSharp.HarfBuzz;

namespace EduErp.Sis.Fees.Documents;

/// <summary>خط المستند بوزنيه، مضمّن في الخدمة: الحاوية بلا خطوط.</summary>
internal sealed class PdfFonts : IDisposable
{
    public PdfFonts()
    {
        Regular = Load("IBMPlexSansArabic-Regular.ttf");
        Bold = Load("IBMPlexSansArabic-SemiBold.ttf");
    }

    public SKTypeface Regular { get; }

    public SKTypeface Bold { get; }

    private static SKTypeface Load(string name)
    {
        using var stream = typeof(PdfFonts).Assembly.GetManifestResourceStream(name) ?? throw new InvalidOperationException($"Missing font {name}.");
        using var data = SKData.Create(stream);
        return SKTypeface.FromData(data);
    }

    public void Dispose()
    {
        Regular.Dispose();
        Bold.Dispose();
    }
}

/// <summary>
/// سطر نص مشكّل: العربية بحروفها الموصولة، والأرقام واللاتينية داخلها باتجاهها. تقسيم الاتجاه هنا مبسط (مستويان)،
/// وهو كافٍ لأسماء وأرقام ومبالغ في سطر واحد.
/// </summary>
internal sealed class PdfText(PdfFonts fonts) : IDisposable
{
    private readonly SKShaper _regular = new(fonts.Regular);
    private readonly SKShaper _bold = new(fonts.Bold);

    private sealed record Run(string Text, bool RightToLeft);

    /// <summary>عرض النص بحجمه.</summary>
    public float Measure(string text, float size, bool bold = false)
    {
        using var font = Font(size, bold);
        return Runs(text).Sum(r => Shape(r, font, bold).Width);
    }

    /// <summary>يرسم عند <paramref name="x"/>: يبدأ منها (Left)، أو ينتهي عندها (Right)، أو يتوسطها.</summary>
    public void Draw(SKCanvas canvas, string text, float x, float y, float size, SKTextAlign align, SKColor color, bool bold = false)
    {
        using var font = Font(size, bold);
        using var paint = new SKPaint { Color = color, IsAntialias = true };
        var runs = Runs(text).Select(r => Shape(r, font, bold)).ToList();
        var width = runs.Sum(r => r.Width);
        var at = align switch { SKTextAlign.Right => x - width, SKTextAlign.Center => x - (width / 2), _ => x };
        // ترتيب العرض من اليسار: في نص أصله عربي تُعكس المقاطع، والأول منها يمينًا
        foreach (var run in IsRightToLeft(text) ? Enumerable.Reverse(runs) : runs)
        {
            using var builder = new SKTextBlobBuilder();
            var buffer = builder.AllocatePositionedRun(font, run.Glyphs.Length);
            buffer.SetGlyphs(run.Glyphs);
            buffer.SetPositions(run.Positions);
            using var blob = builder.Build();
            if (blob is not null)
            {
                canvas.DrawText(blob, at, y, paint);
            }

            at += run.Width;
        }
    }

    /// <summary>يقصّ السطر بنقاط إن زاد على العرض، ولا يتركه يعلو عمودًا آخر.</summary>
    public string Fit(string text, float width, float size, bool bold = false)
    {
        if (Measure(text, size, bold) <= width)
        {
            return text;
        }

        var length = text.Length;
        while (length > 1 && Measure(text[..length].TrimEnd() + "…", size, bold) > width)
        {
            length--;
        }

        return text[..length].TrimEnd() + "…";
    }

    /// <summary>يقسم النص أسطرًا عند المسافات، بحد أقصى، والأخير يُقصّ.</summary>
    public IReadOnlyList<string> Wrap(string text, float width, float size, int maxLines, bool bold = false)
    {
        var lines = new List<string>();
        var current = "";
        foreach (var word in text.Split(' ', StringSplitOptions.RemoveEmptyEntries))
        {
            var next = current.Length == 0 ? word : $"{current} {word}";
            if (current.Length == 0 || lines.Count == maxLines - 1 || Measure(next, size, bold) <= width)
            {
                current = next;
                continue;
            }

            lines.Add(current);
            current = word;
        }

        lines.Add(Fit(current, width, size, bold));
        return lines;
    }

    private SKFont Font(float size, bool bold) => new(bold ? fonts.Bold : fonts.Regular, size) { Subpixel = true, Edging = SKFontEdging.Antialias };

    private (ushort[] Glyphs, SKPoint[] Positions, float Width) Shape(Run run, SKFont font, bool bold)
    {
        using var buffer = new HarfBuzzSharp.Buffer();
        buffer.AddUtf16(run.Text);
        buffer.GuessSegmentProperties();
        buffer.Direction = run.RightToLeft ? Direction.RightToLeft : Direction.LeftToRight;
        var shaped = (bold ? _bold : _regular).Shape(buffer, font);
        return ([.. shaped.Codepoints.Select(c => (ushort)c)], shaped.Points, shaped.Width);
    }

    private static bool IsRightToLeft(string text) => text.FirstOrDefault(c => IsArabic(c) || char.IsAsciiLetter(c)) is var c && IsArabic(c);

    /// <summary>مقاطع بترتيب الكتابة. المحايد (مسافة وترقيم) يتبع ما قبله إن وافقه ما بعده، وإلا اتجاه السطر.</summary>
    private static List<Run> Runs(string text)
    {
        var rtlBase = IsRightToLeft(text);
        var levels = new bool?[text.Length];
        for (var i = 0; i < text.Length; i++)
        {
            levels[i] = IsArabic(text[i]) ? true : char.IsLetterOrDigit(text[i]) ? false : null;
        }

        for (var i = 0; i < levels.Length; i++)
        {
            if (levels[i] is not null)
            {
                continue;
            }

            var end = i;
            while (end < levels.Length && levels[end] is null)
            {
                end++;
            }

            var before = i == 0 ? rtlBase : levels[i - 1]!.Value;
            var after = end == levels.Length ? rtlBase : levels[end]!.Value;
            var level = before == after ? before : rtlBase;
            for (; i < end; i++)
            {
                levels[i] = level;
            }

            i--;
        }

        var runs = new List<Run>();
        for (var start = 0; start < text.Length;)
        {
            var end = start;
            while (end < text.Length && levels[end] == levels[start])
            {
                end++;
            }

            var part = text[start..end];
            runs.Add(new Run(part, levels[start]!.Value));
            start = end;
        }

        return runs;
    }


    private static bool IsArabic(char c) => c is (>= '\u0590' and <= '\u08FF' and not (>= '\u0660' and <= '\u0669')) or (>= '\uFB1D' and <= '\uFEFF');

    public void Dispose()
    {
        _regular.Dispose();
        _bold.Dispose();
    }
}
