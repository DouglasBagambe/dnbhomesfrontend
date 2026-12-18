import 'dart:math' as math;
import 'package:flutter/material.dart';

/// The Map tab icon: a location pin standing on a ground ring.
/// Follows [IconTheme] colour and size like a regular [Icon].
class MapPinIcon extends StatelessWidget {
  const MapPinIcon({super.key, this.filled = false});
  final bool filled;
  @override
  Widget build(BuildContext context) {
    final icon = IconTheme.of(context);
    final size = icon.size ?? 24;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
          painter: _MapPinPainter(
              color: icon.color ?? Colors.black, filled: filled)),
    );
  }
}

class _MapPinPainter extends CustomPainter {
  _MapPinPainter({required this.color, required this.filled});
  final Color color;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // Pin: a rounded head tapering to a point at (12, 18).
    final pin = Path()
      ..moveTo(12, 18)
      ..cubicTo(12, 18, 6, 12.9, 6, 8.6)
      ..cubicTo(6, 5.2, 8.7, 2.6, 12, 2.6)
      ..cubicTo(15.3, 2.6, 18, 5.2, 18, 8.6)
      ..cubicTo(18, 12.9, 12, 18, 12, 18)
      ..close();
    final dot = Rect.fromCircle(center: const Offset(12, 8.6), radius: 2.3);
    if (filled) {
      final shape = Path()
        ..fillType = PathFillType.evenOdd
        ..addPath(pin, Offset.zero)
        ..addOval(dot);
      canvas.drawPath(shape, Paint()..color = color);
      canvas.drawPath(pin, stroke);
    } else {
      canvas.drawPath(pin, stroke);
      canvas.drawOval(dot, stroke);
    }
    // Ground ring, open behind the pin tip.
    final ground = Rect.fromCenter(center: const Offset(12, 19.2), width: 16, height: 4.6);
    canvas.drawArc(ground, math.pi * 1.62, math.pi * 1.76, false, stroke);
  }

  @override
  bool shouldRepaint(_MapPinPainter old) =>
      old.color != color || old.filled != filled;
}
