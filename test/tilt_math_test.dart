import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:spirit_level/utils/tilt_math.dart';

void main() {
  group('pitchRollFromAcceleration', () {
    test('flat, screen up (z positive) is level', () {
      final result = pitchRollFromAcceleration(0, 0, 9.81);
      expect(result.pitch, closeTo(0, 0.001));
      expect(result.roll, closeTo(0, 0.001));
    });

    test('flat, screen up (z negative) is level', () {
      final result = pitchRollFromAcceleration(0, 0, -9.81);
      expect(result.pitch, closeTo(0, 0.001));
      expect(result.roll, closeTo(0, 0.001));
    });

    test('tilted 30 degrees around the roll axis', () {
      final angle = 30 * math.pi / 180;
      final x = 9.81 * math.sin(angle);
      final z = 9.81 * math.cos(angle);
      final result = pitchRollFromAcceleration(x, 0, z);
      expect(result.roll.abs(), closeTo(30, 0.01));
      expect(result.pitch.abs(), closeTo(0, 0.01));
    });
  });

  group('Gravity.isFinite', () {
    test('a normal reading is finite', () {
      expect(const Gravity(0, 0, 9.81).isFinite, isTrue);
    });

    test('NaN in any component is not finite', () {
      expect(const Gravity(double.nan, 0, 9.81).isFinite, isFalse);
      expect(const Gravity(0, double.nan, 9.81).isFinite, isFalse);
      expect(const Gravity(0, 0, double.nan).isFinite, isFalse);
    });

    test('an infinite component is not finite', () {
      expect(const Gravity(double.infinity, 0, 9.81).isFinite, isFalse);
      expect(const Gravity(0, double.negativeInfinity, 0).isFinite, isFalse);
    });
  });

  group('emaStep', () {
    test('converges toward a step input over repeated iterations', () {
      var value = 0.0;
      for (var i = 0; i < 100; i++) {
        value = emaStep(value, 10, 0.15);
      }
      expect(value, closeTo(10, 0.01));
    });

    test('does not overshoot a step input', () {
      var value = 0.0;
      for (var i = 0; i < 20; i++) {
        value = emaStep(value, 10, 0.15);
        expect(value, lessThanOrEqualTo(10.0001));
      }
    });
  });

  group('detectOrientation', () {
    const g = 9.81;
    const portraitUp = LevelOrientation(LevelMode.portrait, 0);

    test('lying flat is flat mode', () {
      expect(
        detectOrientation(const Gravity(0, 0, g), portraitUp),
        LevelOrientation.flat,
      );
    });

    test('standing upright in portrait', () {
      expect(
        detectOrientation(const Gravity(0, g, 0), LevelOrientation.flat),
        portraitUp,
      );
    });

    test('standing with the top edge to the left is landscape, 1 turn', () {
      expect(
        detectOrientation(const Gravity(g, 0, 0), LevelOrientation.flat),
        const LevelOrientation(LevelMode.landscape, 1),
      );
    });

    test('standing with the top edge to the right is landscape, 3 turns', () {
      expect(
        detectOrientation(const Gravity(-g, 0, 0), LevelOrientation.flat),
        const LevelOrientation(LevelMode.landscape, 3),
      );
    });

    test('upside down is portrait, 2 turns', () {
      expect(
        detectOrientation(const Gravity(0, -g, 0), LevelOrientation.flat),
        const LevelOrientation(LevelMode.portrait, 2),
      );
    });

    Gravity tiltedFromFlat(double deg) {
      final r = deg * math.pi / 180;
      return Gravity(0, g * math.sin(r), g * math.cos(r));
    }

    test('flat/upright switch has hysteresis around 45 degrees', () {
      expect(
        detectOrientation(tiltedFromFlat(45), LevelOrientation.flat),
        LevelOrientation.flat,
      );
      expect(detectOrientation(tiltedFromFlat(45), portraitUp), portraitUp);
      expect(
        detectOrientation(tiltedFromFlat(51), LevelOrientation.flat),
        portraitUp,
      );
      expect(
        detectOrientation(tiltedFromFlat(39), portraitUp),
        LevelOrientation.flat,
      );
    });

    Gravity rotatedInPlane(double deg) {
      final r = deg * math.pi / 180;
      return Gravity(g * math.sin(r), g * math.cos(r), 0);
    }

    test('portrait/landscape switch has hysteresis around 45 degrees', () {
      const landscape = LevelOrientation(LevelMode.landscape, 1);
      expect(detectOrientation(rotatedInPlane(50), portraitUp), portraitUp);
      expect(detectOrientation(rotatedInPlane(40), landscape), landscape);
      expect(detectOrientation(rotatedInPlane(60), portraitUp), landscape);
    });

    test('keeps the previous orientation for a zero vector', () {
      expect(detectOrientation(const Gravity(0, 0, 0), portraitUp), portraitUp);
    });
  });

  group('uprightAngle', () {
    const g = 9.81;

    Gravity rotatedInPlane(double deg) {
      final r = deg * math.pi / 180;
      return Gravity(g * math.sin(r), g * math.cos(r), 0);
    }

    for (var turns = 0; turns < 4; turns++) {
      test('level and +/-5 degrees with $turns quarter turns', () {
        final base = turns * 90.0;
        expect(uprightAngle(rotatedInPlane(base), turns), closeTo(0, 0.001));
        expect(
          uprightAngle(rotatedInPlane(base + 5), turns),
          closeTo(5, 0.001),
        );
        expect(
          uprightAngle(rotatedInPlane(base - 5), turns),
          closeTo(-5, 0.001),
        );
      });
    }
  });

  group('barOffsetForAngle', () {
    test('maps linearly within range', () {
      expect(barOffsetForAngle(5, halfLength: 100), closeTo(50, 0.001));
      expect(barOffsetForAngle(-5, halfLength: 100), closeTo(-50, 0.001));
    });

    test('clamps to the bar ends', () {
      expect(barOffsetForAngle(45, halfLength: 100), 100);
      expect(barOffsetForAngle(-45, halfLength: 100), -100);
    });
  });

  group('bubbleOffsetForTilt', () {
    test('centered when level', () {
      final offset =
          bubbleOffsetForTilt(const PitchRoll(0, 0), dialRadius: 100);
      expect(offset.dx, closeTo(0, 0.001));
      expect(offset.dy, closeTo(0, 0.001));
    });

    test('never exceeds the dial radius, even for extreme tilt', () {
      final offset =
          bubbleOffsetForTilt(const PitchRoll(89, 89), dialRadius: 100);
      final magnitude =
          (offset.dx * offset.dx + offset.dy * offset.dy).abs();
      expect(magnitude, lessThanOrEqualTo(100 * 100 + 0.01));
    });

    test('within the max angle maps linearly toward the edge', () {
      final offset =
          bubbleOffsetForTilt(const PitchRoll(0, 15), dialRadius: 100);
      expect(offset.dx, closeTo(50, 0.01));
      expect(offset.dy, closeTo(0, 0.01));
    });

    test('top edge raised moves the bubble up the screen', () {
      final g = pitchRollFromAcceleration(0, 9.81 * math.sin(0.1), 9.81);
      final offset = bubbleOffsetForTilt(g, dialRadius: 100);
      expect(offset.dy, lessThan(0));
      expect(offset.dx, closeTo(0, 0.001));
    });
  });
}
