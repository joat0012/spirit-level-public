import 'package:flutter/material.dart';

/// Pop palette on an off-white background. Lines and circles only.
const paletteBackground = Color(0xFFFFF8EE);
const paletteInk = Color(0xFF1E1B2E);
const paletteCoral = Color(0xFFFF5A5F);
const paletteMint = Color(0xFF2EC4B6);
const paletteYellow = Color(0xFFFFC93C);
const paletteBlue = Color(0xFF3A86FF);

/// Bubble / readout color: mint when level, coral otherwise.
Color levelColor(bool level) => level ? paletteMint : paletteCoral;
