import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/level_screen.dart';
import 'theme/palette.dart';

// The background is always light, so keep system bar icons dark even in dark
// mode. The navigation bar color must be explicit: MaterialApp applies
// SystemUiOverlayStyle.dark (opaque black bar) on every build.
const _systemUiOverlayStyle = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarIconBrightness: Brightness.dark,
  systemNavigationBarContrastEnforced: false,
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // Tell the engine we are edge-to-edge; otherwise it re-applies legacy
  // system UI flags on resume.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const SpiritLevelApp());
}

class SpiritLevelApp extends StatelessWidget {
  const SpiritLevelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Spirit Level',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: paletteBackground,
        colorScheme: ColorScheme.fromSeed(
          seedColor: paletteCoral,
          brightness: Brightness.light,
        ),
      ),
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: _systemUiOverlayStyle,
        child: child!,
      ),
      home: const LevelScreen(),
    );
  }
}
