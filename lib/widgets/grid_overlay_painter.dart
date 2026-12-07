import 'package:flutter/material.dart';
import '../models/camera_models.dart';

class GridOverlayWidget extends StatelessWidget {
  final GridOverlayType type;
  const GridOverlayWidget({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    if (type == GridOverlayType.none) return const SizedBox.shrink();
    return IgnorePointer(
      child: CustomPaint(
        painter: _GridPainter(type),
        size: Size.infinite,
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  final GridOverlayType type;
  _GridPainter(this.type);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.35)
      ..strokeWidth = 0.8;

    if (type == GridOverlayType.ruleOfThirds) {
      final dx = size.width / 3;
      final dy = size.height / 3;
      canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), paint);
      canvas.drawLine(Offset(dx * 2, 0), Offset(dx * 2, size.height), paint);
      canvas.drawLine(Offset(0, dy), Offset(size.width, dy), paint);
      canvas.drawLine(Offset(0, dy * 2), Offset(size.width, dy * 2), paint);
    } else if (type == GridOverlayType.goldenRatio) {
      const phi = 0.382;
      final x1 = size.width * phi;
      final x2 = size.width * (1 - phi);
      final y1 = size.height * phi;
      final y2 = size.height * (1 - phi);
      canvas.drawLine(Offset(x1, 0), Offset(x1, size.height), paint);
      canvas.drawLine(Offset(x2, 0), Offset(x2, size.height), paint);
      canvas.drawLine(Offset(0, y1), Offset(size.width, y1), paint);
      canvas.drawLine(Offset(0, y2), Offset(size.width, y2), paint);
    } else if (type == GridOverlayType.crosshair) {
      final cx = size.width / 2;
      final cy = size.height / 2;
      canvas.drawLine(Offset(cx - 18, cy), Offset(cx + 18, cy), paint..strokeWidth = 1.4);
      canvas.drawLine(Offset(cx, cy - 18), Offset(cx, cy + 18), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) => oldDelegate.type != type;
}
