using System.Globalization;
using EduErp.Platform;
using EduErp.Platform.Pdf;
using SkiaSharp;

namespace EduErp.Core.Commerce.Billing;

internal sealed record BillPdfLine(string Ar, string En, decimal Amount);

/// <summary>ما يُطبع من فاتورة أو إشعار دائن، كما اعتمدتهما الهيئة.</summary>
internal sealed record BillModel(
    string Number, DateTimeOffset IssuedAt, DateOnly? DueOn, DateOnly From, DateOnly To, PartyDetails Seller, PartyDetails Buyer, IReadOnlyList<BillPdfLine> Lines,
    decimal Net, decimal Tax, string? Qr, string? CorrectedNumber = null, string? Reason = null);

/// <summary>الفاتورة الضريبية لاشتراك مدرسة، A4 بلغتين: البائع والمشتري كاملين، والخصم سطرًا مستقلًا، ورمز الهيئة.</summary>
internal sealed class BillPdf : IDisposable
{
    private const float Width = 595;
    private const float Height = 842;
    private const float Margin = 40;
    private const float Right = Width - Margin;
    private const float RowHeight = 36;
    private const float BodyEnd = Height - 60;
    private const float Closing = 170; // الإجماليات وQR تبقى معًا

    private static readonly SKColor Ink = new(0x1B, 0x24, 0x30);
    private static readonly SKColor Muted = new(0x5B, 0x67, 0x77);
    private static readonly SKColor Rule = new(0xD5, 0xDB, 0xE3);
    private static readonly SKColor Shade = new(0xF3, 0xF5, 0xF8);

    private readonly PdfFonts _fonts = new();
    private readonly PdfText _text;

    public BillPdf() => _text = new PdfText(_fonts);

    /// <summary>تشكيل النص ليس آمنًا بين الطلبات: واحد في كل مرة.</summary>
    public byte[] Render(BillModel model)
    {
        lock (_text)
        {
            using var stream = new SKDynamicMemoryWStream();
            using (var pdf = SKDocument.CreatePdf(stream, new SKDocumentPdfMetadata { Title = model.Number, Creation = model.IssuedAt.UtcDateTime, Modified = model.IssuedAt.UtcDateTime }))
            {
                var pages = Pages(model);
                for (var i = 0; i < pages.Count; i++)
                {
                    var canvas = pdf.BeginPage(Width, Height);
                    var top = i == 0 ? Header(canvas, model) : Margin;
                    var y = Table(canvas, pages[i], top);
                    if (i == pages.Count - 1)
                    {
                        Totals(canvas, model, y + 16);
                    }

                    Line(canvas, Height - 44);
                    Text(canvas, model.Number, Margin, Height - 28, 8, SKTextAlign.Left, Muted);
                    Text(canvas, string.Create(CultureInfo.InvariantCulture, $"صفحة {i + 1} من {pages.Count}"), Right, Height - 28, 8, SKTextAlign.Right, Muted);
                    pdf.EndPage();
                }

                pdf.Close();
            }

            using var data = stream.DetachAsData();
            return data.ToArray();
        }
    }

    private static float HeaderHeight(BillModel model) => model.Reason is null ? 280 : 300;

    private static List<IReadOnlyList<BillPdfLine>> Pages(BillModel model)
    {
        var pages = new List<IReadOnlyList<BillPdfLine>>();
        var rest = model.Lines.ToList();
        while (true)
        {
            var room = BodyEnd - (pages.Count == 0 ? HeaderHeight(model) : Margin) - 26;
            if (rest.Count * RowHeight <= room - Closing)
            {
                pages.Add(rest);
                return pages;
            }

            var take = Math.Min((int)(room / RowHeight), rest.Count);
            pages.Add(rest[..take]);
            rest = rest[take..];
        }
    }

    private float Header(SKCanvas canvas, BillModel model)
    {
        var note = model.CorrectedNumber is not null;
        Text(canvas, note ? "إشعار دائن" : "فاتورة ضريبية", Right, 58, 19, SKTextAlign.Right, Ink, bold: true);
        Text(canvas, note ? "Credit Note" : "Tax Invoice", Right, 76, 10.5f, SKTextAlign.Right, Muted);
        Text(canvas, model.Number, Margin, 58, 15, SKTextAlign.Left, Ink, bold: true);
        Line(canvas, 90);
        const float column = (Right - Margin - 24) / 2;
        Party(canvas, "البائع", "Seller", model.Seller, Right, column);
        Party(canvas, "المشتري", "Buyer", model.Buyer, Margin + column, column);
        Line(canvas, 204);
        var issued = Days.Of(model.IssuedAt);
        Field(canvas, "تاريخ الإصدار", "Issue date", $"{DualDate.GregorianText(issued)} الساعة {model.IssuedAt.ToOffset(Days.Riyadh).ToString("HH:mm", CultureInfo.InvariantCulture)}", DualDate.HijriText(issued), Right, 180);
        Field(canvas, "فترة الخدمة", "Service period", $"من {model.From.Ar()} إلى {model.To.AddDays(-1).Ar()}", null, 366, 180);
        if (model.DueOn is { } due)
        {
            Field(canvas, "الاستحقاق", "Due", DualDate.GregorianText(due), DualDate.HijriText(due), 178, 138);
        }
        else if (note)
        {
            Field(canvas, "على الفاتورة", "Invoice", model.CorrectedNumber!, null, 178, 138);
        }

        if (model.Reason is not null)
        {
            Text(canvas, _text.Fit($"السبب: {model.Reason}", Right - Margin, 9.5f), Right, 284, 9.5f, SKTextAlign.Right, Ink);
        }

        return HeaderHeight(model);
    }

    private void Party(SKCanvas canvas, string ar, string en, PartyDetails party, float right, float width)
    {
        Text(canvas, $"{ar} · {en}", right, 108, 8, SKTextAlign.Right, Muted);
        Text(canvas, _text.Fit(party.Name, width, 11.5f, bold: true), right, 125, 11.5f, SKTextAlign.Right, Ink, bold: true);
        Text(canvas, _text.Fit($"{party.BuildingNumber} {party.Street}، {party.District}، {party.City} {party.PostalZone}", width, 8.5f), right, 141, 8.5f, SKTextAlign.Right, Muted);
        var y = 158f;
        if (!string.IsNullOrEmpty(party.VatNumber))
        {
            Pair(canvas, "الرقم الضريبي · VAT", party.VatNumber, right, y);
            y += 16;
        }

        Pair(canvas, "السجل التجاري · CR", party.CommercialRegistration, right, y);
    }

    private float Table(SKCanvas canvas, IReadOnlyList<BillPdfLine> lines, float top)
    {
        using (var shade = new SKPaint { Color = Shade })
        {
            canvas.DrawRect(Margin, top, Right - Margin, 26, shade);
        }

        Text(canvas, "البيان · Description", Right - 8, top + 17, 9, SKTextAlign.Right, Ink, bold: true);
        Text(canvas, "المبلغ قبل الضريبة · Amount", Margin + 8, top + 17, 9, SKTextAlign.Left, Ink, bold: true);
        var y = top + 26;
        foreach (var line in lines)
        {
            Text(canvas, _text.Fit(line.Ar, 390, 9.5f, bold: true), Right - 8, y + 15, 9.5f, SKTextAlign.Right, Ink, bold: true);
            Text(canvas, _text.Fit(line.En, 390, 8), Right - 8, y + 28, 8, SKTextAlign.Right, Muted);
            Text(canvas, line.Amount.Text(), Margin + 8, y + 21, 10, SKTextAlign.Left, Ink);
            y += RowHeight;
            Line(canvas, y);
        }

        return y;
    }

    private void Totals(SKCanvas canvas, BillModel model, float top)
    {
        var y = top + 10;
        void Total(string ar, string en, decimal value, bool bold = false)
        {
            Text(canvas, ar, Margin + 250, y, bold ? 11 : 9.5f, SKTextAlign.Right, bold ? Ink : Muted, bold);
            Text(canvas, en, Margin + 112, y, bold ? 9 : 8, SKTextAlign.Left, Muted);
            Text(canvas, value.Text(), Margin + 8, y, bold ? 12 : 9.5f, SKTextAlign.Left, Ink, bold);
            y += bold ? 20 : 17;
        }

        var discount = -model.Lines.Where(l => l.Amount < 0).Sum(l => l.Amount);
        if (discount > 0)
        {
            Total("قبل الخصم", "Subtotal", model.Net + discount);
            Total("الخصم", "Discount", discount);
        }

        Total("الخاضع للضريبة", "Taxable", model.Net);
        Total("ضريبة القيمة المضافة 15%", "VAT 15%", model.Tax);
        Line(canvas, y - 8, Margin, Margin + 258);
        y += 8;
        Total(model.CorrectedNumber is null ? "الإجمالي" : "المعاد", "Total SAR", model.Net + model.Tax, bold: true);
        if (model.Qr is not null)
        {
            PdfQr.Draw(canvas, model.Qr, Right - 124, top, 124);
        }
    }

    /// <summary>شهادة الحذف: ما حُذف وعدده، وما بقي ولماذا وإلى متى، ومتى تخرج البيانات من النسخ الاحتياطية.</summary>
    public byte[] Certificate(DeletionView school, DeletionRecord done, PartyDetails? us)
    {
        lock (_text)
        {
            using var stream = new SKDynamicMemoryWStream();
            using (var pdf = SKDocument.CreatePdf(stream, new SKDocumentPdfMetadata { Title = done.CertificateNumber, Creation = done.CompletedAt!.Value.UtcDateTime, Modified = done.CompletedAt.Value.UtcDateTime }))
            {
                var canvas = pdf.BeginPage(Width, Height);
                Text(canvas, "شهادة حذف بيانات", Right, 58, 19, SKTextAlign.Right, Ink, bold: true);
                Text(canvas, "Certificate of Data Deletion", Right, 76, 10.5f, SKTextAlign.Right, Muted);
                Text(canvas, done.CertificateNumber!, Margin, 58, 15, SKTextAlign.Left, Ink, bold: true);
                Line(canvas, 90);
                var y = 122f;
                void Row(string ar, string en, string value)
                {
                    Text(canvas, ar, Right, y, 10, SKTextAlign.Right, Ink);
                    Text(canvas, en, Right, y + 13, 8, SKTextAlign.Right, Muted);
                    Text(canvas, _text.Fit(value, 300, 11, bold: true), Right - 200, y + 5, 11, SKTextAlign.Right, Ink, bold: true);
                    y += 34;
                }

                void Title(string ar, string en)
                {
                    y += 6;
                    Text(canvas, $"{ar} · {en}", Right, y, 11.5f, SKTextAlign.Right, Ink, bold: true);
                    Line(canvas, y + 9);
                    y += 34;
                }

                void Note(string ar, string en)
                {
                    foreach (var line in _text.Wrap(ar, Right - Margin, 9.5f, 3))
                    {
                        Text(canvas, line, Right, y, 9.5f, SKTextAlign.Right, Ink);
                        y += 15;
                    }

                    foreach (var line in _text.Wrap(en, Right - Margin, 8.5f, 3))
                    {
                        Text(canvas, line, Margin, y, 8.5f, SKTextAlign.Left, Muted);
                        y += 13;
                    }

                    y += 9;
                }

                static string Number(long n) => n.ToString("#,0", CultureInfo.InvariantCulture);
                static string Dated(DateOnly day) => $"{DualDate.GregorianText(day)}، {DualDate.HijriText(day)}";
                Row("المدرسة", "School", school.School.Ar ?? school.School.En ?? school.ShortCode);
                Row("انتهى الاحتفاظ ببياناتها", "Retention ended", Dated(done.RetentionEndedOn));
                Row("اكتمل الحذف", "Deletion completed", Dated(Days.Of(done.CompletedAt!.Value)));
                Title("ما حُذف", "Deleted");
                Row("سجلات الطلاب", "Student records", Number(done.Students));
                Row("حسابات الأشخاص", "Personal accounts", Number(done.People));
                Row("الملفات", "Files", Number(done.Files));
                Row("كل الصفوف في قواعد البيانات", "All database rows", Number(done.Rows));
                Title("ما بقي", "Kept");
                if (done.ArchivedDocuments > 0)
                {
                    Note($"{Number(done.ArchivedDocuments.Value)} مستند من الفواتير والإشعارات الضريبية التي أصدرتها المدرسة، محفوظة معزولة داخل المملكة حتى {done.ArchiveUntil!.Value.Ar()} كما يوجب نظام الضريبة، ثم تُحذف. تُسلَّم للمدرسة عند طلبها.",
                        $"{Number(done.ArchivedDocuments.Value)} tax invoices and credit notes issued by the school, kept isolated inside the Kingdom until {done.ArchiveUntil.Value.En()} as tax law requires, then deleted. Handed to the school on request.");
                }

                Note("فواتيرنا لاشتراك المدرسة ودفعاتها، وسجل تدقيق بمعرّفات بلا أسماء، وهذه الشهادة.", "Our own subscription invoices and payments, an audit log of identifiers without names, and this certificate.");
                Note("النسخ الاحتياطية المشفرة لا تُعدَّل: تخرج منها البيانات بانتهاء مدتها، وأقصاها اثنا عشر شهرًا من تاريخ الاكتمال، ولا تُستعاد منها هذه المدرسة.",
                    "Encrypted backups are not edited: the data leaves them as they expire, within twelve months of completion, and this school is not restored from them.");
                Line(canvas, Height - 76);
                Text(canvas, us is null ? "طُلب الحذف ووافق عليه موظفان مختلفان." : $"أصدرتها {us.Name}. طلب الحذف ووافق عليه موظفان مختلفان.", Right, Height - 56, 9, SKTextAlign.Right, Muted);
                Text(canvas, done.CertificateNumber!, Margin, Height - 56, 9, SKTextAlign.Left, Muted);
                pdf.EndPage();
                pdf.Close();
            }

            using var data = stream.DetachAsData();
            return data.ToArray();
        }
    }

    private void Field(SKCanvas canvas, string ar, string en, string value, string? second, float right, float width)
    {
        Text(canvas, $"{ar} · {en}", right, 222, 8, SKTextAlign.Right, Muted);
        Text(canvas, _text.Fit(value, width, 10, bold: true), right, 239, 10, SKTextAlign.Right, Ink, bold: true);
        if (second is not null)
        {
            Text(canvas, _text.Fit(second, width, 9), right, 254, 9, SKTextAlign.Right, Muted);
        }
    }

    private void Pair(SKCanvas canvas, string label, string value, float right, float y)
    {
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

    public void Dispose()
    {
        _text.Dispose();
        _fonts.Dispose();
    }
}
