import 'dart:ui';
import 'package:flutter/material.dart';

/// App-level brightness preference selectable in Appearance settings.
enum AppThemeMode {
  dark('dark', 'Dark'),
  light('light', 'Light'),
  system('system', 'System');

  const AppThemeMode(this.id, this.label);

  final String id;
  final String label;

  ThemeMode toFlutterThemeMode() {
    return switch (this) {
      AppThemeMode.dark => ThemeMode.dark,
      AppThemeMode.light => ThemeMode.light,
      AppThemeMode.system => ThemeMode.system,
    };
  }

  static AppThemeMode fromId(String? id) {
    return AppThemeMode.values.firstWhere(
      (mode) => mode.id == id,
      orElse: () => AppThemeMode.dark,
    );
  }
}

/// Available futuristic HUD accent color palettes selectable in Settings.
/// Default is [HudThemePreset.cyberCyan] (Neon Electric Blue & Cyan).
enum HudThemePreset {
  cyberCyan(
    id: 'cyber_cyan',
    label: 'Cyber Cyan',
    subtitle: 'Electric blue & neon cyan racing HUD',
    primary: Color(0xFF00F0FF),
    lightPrimary: Color(0xFF0284C7),
    secondary: Color(0xFF0077FF),
    backgroundDeep: Color(0xFF030712),
    backgroundMid: Color(0xFF081226),
    panelSurface: Color(0xCC0A162C),
  ),
  hyperBlue(
    id: 'hyper_blue',
    label: 'Hyper Nitro',
    subtitle: 'High-contrast cobalt & ice-blue overdrive',
    primary: Color(0xFF38BDF8),
    lightPrimary: Color(0xFF1D4ED8),
    secondary: Color(0xFF2563EB),
    backgroundDeep: Color(0xFF020617),
    backgroundMid: Color(0xFF0B1633),
    panelSurface: Color(0xCC0C1A38),
  ),
  plasmaViolet(
    id: 'plasma_violet',
    label: 'Plasma Track',
    subtitle: 'Electric cyan paired with neon ultraviolet',
    primary: Color(0xFF22D3EE),
    lightPrimary: Color(0xFF6D28D9),
    secondary: Color(0xFF8B5CF6),
    backgroundDeep: Color(0xFF050513),
    backgroundMid: Color(0xFF10122D),
    panelSurface: Color(0xCC111432),
  ),
  emeraldTactical(
    id: 'emerald_tactical',
    label: 'Stealth Grid',
    subtitle: 'Tactical aqua-emerald telemetry visor',
    primary: Color(0xFF00FFA3),
    lightPrimary: Color(0xFF047857),
    secondary: Color(0xFF00B4D8),
    backgroundDeep: Color(0xFF020B0D),
    backgroundMid: Color(0xFF071B20),
    panelSurface: Color(0xCC092026),
  ),
  solarAmber(
    id: 'solar_amber',
    label: 'Apex Amber',
    subtitle: 'Motorsport amber & electric blue telemetry',
    primary: Color(0xFFFFB800),
    lightPrimary: Color(0xFFB45309),
    secondary: Color(0xFF0088FF),
    backgroundDeep: Color(0xFF090704),
    backgroundMid: Color(0xFF19130A),
    panelSurface: Color(0xCC1C150C),
  );

  const HudThemePreset({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.primary,
    required this.lightPrimary,
    required this.secondary,
    required this.backgroundDeep,
    required this.backgroundMid,
    required this.panelSurface,
  });

  final String id;
  final String label;
  final String subtitle;
  final Color primary;
  final Color lightPrimary;
  final Color secondary;
  final Color backgroundDeep;
  final Color backgroundMid;
  final Color panelSurface;

  static HudThemePreset fromId(String? id) {
    return HudThemePreset.values.firstWhere(
      (preset) => preset.id == id,
      orElse: () => HudThemePreset.cyberCyan,
    );
  }
}

/// Brightness-aware palette resolved from [BuildContext] and [HudThemePreset].
/// Preserves the exact Phase 1–5 dark palette while ensuring crisp legibility
/// and contrast in Light Mode.
class HudPalette {
  const HudPalette({
    required this.isDark,
    required this.primary,
    required this.secondary,
    required this.backgroundDeep,
    required this.backgroundMid,
    required this.panelSurface,
    required this.wellBackground,
    required this.navBackground,
    required this.textPrimary,
    required this.textMuted,
    required this.success,
    required this.warning,
    required this.danger,
  });

  final bool isDark;
  final Color primary;
  final Color secondary;
  final Color backgroundDeep;
  final Color backgroundMid;
  final Color panelSurface;
  final Color wellBackground;
  final Color navBackground;
  final Color textPrimary;
  final Color textMuted;
  final Color success;
  final Color warning;
  final Color danger;

  static HudPalette of(BuildContext context, HudThemePreset preset) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return HudPalette(
        isDark: true,
        primary: preset.primary,
        secondary: preset.secondary,
        backgroundDeep: preset.backgroundDeep,
        backgroundMid: preset.backgroundMid,
        panelSurface: preset.panelSurface,
        wellBackground: Colors.black.withValues(alpha: 0.52),
        navBackground: preset.backgroundDeep.withValues(alpha: 0.92),
        textPrimary: HudTheme.textPrimary,
        textMuted: HudTheme.textMuted,
        success: HudTheme.onlineGreen,
        warning: HudTheme.warningAmber,
        danger: HudTheme.dangerRed,
      );
    }

    return HudPalette(
      isDark: false,
      primary: preset.lightPrimary,
      secondary: preset.secondary,
      backgroundDeep: const Color(0xFFE6EEF8),
      backgroundMid: const Color(0xFFF6F9FE),
      panelSurface: const Color(0xE8FFFFFF),
      wellBackground: const Color(0xFFDDE7F3),
      navBackground: const Color(0xF5F8FBFF),
      textPrimary: const Color(0xFF0F172A),
      textMuted: const Color(0xFF475569),
      success: const Color(0xFF047857),
      warning: const Color(0xFFB45309),
      danger: const Color(0xFFDC2626),
    );
  }
}

/// Shared color tokens and typography helpers for the ROBOSYNC HUD.
class HudTheme {
  HudTheme._();

  static const Color dangerRed = Color(0xFFFF2A4B);
  static const Color dangerDark = Color(0xFF4C0519);
  static const Color warningAmber = Color(0xFFFFB800);
  static const Color onlineGreen = Color(0xFF00E676);
  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textMuted = Color(0xFF7D93B2);

  static ThemeData buildTheme(
    HudThemePreset preset, {
    Brightness brightness = Brightness.dark,
  }) {
    final isDark = brightness == Brightness.dark;
    final primary = isDark ? preset.primary : preset.lightPrimary;
    final surface = isDark ? preset.backgroundMid : const Color(0xFFF6F9FE);
    final scaffold = isDark ? preset.backgroundDeep : const Color(0xFFE6EEF8);
    final onSurface = isDark ? textPrimary : const Color(0xFF0F172A);
    final muted = isDark ? textMuted : const Color(0xFF475569);

    final colorScheme = isDark
        ? ColorScheme.dark(
            primary: primary,
            secondary: preset.secondary,
            surface: surface,
            error: dangerRed,
            onPrimary: preset.backgroundDeep,
            onSecondary: textPrimary,
            onSurface: onSurface,
          )
        : ColorScheme.light(
            primary: primary,
            secondary: preset.secondary,
            surface: surface,
            error: const Color(0xFFDC2626),
            onPrimary: Colors.white,
            onSecondary: Colors.white,
            onSurface: onSurface,
          );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffold,
      fontFamily: 'Roboto',
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          color: onSurface,
          fontWeight: FontWeight.w800,
          letterSpacing: 2.2,
        ),
        titleMedium: TextStyle(
          color: onSurface,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.4,
        ),
        bodyMedium: TextStyle(
          color: onSurface,
          letterSpacing: 0.4,
        ),
        bodySmall: TextStyle(
          color: muted,
          letterSpacing: 0.5,
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: primary,
        inactiveTrackColor: primary.withValues(alpha: 0.22),
        thumbColor: primary,
        overlayColor: primary.withValues(alpha: 0.18),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return primary;
          }
          return muted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return primary.withValues(alpha: 0.35);
          }
          return isDark ? Colors.white10 : Colors.black12;
        }),
      ),
    );
  }

  /// Monospace telemetry style with tabular numerals for HUD readouts & logs.
  static TextStyle telemetryStyle({
    required double fontSize,
    Color color = textPrimary,
    FontWeight fontWeight = FontWeight.w700,
    double letterSpacing = 1.6,
  }) {
    return TextStyle(
      fontFamily: 'monospace',
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// Racing-HUD section title style.
  static TextStyle hudLabelStyle({
    double fontSize = 11,
    Color color = textMuted,
    FontWeight fontWeight = FontWeight.w700,
    double letterSpacing = 2.0,
  }) {
    return TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }
}
