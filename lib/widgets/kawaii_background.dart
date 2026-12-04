import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';

/// Decorative pastel shapes painted behind every screen, inspired by the
/// Material 3 expressive backgrounds: blobs, circles, squiggles, sparkles and
/// hearts in varied sizes and colors. Content and cards sit on top of it.
class KawaiiBackground extends StatelessWidget {
  const KawaiiBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return IgnorePointer(
      child: CustomPaint(
        painter: _KawaiiPainter(isDark: isDark),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _KawaiiPainter extends CustomPainter {
  _KawaiiPainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Softer shapes in dark mode so the cream text stays readable.
    final strength = isDark ? 0.30 : 0.65;

    Paint fill(Color color, [double alpha = 1]) => Paint()
      ..color = color.withValues(alpha: alpha * strength)
      ..isAntiAlias = true;

    // Peach blob curling in from the top-right corner.
    final topRight = Path()
      ..moveTo(w * 0.62, -h * 0.02)
      ..cubicTo(w * 0.84, -h * 0.1, w * 1.1, h * 0.04, w * 1.04, h * 0.24)
      ..cubicTo(w * 1.0, h * 0.44, w * 0.78, h * 0.36, w * 0.7, h * 0.22)
      ..cubicTo(w * 0.62, h * 0.08, w * 0.48, h * 0.02, w * 0.62, -h * 0.02)
      ..close();
    canvas.drawPath(topRight, fill(kawaiiPeach, 0.9));

    // Lavender blob hugging the left edge.
    final left = Path()
      ..moveTo(-w * 0.24, h * 0.32)
      ..cubicTo(-w * 0.02, h * 0.24, w * 0.16, h * 0.34, w * 0.12, h * 0.46)
      ..cubicTo(w * 0.08, h * 0.58, -w * 0.1, h * 0.56, -w * 0.22, h * 0.48)
      ..close();
    canvas.drawPath(left, fill(kawaiiLavender, 0.8));

    // Mint circle peeking from the bottom-right, under the FAB.
    canvas.drawCircle(Offset(w * 1.04, h * 0.87), w * 0.32, fill(kawaiiMint, 0.75));

    // Pink squiggle in the lower-left corner.
    final squiggle = Path()
      ..moveTo(-w * 0.05, h * 0.9)
      ..cubicTo(w * 0.1, h * 0.82, w * 0.2, h * 0.94, w * 0.32, h * 0.86)
      ..cubicTo(w * 0.42, h * 0.8, w * 0.48, h * 0.9, w * 0.58, h * 0.83);
    canvas.drawPath(
      squiggle,
      Paint()
        ..color = kawaiiPink.withValues(alpha: 0.85 * strength)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true,
    );

    // Butter and sky sparkles of varied sizes.
    _drawSparkle(canvas, Offset(w * 0.86, h * 0.15), 14, fill(kawaiiButter));
    _drawSparkle(canvas, Offset(w * 0.1, h * 0.2), 9, fill(kawaiiButter, 0.8));
    _drawSparkle(canvas, Offset(w * 0.8, h * 0.63), 7, fill(kawaiiSky, 0.9));

    // Little sky dots.
    for (final dot in [
      Offset(w * 0.18, h * 0.62),
      Offset(w * 0.24, h * 0.69),
      Offset(w * 0.9, h * 0.5),
    ]) {
      canvas.drawCircle(dot, 5, fill(kawaiiSky, 0.9));
    }

    // Tiny heart floating above the list.
    _drawHeart(canvas, Offset(w * 0.46, h * 0.085), 10, fill(kawaiiPink, 0.8));
  }

  void _drawSparkle(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(
        center.dx + radius * 0.18,
        center.dy - radius * 0.18,
        center.dx + radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx + radius * 0.18,
        center.dy + radius * 0.18,
        center.dx,
        center.dy + radius,
      )
      ..quadraticBezierTo(
        center.dx - radius * 0.18,
        center.dy + radius * 0.18,
        center.dx - radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx - radius * 0.18,
        center.dy - radius * 0.18,
        center.dx,
        center.dy - radius,
      )
      ..close();
    canvas.drawPath(path, paint);
  }

  void _drawHeart(Canvas canvas, Offset center, double radius, Paint paint) {
    final c = center;
    final r = radius;
    final path = Path()
      ..moveTo(c.dx, c.dy + r * 0.65)
      ..cubicTo(
        c.dx - r * 1.3,
        c.dy - r * 0.3,
        c.dx - r * 0.45,
        c.dy - r,
        c.dx,
        c.dy - r * 0.3,
      )
      ..cubicTo(
        c.dx + r * 0.45,
        c.dy - r,
        c.dx + r * 1.3,
        c.dy - r * 0.3,
        c.dx,
        c.dy + r * 0.65,
      )
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_KawaiiPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
