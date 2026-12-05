import 'package:sensors_plus/sensors_plus.dart';

import '../utils/tilt_math.dart';

/// Wraps the raw accelerometer stream and exposes a smoothed gravity vector.
/// Mode detection and angle conversion happen downstream, so both work off
/// the same smoothed input.
class TiltService {
  TiltService({this.smoothingAlpha = 0.15});

  final double smoothingAlpha;

  Stream<Gravity> gravityStream() {
    return smooth(
      accelerometerEventStream(
        samplingPeriod: SensorInterval.gameInterval,
      ).map((event) => Gravity(event.x, event.y, event.z)),
    );
  }

  /// Smooths [source] per axis with an EMA.
  ///
  /// Readings that are not real numbers are forwarded untouched but never
  /// enter the average: a single NaN would otherwise stay in the EMA state
  /// and turn every later value into NaN, so one sensor glitch would leave
  /// the level stuck on the "sensor unavailable" message for good. Smoothing
  /// restarts from the next usable reading instead.
  Stream<Gravity> smooth(Stream<Gravity> source) {
    Gravity? smoothed;

    return source.map((sample) {
      if (!sample.isFinite) {
        smoothed = null;
        return sample;
      }
      final previous = smoothed;
      if (previous == null) {
        smoothed = sample;
        return sample;
      }
      final next = Gravity(
        emaStep(previous.x, sample.x, smoothingAlpha),
        emaStep(previous.y, sample.y, smoothingAlpha),
        emaStep(previous.z, sample.z, smoothingAlpha),
      );
      smoothed = next;
      return next;
    });
  }
}
