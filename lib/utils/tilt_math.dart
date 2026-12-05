import 'dart:math' as math;

/// Verified on-device: if the bubble moves opposite to the physical tilt
/// direction on a given platform, flip the matching sign here.
/// (sensors_plus has known cross-platform accelerometer sign inconsistencies.)
const double xSign = 1;
const double ySign = 1;

/// Tilt below which the device is considered level, in degrees.
const double levelThresholdDeg = 0.5;

/// Hysteresis band (degrees between the screen normal and gravity) for
/// entering / leaving flat mode, so the mode does not flicker near 45°.
const double flatEnterDeg = 40;
const double flatExitDeg = 50;

/// How far (degrees) the up vector must drift from the current upright axis
/// before switching to a neighbouring quarter turn.
const double uprightSwitchDeg = 55;

/// A raw accelerometer reading (m/s^2) in device coordinates; at rest it is
/// the reaction to gravity, i.e. it points "up".
class Gravity {
  const Gravity(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;

  /// Whether every component is a real number. A faulty sensor (or a failed
  /// platform-side conversion) can report NaN or infinite values; those turn
  /// every derived angle into NaN, and [detectOrientation] even throws on a
  /// NaN quarter turn, so such readings must not reach the level.
  bool get isFinite => x.isFinite && y.isFinite && z.isFinite;
}

enum LevelMode { flat, portrait, landscape }

/// Which level layout to show and how many clockwise quarter turns to rotate
/// the portrait-locked UI so it reads upright for the user.
class LevelOrientation {
  const LevelOrientation(this.mode, this.quarterTurns);

  static const flat = LevelOrientation(LevelMode.flat, 0);

  final LevelMode mode;
  final int quarterTurns;

  @override
  bool operator ==(Object other) =>
      other is LevelOrientation &&
      other.mode == mode &&
      other.quarterTurns == quarterTurns;

  @override
  int get hashCode => Object.hash(mode, quarterTurns);
}

class PitchRoll {
  const PitchRoll(this.pitch, this.roll);

  final double pitch;
  final double roll;

  PitchRoll operator -(PitchRoll other) =>
      PitchRoll(pitch - other.pitch, roll - other.roll);
}

/// Converts a raw accelerometer reading (m/s^2) into pitch/roll degrees for
/// a device lying flat with its screen facing up.
PitchRoll pitchRollFromAcceleration(double x, double y, double z) {
  final sx = xSign * x;
  final sy = ySign * y;
  final roll = math.atan2(sx, math.sqrt(sy * sy + z * z)) * 180 / math.pi;
  final pitch = math.atan2(sy, math.sqrt(sx * sx + z * z)) * 180 / math.pi;
  return PitchRoll(pitch, roll);
}

bool isLevel(PitchRoll tilt) =>
    tilt.pitch.abs() < levelThresholdDeg && tilt.roll.abs() < levelThresholdDeg;

bool isUprightLevel(double angleDeg) => angleDeg.abs() < levelThresholdDeg;

/// Normalizes an angle in degrees to [-180, 180).
double normalizeDeg(double deg) {
  final wrapped = (deg + 180) % 360;
  return (wrapped < 0 ? wrapped + 360 : wrapped) - 180;
}

/// Angle (degrees) of the up vector within the screen plane, measured from
/// the device's +y axis toward +x. 0 means standing upright in portrait.
double _screenPlaneUpDeg(Gravity g) =>
    math.atan2(xSign * g.x, ySign * g.y) * 180 / math.pi;

/// Decides between flat and upright (portrait/landscape) use from the
/// gravity vector, with hysteresis relative to [previous].
LevelOrientation detectOrientation(Gravity g, LevelOrientation previous) {
  final magnitude = math.sqrt(g.x * g.x + g.y * g.y + g.z * g.z);
  if (magnitude == 0) return previous;

  final tiltFromFlatDeg = math.acos(g.z.abs() / magnitude) * 180 / math.pi;
  final wasFlat = previous.mode == LevelMode.flat;
  if (tiltFromFlatDeg < (wasFlat ? flatExitDeg : flatEnterDeg)) {
    return LevelOrientation.flat;
  }

  final upDeg = _screenPlaneUpDeg(g);
  var quarterTurns = previous.quarterTurns;
  if (wasFlat ||
      normalizeDeg(upDeg - quarterTurns * 90).abs() > uprightSwitchDeg) {
    quarterTurns = (upDeg / 90).round() % 4;
  }
  return LevelOrientation(
    quarterTurns.isEven ? LevelMode.portrait : LevelMode.landscape,
    quarterTurns,
  );
}

/// Tilt (degrees) of the edge the device stands on, in the view rotated by
/// [quarterTurns]. Positive means the right end (as the user sees it) is
/// higher.
double uprightAngle(Gravity g, int quarterTurns) =>
    normalizeDeg(_screenPlaneUpDeg(g) - quarterTurns * 90);

/// Maps an upright angle to the bubble's horizontal offset along a bar of
/// the given [halfLength], clamped to the bar ends. The bubble moves toward
/// the higher end.
double barOffsetForAngle(
  double angleDeg, {
  required double halfLength,
  double maxAngleDeg = 10,
}) {
  return (angleDeg / maxAngleDeg * halfLength).clamp(-halfLength, halfLength);
}

/// One step of an exponential moving average: `alpha` in (0, 1], higher is
/// more responsive/jittery, lower is smoother/laggier.
double emaStep(double previous, double sample, double alpha) {
  return previous + alpha * (sample - previous);
}

/// Maps a pitch/roll pair to a 2D offset inside a circular dial of the given
/// [dialRadius], clamping the tilt magnitude at [maxAngleDeg] and the
/// resulting vector length at [dialRadius] so it never leaves the circle.
class Offset2D {
  const Offset2D(this.dx, this.dy);

  final double dx;
  final double dy;
}

Offset2D bubbleOffsetForTilt(
  PitchRoll tilt, {
  required double dialRadius,
  double maxAngleDeg = 30,
}) {
  var dx = (tilt.roll / maxAngleDeg) * dialRadius;
  // Device +y points to the top edge, but canvas +y points down.
  var dy = -(tilt.pitch / maxAngleDeg) * dialRadius;

  final magnitude = math.sqrt(dx * dx + dy * dy);
  if (magnitude > dialRadius) {
    final scale = dialRadius / magnitude;
    dx *= scale;
    dy *= scale;
  }
  return Offset2D(dx, dy);
}
