import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app.dart';

/// Application entry point for ROBOSYNC (Phase 1: Gaming HUD UI).
/// Configures landscape-first orientation and immersive full-screen mode.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Landscape-first racing controller experience on Android.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  // Immersive full-screen gaming HUD.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  runApp(const RoboSyncApp());
}
