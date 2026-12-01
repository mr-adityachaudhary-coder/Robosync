import '../../core/theme/hud_theme.dart';

/// Controller layout preference on the Cockpit screen.
enum ControllerButtonLayout {
  standard(
    id: 'standard',
    label: 'Standard',
    description: 'Joystick Left • D-Pad Right',
  ),
  swapped(
    id: 'swapped',
    label: 'Left-Handed',
    description: 'D-Pad Left • Joystick Right',
  );

  const ControllerButtonLayout({
    required this.id,
    required this.label,
    required this.description,
  });

  final String id;
  final String label;
  final String description;

  static ControllerButtonLayout fromId(String? id) {
    return ControllerButtonLayout.values.firstWhere(
      (layout) => layout.id == id,
      orElse: () => ControllerButtonLayout.standard,
    );
  }
}

/// Size multiplier presets for the virtual joystick and directional buttons.
enum ControlSizePreset {
  compact('compact', 'Compact', 0.84),
  standard('standard', 'Standard', 1.00),
  large('large', 'Large', 1.15);

  const ControlSizePreset(this.id, this.label, this.scale);

  final String id;
  final String label;
  final double scale;

  static ControlSizePreset fromId(String? id) {
    return ControlSizePreset.values.firstWhere(
      (size) => size.id == id,
      orElse: () => ControlSizePreset.standard,
    );
  }
}

/// User-customizable settings persisted locally on the device.
/// Never stores Bluetooth PINs or sensitive credentials.
class RobotSettings {
  const RobotSettings({
    required this.robotName,
    required this.forwardLabel,
    required this.backwardLabel,
    required this.leftLabel,
    required this.rightLabel,
    required this.stopLabel,
    required this.themeMode,
    required this.themePreset,
    required this.controllerLayout,
    required this.joystickSize,
    required this.buttonSize,
    required this.buttonSpacing,
    required this.joystickSensitivity,
    required this.joystickNeutralZone,
    required this.vibrationEnabled,
    required this.soundEffectsEnabled,
    required this.uiFeedbackConfirmations,
    required this.rememberLastDevice,
    this.lastDeviceName,
    this.lastDeviceAddress,
  });

  factory RobotSettings.defaults() {
    return const RobotSettings(
      robotName: 'ROBOSYNC MK-I',
      forwardLabel: 'FWD',
      backwardLabel: 'REV',
      leftLabel: 'LEFT',
      rightLabel: 'RIGHT',
      stopLabel: 'STOP',
      themeMode: AppThemeMode.dark,
      themePreset: HudThemePreset.cyberCyan,
      controllerLayout: ControllerButtonLayout.standard,
      joystickSize: ControlSizePreset.standard,
      buttonSize: ControlSizePreset.standard,
      buttonSpacing: 8.0,
      joystickSensitivity: 1.0,
      joystickNeutralZone: 0.15,
      vibrationEnabled: true,
      soundEffectsEnabled: true,
      uiFeedbackConfirmations: true,
      rememberLastDevice: true,
      lastDeviceName: null,
      lastDeviceAddress: null,
    );
  }

  factory RobotSettings.fromJson(Map<String, dynamic> json) {
    final defaults = RobotSettings.defaults();
    return RobotSettings(
      robotName: _readNonEmptyString(json['robotName'], defaults.robotName),
      forwardLabel:
          _readNonEmptyString(json['forwardLabel'], defaults.forwardLabel),
      backwardLabel:
          _readNonEmptyString(json['backwardLabel'], defaults.backwardLabel),
      leftLabel: _readNonEmptyString(json['leftLabel'], defaults.leftLabel),
      rightLabel: _readNonEmptyString(json['rightLabel'], defaults.rightLabel),
      stopLabel: _readNonEmptyString(json['stopLabel'], defaults.stopLabel),
      themeMode: AppThemeMode.fromId(json['themeMode'] as String?),
      themePreset: HudThemePreset.fromId(json['themePreset'] as String?),
      controllerLayout: ControllerButtonLayout.fromId(
        json['controllerLayout'] as String?,
      ),
      joystickSize: ControlSizePreset.fromId(json['joystickSize'] as String?),
      buttonSize: ControlSizePreset.fromId(json['buttonSize'] as String?),
      buttonSpacing: _readClampedDouble(
        json['buttonSpacing'],
        defaults.buttonSpacing,
        4.0,
        14.0,
      ),
      joystickSensitivity: _readClampedDouble(
        json['joystickSensitivity'],
        defaults.joystickSensitivity,
        0.5,
        2.0,
      ),
      joystickNeutralZone: _readClampedDouble(
        json['joystickNeutralZone'],
        defaults.joystickNeutralZone,
        0.05,
        0.30,
      ),
      vibrationEnabled:
          _readBool(json['vibrationEnabled'], defaults.vibrationEnabled),
      soundEffectsEnabled:
          _readBool(json['soundEffectsEnabled'], defaults.soundEffectsEnabled),
      uiFeedbackConfirmations: _readBool(
        json['uiFeedbackConfirmations'],
        defaults.uiFeedbackConfirmations,
      ),
      rememberLastDevice:
          _readBool(json['rememberLastDevice'], defaults.rememberLastDevice),
      lastDeviceName: _readOptionalString(json['lastDeviceName']),
      lastDeviceAddress: _readOptionalString(json['lastDeviceAddress']),
    );
  }

  final String robotName;
  final String forwardLabel;
  final String backwardLabel;
  final String leftLabel;
  final String rightLabel;
  final String stopLabel;
  final AppThemeMode themeMode;
  final HudThemePreset themePreset;
  final ControllerButtonLayout controllerLayout;
  final ControlSizePreset joystickSize;
  final ControlSizePreset buttonSize;
  final double buttonSpacing;
  final double joystickSensitivity;
  final double joystickNeutralZone;
  final bool vibrationEnabled;
  final bool soundEffectsEnabled;
  final bool uiFeedbackConfirmations;
  final bool rememberLastDevice;
  final String? lastDeviceName;
  final String? lastDeviceAddress;

  bool get hasSavedDevice =>
      lastDeviceAddress != null && lastDeviceAddress!.trim().isNotEmpty;

  RobotSettings copyWith({
    String? robotName,
    String? forwardLabel,
    String? backwardLabel,
    String? leftLabel,
    String? rightLabel,
    String? stopLabel,
    AppThemeMode? themeMode,
    HudThemePreset? themePreset,
    ControllerButtonLayout? controllerLayout,
    ControlSizePreset? joystickSize,
    ControlSizePreset? buttonSize,
    double? buttonSpacing,
    double? joystickSensitivity,
    double? joystickNeutralZone,
    bool? vibrationEnabled,
    bool? soundEffectsEnabled,
    bool? uiFeedbackConfirmations,
    bool? rememberLastDevice,
    String? lastDeviceName,
    String? lastDeviceAddress,
    bool clearSavedDevice = false,
  }) {
    return RobotSettings(
      robotName: robotName ?? this.robotName,
      forwardLabel: forwardLabel ?? this.forwardLabel,
      backwardLabel: backwardLabel ?? this.backwardLabel,
      leftLabel: leftLabel ?? this.leftLabel,
      rightLabel: rightLabel ?? this.rightLabel,
      stopLabel: stopLabel ?? this.stopLabel,
      themeMode: themeMode ?? this.themeMode,
      themePreset: themePreset ?? this.themePreset,
      controllerLayout: controllerLayout ?? this.controllerLayout,
      joystickSize: joystickSize ?? this.joystickSize,
      buttonSize: buttonSize ?? this.buttonSize,
      buttonSpacing: (buttonSpacing ?? this.buttonSpacing).clamp(4.0, 14.0),
      joystickSensitivity:
          (joystickSensitivity ?? this.joystickSensitivity).clamp(0.5, 2.0),
      joystickNeutralZone:
          (joystickNeutralZone ?? this.joystickNeutralZone).clamp(0.05, 0.30),
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      soundEffectsEnabled: soundEffectsEnabled ?? this.soundEffectsEnabled,
      uiFeedbackConfirmations:
          uiFeedbackConfirmations ?? this.uiFeedbackConfirmations,
      rememberLastDevice: rememberLastDevice ?? this.rememberLastDevice,
      lastDeviceName:
          clearSavedDevice ? null : (lastDeviceName ?? this.lastDeviceName),
      lastDeviceAddress: clearSavedDevice
          ? null
          : (lastDeviceAddress ?? this.lastDeviceAddress),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'robotName': robotName,
      'forwardLabel': forwardLabel,
      'backwardLabel': backwardLabel,
      'leftLabel': leftLabel,
      'rightLabel': rightLabel,
      'stopLabel': stopLabel,
      'themeMode': themeMode.id,
      'themePreset': themePreset.id,
      'controllerLayout': controllerLayout.id,
      'joystickSize': joystickSize.id,
      'buttonSize': buttonSize.id,
      'buttonSpacing': buttonSpacing,
      'joystickSensitivity': joystickSensitivity,
      'joystickNeutralZone': joystickNeutralZone,
      'vibrationEnabled': vibrationEnabled,
      'soundEffectsEnabled': soundEffectsEnabled,
      'uiFeedbackConfirmations': uiFeedbackConfirmations,
      'rememberLastDevice': rememberLastDevice,
      if (lastDeviceName != null) 'lastDeviceName': lastDeviceName,
      if (lastDeviceAddress != null) 'lastDeviceAddress': lastDeviceAddress,
    };
  }

  static String _readNonEmptyString(Object? value, String fallback) {
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    return fallback;
  }

  static String? _readOptionalString(Object? value) {
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    return null;
  }

  static bool _readBool(Object? value, bool fallback) {
    return value is bool ? value : fallback;
  }

  static double _readClampedDouble(
    Object? value,
    double fallback,
    double min,
    double max,
  ) {
    if (value is num && value.isFinite) {
      return value.toDouble().clamp(min, max);
    }
    return fallback;
  }
}
