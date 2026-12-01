import 'dart:async';
import 'package:flutter/material.dart';
import 'core/theme/hud_theme.dart';
import 'screens/bluetooth_screen.dart';
import 'screens/cockpit_screen.dart';
import 'screens/developer_console_screen.dart';
import 'screens/settings_screen.dart';
import 'state/robosync_controller.dart';
import 'widgets/hud_backdrop.dart';
import 'widgets/hud_nav_shell.dart';

/// Root MaterialApp for ROBOSYNC.
/// Observes app lifecycle transitions to manage Classic Bluetooth SPP cleanup.
class RoboSyncApp extends StatefulWidget {
  const RoboSyncApp({
    super.key,
    this.controller,
  });

  final RoboSyncController? controller;

  @override
  State<RoboSyncApp> createState() => _RoboSyncAppState();
}

class _RoboSyncAppState extends State<RoboSyncApp> with WidgetsBindingObserver {
  late final RoboSyncController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? RoboSyncController();
    unawaited(_controller.initialize());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    unawaited(_controller.handleAppLifecycleState(state));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  Widget _buildActiveScreen(HudTab tab) {
    return switch (tab) {
      HudTab.cockpit => CockpitScreen(
          key: const ValueKey('screen_cockpit'),
          controller: _controller,
        ),
      HudTab.bluetooth => BluetoothScreen(
          key: const ValueKey('screen_bluetooth'),
          controller: _controller,
        ),
      HudTab.settings => SettingsScreen(
          key: const ValueKey('screen_settings'),
          controller: _controller,
        ),
      HudTab.console => DeveloperConsoleScreen(
          key: const ValueKey('screen_console'),
          controller: _controller,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final preset = _controller.settings.themePreset;
        final themeMode = _controller.settings.themeMode.toFlutterThemeMode();

        return MaterialApp(
          title: 'ROBOSYNC',
          debugShowCheckedModeBanner: false,
          theme: HudTheme.buildTheme(preset, brightness: Brightness.light),
          darkTheme: HudTheme.buildTheme(preset, brightness: Brightness.dark),
          themeMode: themeMode,
          themeAnimationDuration: const Duration(milliseconds: 280),
          themeAnimationCurve: Curves.easeOutCubic,
          home: Scaffold(
            body: HudBackdrop(
              preset: preset,
              child: HudNavShell(
                preset: preset,
                activeTab: _controller.activeTab,
                onTabSelected: _controller.selectTab,
                isBluetoothConnected: _controller.isBluetoothConnected,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    final slide = Tween<Offset>(
                      begin: const Offset(0.025, 0),
                      end: Offset.zero,
                    ).animate(animation);
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(position: slide, child: child),
                    );
                  },
                  child: _buildActiveScreen(_controller.activeTab),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
