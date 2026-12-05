import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:spirit_level/services/calibration_store.dart';
import 'package:spirit_level/utils/tilt_math.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('loads nothing as zero offsets', () async {
    final offsets = await CalibrationStore().loadOffsets();

    expect(offsets.flat.pitch, 0);
    expect(offsets.flat.roll, 0);
    expect(offsets.portrait, 0);
    expect(offsets.landscape, 0);
  });

  test('round-trips stored offsets', () async {
    final store = CalibrationStore();
    await store.saveOffsets(
      const CalibrationOffsets(
        flat: PitchRoll(1.5, -2.5),
        portrait: 3.5,
        landscape: -4.5,
      ),
    );

    final offsets = await store.loadOffsets();

    expect(offsets.flat.pitch, closeTo(1.5, 0.001));
    expect(offsets.flat.roll, closeTo(-2.5, 0.001));
    expect(offsets.portrait, closeTo(3.5, 0.001));
    expect(offsets.landscape, closeTo(-4.5, 0.001));
  });

  test('ignores stored offsets that are not real numbers', () async {
    SharedPreferences.setMockInitialValues({
      'calibration_offset_pitch': double.nan,
      'calibration_offset_roll': double.infinity,
      'calibration_offset_portrait': double.negativeInfinity,
      'calibration_offset_landscape': double.nan,
    });

    final offsets = await CalibrationStore().loadOffsets();

    expect(offsets.flat.pitch, 0);
    expect(offsets.flat.roll, 0);
    expect(offsets.portrait, 0);
    expect(offsets.landscape, 0);
  });

  test('never stores offsets that are not real numbers', () async {
    final store = CalibrationStore();
    await store.saveOffsets(
      const CalibrationOffsets(
        flat: PitchRoll(double.nan, double.infinity),
        portrait: double.nan,
        landscape: 2,
      ),
    );

    final offsets = await store.loadOffsets();

    expect(offsets.flat.pitch, 0);
    expect(offsets.flat.roll, 0);
    expect(offsets.portrait, 0);
    expect(offsets.landscape, closeTo(2, 0.001));
  });
}
