import 'package:shared_preferences/shared_preferences.dart';

import '../utils/tilt_math.dart';

/// Zero-point offsets for each level mode, in degrees.
class CalibrationOffsets {
  const CalibrationOffsets({
    this.flat = const PitchRoll(0, 0),
    this.portrait = 0,
    this.landscape = 0,
  });

  final PitchRoll flat;
  final double portrait;
  final double landscape;

  CalibrationOffsets copyWith({
    PitchRoll? flat,
    double? portrait,
    double? landscape,
  }) {
    return CalibrationOffsets(
      flat: flat ?? this.flat,
      portrait: portrait ?? this.portrait,
      landscape: landscape ?? this.landscape,
    );
  }
}

/// Persists the per-mode zero-point calibration offsets across app restarts.
class CalibrationStore {
  static const _pitchKey = 'calibration_offset_pitch';
  static const _rollKey = 'calibration_offset_roll';
  static const _portraitKey = 'calibration_offset_portrait';
  static const _landscapeKey = 'calibration_offset_landscape';

  /// Offsets are subtracted from every reading, so a NaN or infinite one
  /// would make the readout show "NaN°" and the bubble painting fail on every
  /// frame -- and, once stored, it would survive restarts. Treat such a value
  /// (or a missing one) as "not calibrated".
  static double _usableOffset(double? value) =>
      value != null && value.isFinite ? value : 0;

  Future<CalibrationOffsets> loadOffsets() async {
    final prefs = await SharedPreferences.getInstance();
    return CalibrationOffsets(
      flat: PitchRoll(
        _usableOffset(prefs.getDouble(_pitchKey)),
        _usableOffset(prefs.getDouble(_rollKey)),
      ),
      portrait: _usableOffset(prefs.getDouble(_portraitKey)),
      landscape: _usableOffset(prefs.getDouble(_landscapeKey)),
    );
  }

  Future<void> saveOffsets(CalibrationOffsets offsets) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_pitchKey, _usableOffset(offsets.flat.pitch));
    await prefs.setDouble(_rollKey, _usableOffset(offsets.flat.roll));
    await prefs.setDouble(_portraitKey, _usableOffset(offsets.portrait));
    await prefs.setDouble(_landscapeKey, _usableOffset(offsets.landscape));
  }
}
