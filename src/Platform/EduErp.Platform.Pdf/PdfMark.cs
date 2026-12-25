using SkiaSharp;

namespace EduErp.Platform.Pdf;

/// <summary>ختم مستند التجربة: كبير مائل فوق الصفحة كلها، فلا يُقص من طرفها ولا يُظن أصلًا.</summary>
public static class PdfMark
{
    private static readonly SKColor Color = new(0xC2, 0x41, 0x0C, 0x46);

    public static void Trial(SKCanvas canvas, PdfText text, float width, float height)
    {
        ArgumentNullException.ThrowIfNull(canvas);
        ArgumentNullException.ThrowIfNull(text);
        canvas.Save();
        canvas.Translate(width / 2, height / 2);
        canvas.RotateDegrees(-32);
        text.Draw(canvas, "تجريبي · TRIAL", 0, 0, 74, SKTextAlign.Center, Color, bold: true);
        text.Draw(canvas, "لا قيمة له · Not a valid document", 0, 44, 24, SKTextAlign.Center, Color, bold: true);
        canvas.Restore();
    }
}
