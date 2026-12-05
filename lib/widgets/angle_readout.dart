import 'package:flutter/material.dart';

import '../theme/palette.dart';
import '../utils/tilt_math.dart';

/// Large tabular-figure angle readout, colored mint when level and coral
/// otherwise.
class AngleReadout extends StatelessWidget {
  /// Shows both axes for the flat-lay level.
  AngleReadout.flat({super.key, required PitchRoll tilt})
      : _text = 'X ${_signed(tilt.roll)}   Y ${_signed(tilt.pitch)}',
        _level = isLevel(tilt),
        _fontSize = 28;

  /// Shows a single magnitude for the upright level.
  AngleReadout.upright({super.key, required double angle})
      : _text = '${angle.abs().toStringAsFixed(1)}°',
        _level = isUprightLevel(angle),
        _fontSize = 56;

  final String _text;
  final bool _level;
  final double _fontSize;

  static String _signed(double value) {
    final sign = value >= 0 ? '+' : '-';
    return '$sign${value.abs().toStringAsFixed(1)}°';
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      _text,
      style: TextStyle(
        color: levelColor(_level),
        fontSize: _fontSize,
        fontWeight: FontWeight.w800,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
