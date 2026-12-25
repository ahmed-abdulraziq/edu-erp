using System.Globalization;
using EduErp.Platform;
using EduErp.Sis.Contracts;
using EduErp.Sis.Fees.Collection;
using SkiaSharp;

namespace EduErp.Sis.Fees.Documents;

/// <summary>إيصال دفعة: المدرسة من بيانات البائع إن سُجلت، وإلا اسمها من النواة.</summary>
internal sealed record ReceiptModel(PaymentItem Payment, SellerDetails? Seller, LocalizedText School, bool Trial = false)
{
    public static (string Ar, string En) Method(string method) => method switch
    {
        "cash" => ("نقدي", "Cash"),
        "mada" => ("مدى", "mada"),
        "bank_transfer" => ("تحويل بنكي", "Bank transfer"),
        "apple_pay" => ("Apple Pay", "Apple Pay"),
        "card" => ("بطاقة ائتمانية", "Credit card"),
        "sadad" => ("سداد", "SADAD"),
        _ => (method, method),
    };
}

/// <summary>سند صرف لمبلغ رُد إلى ولي الأمر.</summary>
internal sealed record RefundModel(RefundItem Refund, SellerDetails? Seller, LocalizedText School, bool Trial = false)
{
    public static (string Ar, string En) Way(string way) => way switch
    {
        "gateway" => ("البطاقة نفسها", "Same card"),
        "cash" => ("نقدي", "Cash"),
        _ => ("تحويل بنكي", "Bank transfer"),
    };
}

/// <summary>سند القبض: بلغتين كالفاتورة، وبما وُزِّعت عليه الدفعة. ليس فاتورة ضريبية، فلا QR.</summary>
internal sealed partial class FeeDocument
{
    public byte[] RenderReceipt(ReceiptModel receipt)
    {
        lock (_text)
        {
            var at = receipt.Payment.ReceivedAt.UtcDateTime;
            using var stream = new SKDynamicMemoryWStream();
            using (var pdf = SKDocument.CreatePdf(stream, new SKDocumentPdfMetadata { Title = receipt.Payment.ReceiptNumber, Creation = at, Modified = at }))
            {
                DrawReceipt(pdf.BeginPage(Width, Height), receipt);
                pdf.EndPage();
                pdf.Close();
            }

            using var data = stream.DetachAsData();
            return data.ToArray();
        }
    }

    /// <summary>سند الصرف: من تسلّم، وكم، وكيف، ومن أي إيصال، ومكان لتوقيعه إن كان نقدًا.</summary>
    public byte[] RenderRefund(RefundModel model)
    {
        lock (_text)
        {
            var at = (model.Refund.FinishedAt ?? model.Refund.RequestedAt).UtcDateTime;
            using var stream = new SKDynamicMemoryWStream();
            using (var pdf = SKDocument.CreatePdf(stream, new SKDocumentPdfMetadata { Title = model.Refund.Number, Creation = at, Modified = at }))
            {
                DrawRefund(pdf.BeginPage(Width, Height), model);
                pdf.EndPage();
                pdf.Close();
            }

            using var data = stream.DetachAsData();
            return data.ToArray();
        }
    }

    private void DrawRefund(SKCanvas canvas, RefundModel model)
    {
        var refund = model.Refund;
        Heading(canvas, "سند صرف", "Refund Voucher", refund.Number, model.Seller, model.School);
        var local = (refund.FinishedAt ?? refund.RequestedAt).ToOffset(TimeSpan.FromHours(3));
        var day = DateOnly.FromDateTime(local.DateTime);
        Field(canvas, "صُرف إلى", "Paid to", refund.Guardian.Ar ?? refund.Guardian.En ?? "", refund.Guardian.Ar is null ? null : refund.Guardian.En, Right, 164, 170);
        Field(canvas, "التاريخ", "Date", $"{DualDate.GregorianText(day)} الساعة {local.ToString("HH:mm", CultureInfo.InvariantCulture)}", DualDate.HijriText(day), 370, 164, 160);
        var (ar, en) = RefundModel.Way(refund.Way);
        Field(canvas, "الطريقة", "Method", $"{ar} · {en}", refund.Reference is null ? null : $"المرجع {refund.Reference}", 190, 164, 150);
        Amount(canvas, "المبلغ المردود · Amount refunded", refund.Amount, refund.Currency);
        var (method, methodEn) = ReceiptModel.Method(refund.PaymentMethod);
        Text(canvas, $"من الإيصال · From receipt {refund.ReceiptNumber} ({(method == methodEn ? method : $"{method} · {methodEn}")})", Right, 284, 10, SKTextAlign.Right, Ink);
        Text(canvas, _text.Fit($"السبب · Reason: {refund.Reason}", Right - Margin, 10, bold: false), Right, 306, 10, SKTextAlign.Right, Ink);
        var by = $"صرفه {refund.RequestedBy?.Ar ?? refund.RequestedBy?.En}" + (refund.Till is { } till ? $" · الخزينة {till.ToString(CultureInfo.InvariantCulture)}" : "");
        Text(canvas, by, Right, 338, 9, SKTextAlign.Right, Muted);
        if (refund.Way == Refunds.Cash)
        {
            Text(canvas, "توقيع المستلم · Received by", Right, 390, 9, SKTextAlign.Right, Muted);
            Line(canvas, 430);
        }

        Line(canvas, Height - 44);
        Text(canvas, refund.Number, Margin, Height - 28, 8, SKTextAlign.Left, Muted);
        Text(canvas, "سند صادر آليًا، وليس إشعارًا دائنًا ضريبيًا.", Right, Height - 28, 8, SKTextAlign.Right, Muted);
        Mark(canvas, model.Trial);
    }

    private void Heading(SKCanvas canvas, string title, string titleEn, string number, SellerDetails? seller, LocalizedText school)
    {
        Text(canvas, title, Right, 58, 19, SKTextAlign.Right, Ink, bold: true);
        Text(canvas, titleEn, Right, 76, 10.5f, SKTextAlign.Right, Muted);
        Text(canvas, number, Margin, 58, 15, SKTextAlign.Left, Ink, bold: true);
        Line(canvas, 90);
        Text(canvas, _text.Fit(seller?.RegistrationName ?? Both(school), Right - Margin, 12.5f, bold: true), Right, 112, 12.5f, SKTextAlign.Right, Ink, bold: true);
        if (seller is not null)
        {
            Pair(canvas, "السجل التجاري", "CR no", seller.CommercialRegistration, Right, 130);
        }

        Line(canvas, 144);
    }

    private void Amount(SKCanvas canvas, string label, decimal amount, string currency)
    {
        using (var shade = new SKPaint { Color = Shade })
        {
            canvas.DrawRect(Margin, 214, Right - Margin, 44, shade);
        }

        Text(canvas, label, Right - 12, 241, 10.5f, SKTextAlign.Right, Ink, bold: true);
        Text(canvas, $"{Money(amount)} {currency}", Margin + 12, 242, 16, SKTextAlign.Left, Ink, bold: true);
    }

    /// <summary>صورة PNG، للمراجعة بالعين.</summary>
    public byte[] RenderReceiptImage(ReceiptModel receipt, float scale = 2)
    {
        lock (_text)
        {
            using var surface = SKSurface.Create(new SKImageInfo((int)(Width * scale), (int)(Height * scale)));
            surface.Canvas.Clear(SKColors.White);
            surface.Canvas.Scale(scale);
            DrawReceipt(surface.Canvas, receipt);
            using var image = surface.Snapshot();
            using var data = image.Encode(SKEncodedImageFormat.Png, 100);
            return data.ToArray();
        }
    }

    private void DrawReceipt(SKCanvas canvas, ReceiptModel receipt)
    {
        var payment = receipt.Payment;
        Heading(canvas, "إيصال استلام", "Payment Receipt", payment.ReceiptNumber, receipt.Seller, receipt.School);
        var local = payment.ReceivedAt.ToOffset(TimeSpan.FromHours(3));
        var day = DateOnly.FromDateTime(local.DateTime);
        Field(canvas, "استلمنا من", "Received from", payment.Guardian.Ar ?? payment.Guardian.En ?? "", payment.Guardian.Ar is null ? null : payment.Guardian.En, Right, 164, 170);
        Field(canvas, "التاريخ", "Date", $"{DualDate.GregorianText(day)} الساعة {local.ToString("HH:mm", CultureInfo.InvariantCulture)}", DualDate.HijriText(day), 370, 164, 160);
        var (ar, en) = ReceiptModel.Method(payment.Method);
        Field(canvas, "طريقة الدفع", "Method", ar == en ? ar : $"{ar} · {en}", payment.Reference is null ? null : $"المرجع {payment.Reference}", 190, 164, 150);

        Amount(canvas, "المبلغ المستلم · Amount received", payment.Amount, payment.Currency);
        var y = 284f;
        Text(canvas, "التوزيع · Applied to", Right, y, 9, SKTextAlign.Right, Muted);
        foreach (var allocation in payment.Allocations.Take(12))
        {
            y += 22;
            Text(canvas, $"الفاتورة · Invoice {allocation.InvoiceNumber}", Right, y, 10, SKTextAlign.Right, Ink);
            Text(canvas, Money(allocation.Amount), Margin + 12, y, 10, SKTextAlign.Left, Ink, bold: true);
            Line(canvas, y + 7);
        }

        var credit = payment.Amount - payment.Allocations.Sum(a => a.Amount);
        if (credit > 0)
        {
            y += 22;
            Text(canvas, "رصيد دائن لولي الأمر · Credit balance", Right, y, 10, SKTextAlign.Right, Ink);
            Text(canvas, Money(credit), Margin + 12, y, 10, SKTextAlign.Left, Ink, bold: true);
            Line(canvas, y + 7);
        }

        y += 32;
        var by = payment.RecordedBy is { } cashier ? $"استلمه {cashier.Ar ?? cashier.En} · الخزينة {payment.Till?.ToString(CultureInfo.InvariantCulture)}" : "سُجّل آليًا من بوابة الدفع · Paid online";
        Text(canvas, by, Right, y, 9, SKTextAlign.Right, Muted);
        Line(canvas, Height - 44);
        Text(canvas, payment.ReceiptNumber, Margin, Height - 28, 8, SKTextAlign.Left, Muted);
        Text(canvas, "إيصال صادر آليًا، وليس فاتورة ضريبية.", Right, Height - 28, 8, SKTextAlign.Right, Muted);
        Mark(canvas, receipt.Trial);
    }
}
