import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:spirit_level/screens/level_screen.dart';
import 'package:spirit_level/services/calibration_store.dart';
import 'package:spirit_level/utils/tilt_math.dart';
import 'package:spirit_level/widgets/angle_readout.dart';
import 'package:spirit_level/widgets/bar_level.dart';
import 'package:spirit_level/widgets/surface_level.dart';

void main() {
  late StreamController<Gravity> gravity;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    gravity = StreamController<Gravity>();
  });

  tearDown(() => gravity.close());

  Future<void> pumpScreen(
    WidgetTester tester, {
    CalibrationStore? calibrationStore,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LevelScreen(
          gravityStream: gravity.stream,
          calibrationStore: calibrationStore,
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> emit(WidgetTester tester, Gravity g) async {
    gravity.add(g);
    await tester.pumpAndSettle();
  }

  int quarterTurns(WidgetTester tester) =>
      tester.widget<RotatedBox>(find.byType(RotatedBox)).quarterTurns;

  testWidgets('boots in flat mode with the surface level and CAL', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(find.byType(SurfaceLevel), findsOneWidget);
    expect(find.byType(AngleReadout), findsOneWidget);
    expect(find.text('CAL'), findsOneWidget);
  });

  testWidgets('switches to the bar level when stood upright in portrait', (
    tester,
  ) async {
    await pumpScreen(tester);
    await emit(tester, const Gravity(0, 9.81, 0));

    expect(find.byType(BarLevel), findsOneWidget);
    expect(find.byType(SurfaceLevel), findsNothing);
    expect(quarterTurns(tester), 0);
  });

  testWidgets('rotates the bar level when stood on its side', (tester) async {
    await pumpScreen(tester);
    await emit(tester, const Gravity(9.81, 0, 0));

    expect(find.byType(BarLevel), findsOneWidget);
    expect(quarterTurns(tester), 1);

    await emit(tester, const Gravity(-9.81, 0, 0));
    expect(quarterTurns(tester), 3);
  });

  testWidgets('returns to the surface level when laid flat again', (
    tester,
  ) async {
    await pumpScreen(tester);
    await emit(tester, const Gravity(0, 9.81, 0));
    await emit(tester, const Gravity(0, 0, 9.81));

    expect(find.byType(SurfaceLevel), findsOneWidget);
    expect(find.byType(BarLevel), findsNothing);
  });

  testWidgets('shows a message instead of the level on a sensor error', (
    tester,
  ) async {
    await pumpScreen(tester);
    gravity.addError(Exception('no accelerometer'));
    await tester.pumpAndSettle();

    expect(find.text('センサーを読み取れません'), findsOneWidget);
    expect(find.byType(SurfaceLevel), findsNothing);
    expect(find.byType(AngleReadout), findsNothing);
  });

  testWidgets('hides the sensor error once readings resume', (tester) async {
    await pumpScreen(tester);
    gravity.addError(Exception('no accelerometer'));
    await tester.pumpAndSettle();
    await emit(tester, const Gravity(0, 0, 9.81));

    expect(find.text('センサーを読み取れません'), findsNothing);
    expect(find.byType(SurfaceLevel), findsOneWidget);
  });

  testWidgets('shows a message when no reading ever arrives', (tester) async {
    await pumpScreen(tester);

    expect(find.byType(SurfaceLevel), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));

    expect(find.text('センサーを読み取れません'), findsOneWidget);
    expect(find.byType(SurfaceLevel), findsNothing);
  });

  testWidgets('keeps showing the level when a reading arrives in time', (
    tester,
  ) async {
    await pumpScreen(tester);
    await emit(tester, const Gravity(0, 0, 9.81));
    await tester.pump(const Duration(seconds: 4));

    expect(find.text('センサーを読み取れません'), findsNothing);
    expect(find.byType(SurfaceLevel), findsOneWidget);
  });

  testWidgets('shows a message when the reading is not a real number', (
    tester,
  ) async {
    await pumpScreen(tester);
    await emit(tester, const Gravity(double.nan, double.nan, double.nan));

    expect(tester.takeException(), isNull);
    expect(find.text('センサーを読み取れません'), findsOneWidget);
    expect(find.byType(SurfaceLevel), findsNothing);
    expect(find.byType(AngleReadout), findsNothing);
  });

  testWidgets('recovers once usable readings follow an unusable one', (
    tester,
  ) async {
    await pumpScreen(tester);
    await emit(tester, const Gravity(double.infinity, 0, 0));
    await emit(tester, const Gravity(0, 0, 9.81));

    expect(find.text('センサーを読み取れません'), findsNothing);
    expect(find.byType(SurfaceLevel), findsOneWidget);
  });

  testWidgets('still shows the level when the stored calibration fails to '
      'load', (tester) async {
    await pumpScreen(tester, calibrationStore: _FailingCalibrationStore());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(SurfaceLevel), findsOneWidget);
    expect(find.text('CAL'), findsOneWidget);
  });

  testWidgets('shows real angles when the stored calibration is not a real '
      'number', (tester) async {
    SharedPreferences.setMockInitialValues({
      'calibration_offset_pitch': double.nan,
      'calibration_offset_roll': double.nan,
      'calibration_offset_portrait': double.nan,
      'calibration_offset_landscape': double.nan,
    });

    await pumpScreen(tester);
    await emit(tester, const Gravity(0, 0, 9.81));

    expect(tester.takeException(), isNull);
    expect(find.textContaining('NaN'), findsNothing);
    expect(find.text('X +0.0°   Y +0.0°'), findsOneWidget);
  });

  testWidgets('keeps working when saving the calibration fails', (
    tester,
  ) async {
    await pumpScreen(tester, calibrationStore: _FailingCalibrationStore());
    await emit(tester, const Gravity(0, 0, 9.81));

    await tester.tap(find.text('CAL'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(SurfaceLevel), findsOneWidget);
  });
}

/// Stands in for a device where `shared_preferences` is unavailable.
class _FailingCalibrationStore implements CalibrationStore {
  @override
  Future<CalibrationOffsets> loadOffsets() async =>
      throw Exception('no preferences');

  @override
  Future<void> saveOffsets(CalibrationOffsets offsets) async =>
      throw Exception('no preferences');
}
