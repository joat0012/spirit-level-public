// Renders Play Store screenshots and the feature graphic from the real
// widgets. Not part of the regular test suite; run explicitly with:
//
//   flutter test tool/store_assets_test.dart
//
// Output goes to fastlane/metadata/android/ja-JP/images/.

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spirit_level/screens/level_screen.dart';
import 'package:spirit_level/services/calibration_store.dart';
import 'package:spirit_level/theme/palette.dart';
import 'package:spirit_level/utils/tilt_math.dart';
import 'package:spirit_level/widgets/bar_level.dart';
import 'package:spirit_level/widgets/surface_level.dart';

const _imagesDir = 'fastlane/metadata/android/ja-JP/images';
const _g = 9.81;

/// 1080x2460 at a typical phone density.
const _phoneSize = Size(1080, 2460);
const _phoneDpr = 2.625;

/// Keeps calibration in memory so no platform plugin is needed.
class _MemoryCalibrationStore extends CalibrationStore {
  @override
  Future<CalibrationOffsets> loadOffsets() async => const CalibrationOffsets();

  @override
  Future<void> saveOffsets(CalibrationOffsets offsets) async {}
}

Future<void> _loadRoboto() async {
  final fontsDir = Directory(
    '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts',
  );
  final loader = FontLoader('Roboto');
  for (final name in ['regular', 'medium', 'bold', 'black']) {
    final bytes = File('${fontsDir.path}/roboto-$name.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

/// Gravity for a device standing in the screen plane, its up vector rotated
/// [deg] from the device's +y axis toward +x.
Gravity _upright(double deg) {
  final r = deg * math.pi / 180;
  return Gravity(_g * math.sin(r), _g * math.cos(r), 0);
}

Future<void> _capture(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String path, {
  required double pixelRatio,
  int quarterTurnsToUndo = 0,
}) async {
  await tester.runAsync(() async {
    final boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    var image = await boundary.toImage(pixelRatio: pixelRatio);
    if (quarterTurnsToUndo != 0) {
      image = _rotateCounterClockwise(image, quarterTurnsToUndo);
    }
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}

/// Rotates [image] counter-clockwise by [turns] quarter turns so content
/// drawn for a landscape-held device reads upright.
ui.Image _rotateCounterClockwise(ui.Image image, int turns) {
  final w = image.width.toDouble();
  final h = image.height.toDouble();
  final swap = turns.isOdd;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final outW = swap ? h : w;
  final outH = swap ? w : h;
  canvas.translate(outW / 2, outH / 2);
  canvas.rotate(-turns * math.pi / 2);
  canvas.drawImage(image, Offset(-w / 2, -h / 2), Paint());
  return recorder.endRecording().toImageSync(outW.round(), outH.round());
}

void main() {
  setUpAll(_loadRoboto);

  testWidgets('phone screenshots', (tester) async {
    tester.view.physicalSize = _phoneSize;
    tester.view.devicePixelRatio = _phoneDpr;
    addTearDown(tester.view.reset);

    final gravity = StreamController<Gravity>();
    addTearDown(gravity.close);
    final boundaryKey = GlobalKey();

    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'Roboto'),
          home: LevelScreen(
            gravityStream: gravity.stream,
            calibrationStore: _MemoryCalibrationStore(),
          ),
        ),
      ),
    );
    await tester.pump();

    final shots = <(String, Gravity, int)>[
      ('1.png', const Gravity(0.55, -0.95, 9.75), 0),
      ('2.png', const Gravity(0, 0, _g), 0),
      ('3.png', _upright(2.4), 0),
      ('4.png', _upright(90), 1),
    ];
    for (final (name, g, turns) in shots) {
      gravity.add(g);
      await tester.pumpAndSettle();
      await _capture(
        tester,
        boundaryKey,
        '$_imagesDir/phoneScreenshots/$name',
        pixelRatio: _phoneDpr,
        quarterTurnsToUndo: turns,
      );
    }
  });

  testWidgets('feature graphic', (tester) async {
    tester.view.physicalSize = const Size(1024, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: const MaterialApp(
          debugShowCheckedModeBanner: false,
          home: _FeatureGraphic(),
        ),
      ),
    );
    await tester.pump();
    await _capture(
      tester,
      boundaryKey,
      '$_imagesDir/featureGraphic.png',
      pixelRatio: 1,
    );
  });
}

class _FeatureGraphic extends StatelessWidget {
  const _FeatureGraphic();

  @override
  Widget build(BuildContext context) {
    return const Material(
      color: paletteBackground,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 56, vertical: 48),
        child: Row(
          children: [
            SurfaceLevel(tilt: PitchRoll(0, 0), size: 404),
            SizedBox(width: 56),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Spirit Level',
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      color: paletteInk,
                      fontSize: 64,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(
                    height: 120,
                    child: ClipRect(child: BarLevel(angle: 2.4)),
                  ),
                  Text(
                    'Flat  ·  Portrait  ·  Landscape',
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      color: paletteCoral,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Auto-switching minimal bubble level',
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      color: paletteInk,
                      fontSize: 22,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
