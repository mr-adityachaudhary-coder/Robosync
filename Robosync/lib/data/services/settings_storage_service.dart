import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/robot_settings.dart';

/// Persists [RobotSettings] locally on the Android device via SharedPreferences.
/// Validates loaded values and falls back safely if preferences are missing
/// or corrupted.
class SettingsStorageService {
  static const String _storageKey = 'robosync_settings_v1';

  Future<RobotSettings> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawJson = prefs.getString(_storageKey);
      if (rawJson == null || rawJson.isEmpty) {
        return RobotSettings.defaults();
      }
      final decoded = jsonDecode(rawJson);
      if (decoded is Map) {
        final typed = decoded.map(
          (key, value) => MapEntry(key.toString(), value),
        );
        return RobotSettings.fromJson(typed);
      }
      return RobotSettings.defaults();
    } catch (_) {
      return RobotSettings.defaults();
    }
  }

  Future<void> saveSettings(RobotSettings settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, jsonEncode(settings.toJson()));
    } catch (_) {
      // Ignore storage errors gracefully in restricted/test environments.
    }
  }

  Future<void> clearSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_storageKey);
    } catch (_) {
      // Ignore storage errors gracefully in restricted/test environments.
    }
  }
}
