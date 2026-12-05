import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';

class PulseIcon extends StatelessWidget {
  const PulseIcon({super.key});

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    final size = iconTheme.size ?? 24;
    final color = iconTheme.color ?? AppColors.navy;

    return CustomPaint(
      size: Size(size, size),
      painter: _PulseIconPainter(color: color),
    );
  }
}

class _PulseIconPainter extends CustomPainter {
  _PulseIconPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    final path = Path()
      ..moveTo(1 * scale, 12 * scale)
      ..lineTo(6 * scale, 12 * scale)
      ..lineTo(9 * scale, 5 * scale)
      ..lineTo(14 * scale, 19 * scale)
      ..lineTo(17 * scale, 12 * scale)
      ..lineTo(23 * scale, 12 * scale);
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2 * scale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _PulseIconPainter oldDelegate) =>
      oldDelegate.color != color;
}
