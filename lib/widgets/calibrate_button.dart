import 'package:flutter/material.dart';

import '../theme/palette.dart';

/// Tap to zero out the current tilt as the new calibration reference;
/// long-press to reset calibration back to zero offset.
class CalibrateButton extends StatelessWidget {
  const CalibrateButton({
    super.key,
    required this.onCalibrate,
    required this.onReset,
  });

  final VoidCallback onCalibrate;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: paletteYellow,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onCalibrate,
        onLongPress: onReset,
        child: const SizedBox.square(
          dimension: 72,
          child: Center(
            child: Text(
              'CAL',
              style: TextStyle(
                color: paletteInk,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
