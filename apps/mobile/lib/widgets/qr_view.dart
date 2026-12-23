import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

/// رمز الفاتورة: يُرسم من نصه كما في ملف PDF، بهامش أبيض حوله ليقرأه الماسح.
class QrView extends StatelessWidget {
  const QrView(this.data, {super.key, required this.size, required this.label});

  final String data;
  final double size;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    image: true,
    label: label,
    child: Container(
      width: size,
      height: size,
      color: Colors.white,
      padding: const EdgeInsets.all(8),
      child: CustomPaint(painter: _QrPainter(QrImage(QrCode(payload: QrPayload.fromString(data))))),
    ),
  );
}

class _QrPainter extends CustomPainter {
  const _QrPainter(this.image);
  final QrImage image;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / image.moduleCount;
    // بلا تنعيم حواف: الفواصل الرفيعة بين الخلايا تربك الماسح
    final paint = Paint()
      ..color = Colors.black
      ..isAntiAlias = false;
    for (var row = 0; row < image.moduleCount; row++) {
      for (var col = 0; col < image.moduleCount; col++) {
        if (image.isDark(row, col)) canvas.drawRect(Rect.fromLTWH(col * cell, row * cell, cell, cell), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.image != image;
}
