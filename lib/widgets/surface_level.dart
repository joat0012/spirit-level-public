import 'package:flutter/material.dart';

import '../theme/palette.dart';
import '../utils/tilt_math.dart';

/// Flat-lay bubble level: concentric circles, a thin cross and a solid
/// bubble offset by the current tilt.
class SurfaceLevel extends StatelessWidget {
  const SurfaceLevel({super.key, required this.tilt, this.size = 300});

  final PitchRoll tilt;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _SurfaceLevelPainter(tilt: tilt, level: isLevel(tilt)),
    );
  }
}

class _SurfaceLevelPainter extends CustomPainter {
  _SurfaceLevelPainter({required this.tilt, required this.level});

  static const _bubbleRadius = 22.0;

  final PitchRoll tilt;
  final bool level;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 2;

    final linePaint = Paint()
      ..color = paletteInk.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final fraction in const [1.0, 2 / 3, 1 / 3]) {
      canvas.drawCircle(center, radius * fraction, linePaint);
    }
    canvas.drawLine(
      center - Offset(radius, 0),
      center + Offset(radius, 0),
      linePaint,
    );
    canvas.drawLine(
      center - Offset(0, radius),
      center + Offset(0, radius),
      linePaint,
    );

    final color = levelColor(level);
    canvas.drawCircle(
      center,
      _bubbleRadius + 6,
      Paint()
        ..color = level ? color : paletteInk
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    final offset = bubbleOffsetForTilt(
      tilt,
      dialRadius: radius - _bubbleRadius,
    );
    canvas.drawCircle(
      center + Offset(offset.dx, offset.dy),
      _bubbleRadius,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _SurfaceLevelPainter oldDelegate) {
    return oldDelegate.tilt.pitch != tilt.pitch ||
        oldDelegate.tilt.roll != tilt.roll ||
        oldDelegate.level != level;
  }
}
