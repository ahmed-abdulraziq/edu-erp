using QRCoder;
using SkiaSharp;

namespace EduErp.Platform.Pdf;

/// <summary>رمز QR مرسومًا مربعات، لا صورة: حاد عند أي طباعة.</summary>
public static class PdfQr
{
    public static void Draw(SKCanvas canvas, string payload, float x, float y, float size)
    {
        ArgumentNullException.ThrowIfNull(canvas);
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
}
