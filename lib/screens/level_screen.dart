import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../services/calibration_store.dart';
import '../services/tilt_service.dart';
import '../theme/palette.dart';
import '../utils/tilt_math.dart';
import '../widgets/angle_readout.dart';
import '../widgets/bar_level.dart';
import '../widgets/calibrate_button.dart';
import '../widgets/surface_level.dart';

/// How long to wait for the first reading before treating the sensor as
/// unavailable. A device without an accelerometer may never emit an event
/// (and never report a stream error), which would otherwise leave the initial
/// all-zero reading on screen as a perfectly level surface.
const _firstReadingTimeout = Duration(seconds: 3);

class LevelScreen extends StatefulWidget {
  const LevelScreen({
    super.key,
    Stream<Gravity>? gravityStream,
    CalibrationStore? calibrationStore,
  })  : _gravityStream = gravityStream,
        _calibrationStore = calibrationStore;

  final Stream<Gravity>? _gravityStream;
  final CalibrationStore? _calibrationStore;

  @override
  State<LevelScreen> createState() => _LevelScreenState();
}

class _LevelScreenState extends State<LevelScreen> {
  late final Stream<Gravity> _gravityStream;
  late final CalibrationStore _calibrationStore;
  StreamSubscription<Gravity>? _subscription;
  Timer? _firstReadingTimer;

  Gravity _gravity = const Gravity(0, 0, 0);
  LevelOrientation _orientation = LevelOrientation.flat;
  CalibrationOffsets _offsets = const CalibrationOffsets();
  bool _sensorUnavailable = false;

  @override
  void initState() {
    super.initState();
    _gravityStream = widget._gravityStream ?? TiltService().gravityStream();
    _calibrationStore = widget._calibrationStore ?? CalibrationStore();
    unawaited(_enableWakelock());
    _loadCalibration();
    _subscription = _gravityStream.listen(
      (gravity) {
        _firstReadingTimer?.cancel();
        if (!gravity.isFinite) {
          // NaN / infinite readings cannot be turned into an angle: showing
          // them would print "NaN°" (and quarter-turn detection throws on
          // NaN), so treat them like a dead sensor until good values return.
          setState(() => _sensorUnavailable = true);
          return;
        }
        setState(() {
          _gravity = gravity;
          _orientation = detectOrientation(gravity, _orientation);
          _sensorUnavailable = false;
        });
      },
      // Without this the stream error would go unhandled and the level would
      // keep showing the last (or initial, perfectly level) value.
      onError: (Object _) {
        _firstReadingTimer?.cancel();
        if (mounted) {
          setState(() => _sensorUnavailable = true);
        }
      },
    );
    _firstReadingTimer = Timer(_firstReadingTimeout, () {
      if (mounted) {
        setState(() => _sensorUnavailable = true);
      }
    });
  }

  Future<void> _enableWakelock() async {
    try {
      await WakelockPlus.enable();
    } catch (_) {
      // No platform channel available (e.g. running under flutter test).
    }
  }

  Future<void> _disableWakelock() async {
    try {
      await WakelockPlus.disable();
    } catch (_) {
      // No platform channel available (e.g. running under flutter test).
    }
  }

  Future<void> _loadCalibration() async {
    final CalibrationOffsets offsets;
    try {
      offsets = await _calibrationStore.loadOffsets();
    } catch (_) {
      // Stored calibration is a convenience: if it cannot be read, keep the
      // default zero offsets rather than letting the level fail to start.
      return;
    }
    if (mounted) {
      setState(() => _offsets = offsets);
    }
  }

  PitchRoll get _rawFlatTilt =>
      pitchRollFromAcceleration(_gravity.x, _gravity.y, _gravity.z);

  double get _rawUprightAngle =>
      uprightAngle(_gravity, _orientation.quarterTurns);

  /// Zeroes (or with [reset], clears) only the offset of the current mode.
  Future<void> _updateCalibration({required bool reset}) async {
    final offsets = switch (_orientation.mode) {
      LevelMode.flat => _offsets.copyWith(
          flat: reset ? const PitchRoll(0, 0) : _rawFlatTilt,
        ),
      LevelMode.portrait =>
        _offsets.copyWith(portrait: reset ? 0 : _rawUprightAngle),
      LevelMode.landscape =>
        _offsets.copyWith(landscape: reset ? 0 : _rawUprightAngle),
    };
    setState(() => _offsets = offsets);
    try {
      await _calibrationStore.saveOffsets(offsets);
    } catch (_) {
      // The offset still applies for this session; it just will not survive
      // a restart. Swallowing keeps a failed write from crashing the tap.
    }
  }

  @override
  void dispose() {
    _firstReadingTimer?.cancel();
    _subscription?.cancel();
    unawaited(_disableWakelock());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: paletteBackground,
      body: SafeArea(
        child: _sensorUnavailable
            ? const _SensorUnavailableMessage()
            : AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: KeyedSubtree(
                  key: ValueKey(_orientation),
                  child: RotatedBox(
                    quarterTurns: _orientation.quarterTurns,
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: _orientation.mode == LevelMode.flat
                          ? _buildFlat()
                          : _buildUpright(),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildFlat() {
    final tilt = _rawFlatTilt - _offsets.flat;
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => Center(
              child: SurfaceLevel(
                tilt: tilt,
                size: math.min(constraints.maxWidth, constraints.maxHeight),
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        AngleReadout.flat(tilt: tilt),
        const SizedBox(height: 24),
        _buildCalibrateButton(),
      ],
    );
  }

  Widget _buildUpright() {
    final offset = _orientation.mode == LevelMode.portrait
        ? _offsets.portrait
        : _offsets.landscape;
    final angle = _rawUprightAngle - offset;
    return Column(
      children: [
        AngleReadout.upright(angle: angle),
        Expanded(child: BarLevel(angle: angle)),
        _buildCalibrateButton(),
      ],
    );
  }

  Widget _buildCalibrateButton() => CalibrateButton(
        onCalibrate: () => _updateCalibration(reset: false),
        onReset: () => _updateCalibration(reset: true),
      );
}

/// Shown instead of the level when the accelerometer stream fails, stays
/// silent or reports unusable values, so a dead sensor is never mistaken for
/// a perfectly level surface.
class _SensorUnavailableMessage extends StatelessWidget {
  const _SensorUnavailableMessage();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'センサーを読み取れません',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: paletteCoral,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 12),
            Text(
              'この端末の加速度センサーが利用できないため、傾きを表示できません。'
              'アプリを再起動しても直らない場合は、別の端末でお試しください。',
              textAlign: TextAlign.center,
              style: TextStyle(color: paletteInk, fontSize: 14, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
