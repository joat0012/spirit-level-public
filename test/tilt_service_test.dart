import 'package:flutter_test/flutter_test.dart';

import 'package:spirit_level/services/tilt_service.dart';
import 'package:spirit_level/utils/tilt_math.dart';

void main() {
  Future<List<Gravity>> smoothed(
    List<Gravity> samples, {
    double alpha = 0.15,
  }) {
    return TiltService(smoothingAlpha: alpha)
        .smooth(Stream.fromIterable(samples))
        .toList();
  }

  test('passes the first reading through unsmoothed', () async {
    final result = await smoothed([const Gravity(1, 2, 3)]);

    expect(result, hasLength(1));
    expect(result.single.x, closeTo(1, 0.001));
    expect(result.single.y, closeTo(2, 0.001));
    expect(result.single.z, closeTo(3, 0.001));
  });

  test('moves gradually toward a new reading', () async {
    final result = await smoothed(
      [const Gravity(0, 0, 0), const Gravity(0, 0, 10)],
      alpha: 0.25,
    );

    expect(result.last.z, closeTo(2.5, 0.001));
  });

  test('converges on a steady reading', () async {
    final result = await smoothed([
      const Gravity(0, 0, 0),
      ...List.filled(100, const Gravity(0, 0, 9.81)),
    ]);

    expect(result.last.z, closeTo(9.81, 0.01));
  });

  test('forwards a reading that is not a real number as-is', () async {
    final result = await smoothed([
      const Gravity(0, 0, 9.81),
      const Gravity(double.nan, 0, 9.81),
    ]);

    expect(result.last.isFinite, isFalse);
  });

  test('keeps an unusable reading out of the average so the level '
      'recovers', () async {
    final result = await smoothed([
      const Gravity(0, 0, 9.81),
      const Gravity(double.nan, double.nan, double.nan),
      const Gravity(0, 9.81, 0),
      const Gravity(0, 9.81, 0),
    ]);

    expect(result.last.isFinite, isTrue);
    expect(result.last.y, closeTo(9.81, 0.001));
  });

  test('restarts smoothing from the first usable reading after a '
      'glitch', () async {
    final result = await smoothed([
      const Gravity(0, 0, 9.81),
      const Gravity(double.infinity, 0, 0),
      const Gravity(0, 9.81, 0),
    ]);

    // The reading right after the glitch is taken as the new starting point
    // rather than being averaged with the pre-glitch value.
    expect(result.last.y, closeTo(9.81, 0.001));
    expect(result.last.z, closeTo(0, 0.001));
  });
}
