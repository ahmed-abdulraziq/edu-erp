using System.Globalization;
using EduErp.Platform;
using EduErp.Sis.Contracts;
using EduErp.Sis.Fees.Billing;
using QRCoder;
using SkiaSharp;

namespace EduErp.Sis.Fees.Documents;

internal sealed record DocumentLine(LocalizedText Item, LocalizedText Student, string StudentNumber, decimal Amount, decimal Discount, string TaxCode, decimal TaxRate, decimal Tax)
{
    public decimal Net => Amount - Discount;
}

/// <summary>ما يُطبع: فاتورة، أو رصيد افتتاحي (بلا QR)، أو إشعار دائن على فاتورة بسببه.</summary>
internal sealed record DocumentModel(
    string Kind, string Number, DateTimeOffset IssuedAt, DateOnly? DueOn, string Currency, SellerDetails? Seller, LocalizedText Guardian,
    IReadOnlyList<DocumentLine> Lines, string? Qr, string? CorrectedNumber = null, string? Reason = null)
{
    public const string Invoice = "invoice";
    public const string OpeningBalance = "opening_balance";
    public const string CreditNote = "credit_note";

    public static DocumentModel From(InvoiceDetail invoice, InvoiceSnapshot snapshot, string? qr) => new(
        invoice.IsOpeningBalance ? OpeningBalance : Invoice, invoice.Number, invoice.IssuedAt, invoice.DueOn, invoice.Currency, snapshot.Seller, invoice.Guardian,
        [.. invoice.Lines.Select(l => new DocumentLine(l.Item, snapshot.Student(l.StudentId).Name, snapshot.Student(l.StudentId).Number, l.Amount, l.Discount, l.TaxCode, l.TaxRate, l.TaxAmount))], qr);
}

/// <summary>
/// مستند A4 بلغتين: كل عنوان بالعربية ثم الإنجليزية، والتاريخان الميلادي والهجري، ورمز QR كما وقّعته وحدة فاتورة.
/// يُرسم من لقطة الفاتورة، فالمستند نفسه يخرج في كل مرة.
/// </summary>
internal sealed partial class FeeDocument : IDisposable
{
    private const float Width = 595;
    private const float Height = 842;
    private const float Margin = 40;
    private const float Right = Width - Margin;
    private const float BodyEnd = Height - 60;

    private static readonly SKColor Ink = new(0x1B, 0x24, 0x30);
    private static readonly SKColor Muted = new(0x5B, 0x67, 0x77);
    private static readonly SKColor Rule = new(0xD5, 0xDB, 0xE3);
    private static readonly SKColor Shade = new(0xF3, 0xF5, 0xF8);

    // أعمدة الجدول من اليمين: حافتها اليمنى وعرضها
    private static readonly (string Ar, string En, float Width)[] Columns =
        [("البند", "Item", 171), ("المبلغ", "Amount", 62), ("الخصم", "Discount", 58), ("الصافي", "Net", 62), ("الضريبة %", "VAT %", 48), ("الضريبة", "VAT", 50), ("الإجمالي", "Total", 64)];

    private readonly PdfFonts _fonts = new();
    private readonly PdfText _text;

    public FeeDocument() => _text = new PdfText(_fonts);

    /// <summary>المحرّك يُستعمل من أكثر من طلب معًا، وتشكيل النص ليس آمنًا بينها: واحد في كل مرة. المستند أجزاء من الثانية.</summary>
    public byte[] Render(DocumentModel model)
    {
        lock (_text)
        {
            var pages = Pages(model);
            using var stream = new SKDynamicMemoryWStream();
            using (var pdf = SKDocument.CreatePdf(stream, new SKDocumentPdfMetadata { Title = model.Number, Creation = model.IssuedAt.UtcDateTime, Modified = model.IssuedAt.UtcDateTime }))
            {
                for (var i = 0; i < pages.Count; i++)
                {
                    var canvas = pdf.BeginPage(Width, Height);
                    pages[i](canvas);
                    Footer(canvas, model, i + 1, pages.Count);
                    pdf.EndPage();
                }

                pdf.Close();
            }

            using var data = stream.DetachAsData();
            return data.ToArray();
        }
    }

    /// <summary>الصفحة الأولى بصورة PNG، للمراجعة بالعين.</summary>
    public byte[] RenderImage(DocumentModel model, float scale = 2)
    {
        lock (_text)
        {
            using var surface = SKSurface.Create(new SKImageInfo((int)(Width * scale), (int)(Height * scale)));
            surface.Canvas.Clear(SKColors.White);
            surface.Canvas.Scale(scale);
            var pages = Pages(model);
            pages[0](surface.Canvas);
            Footer(surface.Canvas, model, 1, pages.Count);
            using var image = surface.Snapshot();
            using var data = image.Encode(SKEncodedImageFormat.Png, 100);
            return data.ToArray();
        }
    }

    // ---------------------------------------------------------------- التوزيع على الصفحات

    private List<Action<SKCanvas>> Pages(DocumentModel model)
    {
        const float Row = 32;
        const float Closing = 190; // الإجماليات وQR تبقى معًا
        var pages = new List<Action<SKCanvas>>();
        var rest = new Queue<DocumentLine>(model.Lines);
        var first = true;
        while (true)
        {
            var top = first ? HeaderHeight(model) : Margin;
            var room = (int)((BodyEnd - top - 30) / Row);
            var last = rest.Count * Row <= BodyEnd - top - 30 - Closing;
            var take = Enumerable.Range(0, Math.Min(last ? rest.Count : room, rest.Count)).Select(_ => rest.Dequeue()).ToList();
            var isFirst = first;
            pages.Add(canvas =>
            {
                if (isFirst)
                {
                    Header(canvas, model);
                }

                var y = Table(canvas, take, top, Row);
                if (last)
                {
                    Totals(canvas, model, y + 16);
                }
            });
            first = false;
            if (last)
            {
                return pages;
            }
        }
    }

    // ---------------------------------------------------------------- الأجزاء

    private static float HeaderHeight(DocumentModel model) => model.Kind == DocumentModel.CreditNote ? 268 : 244;

    private void Header(SKCanvas canvas, DocumentModel model)
    {
        var (ar, en) = model.Kind switch
        {
            DocumentModel.CreditNote => ("إشعار دائن", "Simplified Credit Note"),
            DocumentModel.OpeningBalance => ("فاتورة رصيد افتتاحي", "Opening Balance"),
            _ => ("فاتورة ضريبية مبسطة", "Simplified Tax Invoice"),
        };
        Text(canvas, ar, Right, 58, 19, SKTextAlign.Right, Ink, bold: true);
        Text(canvas, en, Right, 76, 10.5f, SKTextAlign.Right, Muted);
        Text(canvas, model.Number, Margin, 58, 15, SKTextAlign.Left, Ink, bold: true);
        Line(canvas, 90);

        var y = 110f;
        if (model.Seller is { } seller)
        {
            Text(canvas, _text.Fit(seller.RegistrationName, Right - Margin, 12.5f, bold: true), Right, y, 12.5f, SKTextAlign.Right, Ink, bold: true);
            Text(canvas, _text.Fit($"{seller.BuildingNumber} {seller.Street}، {seller.District}، {seller.City} {seller.PostalZone}", Right - Margin, 9), Right, y + 16, 9, SKTextAlign.Right, Muted);
            Pair(canvas, "الرقم الضريبي", "VAT no", seller.VatNumber, Right, y + 32);
            Pair(canvas, "السجل التجاري", "CR no", seller.CommercialRegistration, Width / 2 - 8, y + 32);
        }

        y += 50;
        Line(canvas, y);
        var issued = DateOnly.FromDateTime(model.IssuedAt.ToOffset(TimeSpan.FromHours(3)).DateTime);
        var time = model.IssuedAt.ToOffset(TimeSpan.FromHours(3)).ToString("HH:mm", CultureInfo.InvariantCulture);
        Field(canvas, "ولي الأمر", "Guardian", model.Guardian.Ar ?? model.Guardian.En ?? "", model.Guardian.Ar is null ? null : model.Guardian.En, Right, y + 18, 170);
        Field(canvas, "تاريخ الإصدار", "Issue date", $"{DualDate.GregorianText(issued)} الساعة {time}", DualDate.HijriText(issued), 370, y + 18, 160);
        if (model.DueOn is { } due)
        {
            Field(canvas, "تاريخ الاستحقاق", "Due date", DualDate.GregorianText(due), DualDate.HijriText(due), 190, y + 18, 150);
        }
        else if (model.CorrectedNumber is not null)
        {
            Field(canvas, "على الفاتورة", "Invoice", model.CorrectedNumber, null, 190, y + 18, 150);
        }

        if (model.Reason is not null)
        {
            Text(canvas, _text.Fit($"السبب: {model.Reason}", Right - Margin, 9.5f), Right, y + 84, 9.5f, SKTextAlign.Right, Ink);
        }
    }

    private float Table(SKCanvas canvas, List<DocumentLine> lines, float top, float rowHeight)
    {
        using (var shade = new SKPaint { Color = Shade })
        {
            canvas.DrawRect(Margin, top, Right - Margin, 30, shade);
        }

        var x = Right - 8;
        foreach (var (ar, en, width) in Columns)
        {
            var item = ar == Columns[0].Ar;
            Text(canvas, ar, item ? x : x - width + 12, top + 13, 8.5f, item ? SKTextAlign.Right : SKTextAlign.Left, Ink, bold: true);
            Text(canvas, en, item ? x : x - width + 12, top + 24, 7.5f, item ? SKTextAlign.Right : SKTextAlign.Left, Muted);
            x -= width;
        }

        var y = top + 30;
        foreach (var line in lines)
        {
            x = Right - 8;
            var width = Columns[0].Width - 8;
            Text(canvas, _text.Fit(Both(line.Item), width, 9, bold: true), x, y + 14, 9, SKTextAlign.Right, Ink, bold: true);
            Text(canvas, _text.Fit($"{line.Student.Ar ?? line.Student.En} · {line.StudentNumber}", width, 8), x, y + 25.5f, 8, SKTextAlign.Right, Muted);
            x -= Columns[0].Width;
            string[] values = [Money(line.Amount), line.Discount == 0 ? "-" : Money(line.Discount), Money(line.Net), line.TaxRate.ToString("0.##", CultureInfo.InvariantCulture) + "%", Money(line.Tax), Money(line.Net + line.Tax)];
            for (var i = 0; i < values.Length; i++)
            {
                Text(canvas, values[i], x - Columns[i + 1].Width + 12, y + 19, 9, SKTextAlign.Left, Ink, bold: i == values.Length - 1);
                x -= Columns[i + 1].Width;
            }

            y += rowHeight;
            Line(canvas, y);
        }

        return y;
    }

    private void Totals(SKCanvas canvas, DocumentModel model, float top)
    {
        var (subtotal, discount, tax) = (model.Lines.Sum(l => l.Amount), model.Lines.Sum(l => l.Discount), model.Lines.Sum(l => l.Tax));
        var y = top + 10;
        void Total(string ar, string en, decimal value, bool bold = false)
        {
            Text(canvas, ar, Margin + 236, y, bold ? 11 : 9.5f, SKTextAlign.Right, bold ? Ink : Muted, bold);
            Text(canvas, en, Margin + 122, y, bold ? 9 : 8, SKTextAlign.Left, Muted);
            Text(canvas, Money(value), Margin + 12, y, bold ? 12 : 9.5f, SKTextAlign.Left, Ink, bold);
            y += bold ? 20 : 17;
        }

        Total("قبل الخصم", "Subtotal", subtotal);
        if (discount > 0)
        {
            Total("الخصم", "Discount", discount);
        }

        Total("الخاضع للضريبة", "Taxable", subtotal - discount);
        Total("ضريبة القيمة المضافة", "VAT", tax);
        Line(canvas, y - 8, Margin, Margin + 244);
        y += 8;
        Total(model.Kind == DocumentModel.CreditNote ? "المعاد" : "الإجمالي", $"Total {model.Currency}", subtotal - discount + tax, bold: true);
        y += 6;
        if (model.Lines.Any(l => l.TaxCode == TaxCodes.CitizenEducation))
        {
            Text(canvas, "الرسوم الدراسية للمواطن بنسبة الصفر: تتحمل الدولة الضريبة (VATEX-SA-EDU).", Margin + 244, y, 7.5f, SKTextAlign.Right, Muted);
            y += 12;
        }

        if (model.Kind == DocumentModel.OpeningBalance)
        {
            Text(canvas, "رصيد منقول من النظام السابق، وضريبته في فواتيره الأصلية.", Margin + 244, y, 7.5f, SKTextAlign.Right, Muted);
        }

        if (model.Qr is not null)
        {
            Qr(canvas, model.Qr, Right - 128, top, 128);
        }
    }

    private static void Qr(SKCanvas canvas, string payload, float x, float y, float size)
    {
        using var data = QRCodeGenerator.GenerateQrCode(payload, QRCodeGenerator.ECCLevel.M);
        var matrix = data.ModuleMatrix;
        var module = size / matrix.Count;
        using var path = new SKPathBuilder();
        for (var row = 0; row < matrix.Count; row++)
        {
            for (var column = 0; column < matrix.Count; column++)
            {
                if (matrix[row][column])
                {
                    path.AddRect(new SKRect(x + (column * module), y + (row * module), x + ((column + 1) * module), y + ((row + 1) * module)));
                }
            }
        }

        using var paint = new SKPaint { Color = SKColors.Black, IsAntialias = false };
        using var built = path.Detach();
        canvas.DrawPath(built, paint);
    }

    private void Footer(SKCanvas canvas, DocumentModel model, int page, int pages)
    {
        Line(canvas, Height - 44);
        Text(canvas, model.Number, Margin, Height - 28, 8, SKTextAlign.Left, Muted);
        Text(canvas, string.Create(CultureInfo.InvariantCulture, $"صفحة {page} من {pages}"), Right, Height - 28, 8, SKTextAlign.Right, Muted);
    }

    // ---------------------------------------------------------------- أدوات

    private void Field(SKCanvas canvas, string ar, string en, string value, string? second, float right, float y, float width)
    {
        Text(canvas, $"{ar} · {en}", right, y, 8, SKTextAlign.Right, Muted);
        Text(canvas, _text.Fit(value, width, 10.5f, bold: true), right, y + 16, 10.5f, SKTextAlign.Right, Ink, bold: true);
        if (second is not null)
        {
            Text(canvas, _text.Fit(second, width, 9), right, y + 30, 9, SKTextAlign.Right, Muted);
        }
    }

    private void Pair(SKCanvas canvas, string ar, string en, string value, float right, float y)
    {
        var label = $"{ar} · {en}";
        Text(canvas, label, right, y, 8.5f, SKTextAlign.Right, Muted);
        Text(canvas, value, right - _text.Measure(label, 8.5f) - 8, y, 9.5f, SKTextAlign.Right, Ink, bold: true);
    }

    private void Text(SKCanvas canvas, string text, float x, float y, float size, SKTextAlign align, SKColor color, bool bold = false) =>
        _text.Draw(canvas, text, x, y, size, align, color, bold);

    private static void Line(SKCanvas canvas, float y, float from = Margin, float to = Right)
    {
        using var paint = new SKPaint { Color = Rule, StrokeWidth = 0.7f };
        canvas.DrawLine(from, y, to, y, paint);
    }

    private static string Both(LocalizedText text) => text.Ar is null || text.En is null ? text.Ar ?? text.En ?? "" : $"{text.Ar} · {text.En}";

    private static string Money(decimal value) => value.ToString("#,##0.00", CultureInfo.InvariantCulture);

    public void Dispose()
    {
        _text.Dispose();
        _fonts.Dispose();
    }
}
