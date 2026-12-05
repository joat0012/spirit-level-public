import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/palette.dart';
import '../utils/tilt_math.dart';

/// Upright (bar) level: a fixed track line with a solid bubble sliding
/// toward the higher end, over a thin line that stays truly horizontal.
class BarLevel extends StatelessWidget {
  const BarLevel({super.key, required this.angle});

  /// Tilt in degrees; positive means the right end is higher.
  final double angle;

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: CustomPaint(
        painter: _BarLevelPainter(angle: angle, level: isUprightLevel(angle)),
      ),
    );
  }
}

class _BarLevelPainter extends CustomPainter {
  _BarLevelPainter({required this.angle, required this.level});

  static const _bubbleRadius = 20.0;
  static const _margin = 24.0;

  final double angle;
  final bool level;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final halfLength = size.width / 2 - _margin;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle * math.pi / 180);
    canvas.drawLine(
      Offset(-size.longestSide, 0),
      Offset(size.longestSide, 0),
      Paint()
        ..color = paletteBlue.withValues(alpha: 0.5)
        ..strokeWidth = 1.5,
    );
    canvas.restore();

    final trackPaint = Paint()
      ..color = paletteInk
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      center - Offset(halfLength, 0),
      center + Offset(halfLength, 0),
      trackPaint,
    );

    final color = levelColor(level);
    final markPaint = Paint()
      ..color = level ? color : paletteInk
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    const markGap = _bubbleRadius + 8;
    const markHeight = _bubbleRadius + 10;
    for (final dx in const [-markGap, markGap]) {
      canvas.drawLine(
        center + Offset(dx, -markHeight),
        center + Offset(dx, markHeight),
        markPaint,
      );
    }

    final offset = barOffsetForAngle(
      angle,
      halfLength: halfLength - _bubbleRadius,
    );
    canvas.drawCircle(
      center + Offset(offset, 0),
      _bubbleRadius,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _BarLevelPainter oldDelegate) {
    return oldDelegate.angle != angle || oldDelegate.level != level;
  }
}
