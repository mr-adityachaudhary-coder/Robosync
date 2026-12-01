import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import '../data/models/bluetooth_state.dart';
import '../data/models/drive_command.dart';
import '../data/models/log_entry.dart';
import '../data/models/robot_command.dart';
import '../data/models/robot_mode.dart';
import '../data/models/robot_settings.dart';
import '../data/services/bluetooth_service.dart';
import '../data/services/log_service.dart';
import '../data/services/robot_command_service.dart';
import '../data/services/settings_storage_service.dart';
import 'controller_state.dart';

/// Top-level navigation destinations in the ROBOSYNC HUD.
enum HudTab {
  cockpit('Cockpit', 'HUD'),
  bluetooth('Bluetooth', 'SPP'),
  settings('Settings', 'CFG'),
  console('Console', 'LOG');

  const HudTab(this.label, this.shortTag);

  final String label;
  final String shortTag;
}

/// Centralized state manager for ROBOSYNC.
/// Shares a single [LogService] across Bluetooth, Command, Controller, and Settings.
class RoboSyncController extends ChangeNotifier {
  RoboSyncController({
    LogService? logService,
    SettingsStorageService? storageService,
    RoboSyncBluetoothService? bluetoothService,
    RobotCommandService? commandService,
  })  : _logService = logService ?? LogService(),
        _ownsLogService = logService == null,
        _storageService = storageService ?? SettingsStorageService() {
    _bluetoothService = bluetoothService ??
        AndroidClassicBluetoothService(logService: _logService);
    _commandService = commandService ??
        RobotCommandService(
          bluetoothService: _bluetoothService,
          logService: _logService,
        );
    _seedInitialConsoleEvents();
  }

  final LogService _logService;
  final bool _ownsLogService;
  final SettingsStorageService _storageService;
  late final RoboSyncBluetoothService _bluetoothService;
  late final RobotCommandService _commandService;

  StreamSubscription<void>? _btStateSub;

  HudTab _activeTab = HudTab.cockpit;
  RobotMode _mode = RobotMode.manual;
  RobotSettings _settings = RobotSettings.defaults();
  JoystickVector _joystickVector = JoystickVector.zero;
  DriveDirection? _pressedButtonDirection;
  bool _stopActive = false;
  int _emergencyPulseCount = 0;

  PairedBluetoothDevice? _selectedDevice;

  DateTime? _lastJoystickLogTime;
  DateTime? _lastCollisionWarningTime;

  LogService get logService => _logService;
  HudTab get activeTab => _activeTab;
  RobotMode get mode => _mode;
  RobotSettings get settings => _settings;
  JoystickVector get joystickVector => _joystickVector;
  DriveDirection? get pressedButtonDirection => _pressedButtonDirection;
  bool get emergencyStopLatched => _stopActive;
  int get emergencyPulseCount => _emergencyPulseCount;
  RobotCommand? get lastSentCommand => _commandService.lastSentCommand;

  double get neutralZone => _settings.joystickNeutralZone;
  double get sensitivity => _settings.joystickSensitivity;

  /// Manual controls are usable only while connected and in MANUAL mode.
  bool get isManualControlEnabled =>
      isBluetoothConnected && _mode == RobotMode.manual;

  /// True when a D-pad button is held, locking out simultaneous joystick steering.
  bool get isJoystickLockedByDpad => _pressedButtonDirection != null;

  /// True when joystick is outside neutral zone, locking out D-pad presses.
  bool get isDpadLockedByJoystick =>
      !_joystickVector.isNeutralFor(_settings.joystickNeutralZone);

  /// Centralized snapshot of all controller state properties.
  ControllerState get controllerState {
    final nz = _settings.joystickNeutralZone;
    return ControllerState(
      selectedMode: _mode,
      joystickX: _joystickVector.dx,
      joystickY: -_joystickVector.dy,
      joystickDisplacement: _joystickVector.displacementFor(nz),
      joystickDirection: _joystickVector.directionFor(nz),
      activeDirectionalInput: _pressedButtonDirection,
      stopActive: _stopActive,
      sensitivity: _settings.joystickSensitivity,
      neutralZone: nz,
    );
  }

  BluetoothConnectionStatus get bluetoothStatus => _bluetoothService.status;
  PairedBluetoothDevice? get connectedDevice =>
      _bluetoothService.connectedDevice;
  PairedBluetoothDevice? get selectedDevice => _selectedDevice;
  List<PairedBluetoothDevice> get pairedDevices =>
      _bluetoothService.pairedDevices;
  bool get isBluetoothConnected => _bluetoothService.status.isConnected;
  bool get isBluetoothEnabled => _bluetoothService.isBluetoothEnabled;
  bool get isBluetoothSupported => _bluetoothService.isBluetoothSupported;
  String? get bluetoothErrorMessage => _bluetoothService.lastErrorMessage;

  UnmodifiableListView<LogEntry> get consoleEvents => _logService.entries;

  /// Distance readout remains a placeholder; firmware does not stream sensors.
  String get distancePlaceholder => '-- cm';

  /// Active drive direction resolved from Stop, D-pad, or Joystick.
  DriveDirection get activeDirection {
    if (!isBluetoothConnected) return DriveDirection.neutral;
    if (_stopActive) return DriveDirection.stop;
    if (!isManualControlEnabled) return DriveDirection.neutral;
    if (_pressedButtonDirection != null) return _pressedButtonDirection!;
    return _joystickVector.directionFor(_settings.joystickNeutralZone);
  }

  /// Human-readable status banner for the Cockpit center telemetry panel.
  String get robotStatusLabel {
    if (!isBluetoothConnected) {
      return 'NOT CONNECTED • CONNECT HC-05';
    }
    if (_stopActive) return 'STOP (S) SENT • IDLE';
    if (_mode == RobotMode.auto) {
      return 'AUTO MODE (A) ACTIVE • MANUAL LOCKED';
    }
    if (_pressedButtonDirection != null) {
      return 'TX "${_pressedButtonDirection!.keyCode}" • ${_pressedButtonDirection!.label}';
    }
    final joyDir = _joystickVector.directionFor(_settings.joystickNeutralZone);
    if (joyDir != DriveDirection.neutral) {
      final pct =
          (_joystickVector.displacementFor(_settings.joystickNeutralZone) * 100)
              .round();
      return 'TX "${joyDir.keyCode}" • JOYSTICK ${joyDir.label} ($pct%)';
    }
    return 'CONNECTED • ${connectedDevice?.displayName ?? 'HC-05'}';
  }

  Future<void> initialize() async {
    _settings = await _storageService.loadSettings();
    if (_settings.rememberLastDevice && _settings.hasSavedDevice) {
      _selectedDevice = PairedBluetoothDevice(
        name: _settings.lastDeviceName ?? 'HC-05',
        address: _settings.lastDeviceAddress!,
        isPaired: true,
      );
    }
    _logService.addLog(
      LogLevel.info,
      'Loaded local preferences (theme=${_settings.themeMode.id}/${_settings.themePreset.id}, layout=${_settings.controllerLayout.id}, sens=${_settings.joystickSensitivity.toStringAsFixed(1)}x)',
      'Settings',
    );

    _btStateSub = _bluetoothService.stateChanges.listen((_) {
      if (_selectedDevice == null && pairedDevices.isNotEmpty) {
        _selectedDevice = pairedDevices.first;
      } else if (_selectedDevice != null &&
          pairedDevices.isNotEmpty &&
          !pairedDevices.contains(_selectedDevice)) {
        _selectedDevice = pairedDevices.first;
      }

      if (!isBluetoothConnected) {
        _resetControllerStateOnDisconnect();
      }
      notifyListeners();
    });

    await _bluetoothService.initialize();
    notifyListeners();
  }

  void _resetControllerStateOnDisconnect() {
    _joystickVector = JoystickVector.zero;
    _pressedButtonDirection = null;
    _stopActive = false;
    _mode = RobotMode.manual;
    _lastJoystickLogTime = null;
    _commandService.resetSession();
  }

  void selectTab(HudTab tab) {
    if (_activeTab == tab) return;
    _activeTab = tab;
    _triggerUiFeedback();
    notifyListeners();
  }

  void setMode(RobotMode nextMode) {
    if (!isBluetoothConnected) return;

    final modeActuallyChanged = _mode != nextMode;
    if (!modeActuallyChanged && !_stopActive) return;

    final hadActiveManualDrive = _pressedButtonDirection != null ||
        !_joystickVector.isNeutralFor(_settings.joystickNeutralZone);

    _mode = nextMode;
    _stopActive = false;

    if (nextMode == RobotMode.auto) {
      _joystickVector = JoystickVector.zero;
      _pressedButtonDirection = null;
      _lastJoystickLogTime = null;
    }

    _triggerUiFeedback();

    if (modeActuallyChanged) {
      if (nextMode == RobotMode.auto) {
        if (hadActiveManualDrive) {
          unawaited(_commandService.sendCommand(RobotCommand.stop));
        }
        unawaited(_commandService.sendCommand(RobotCommand.autoMode));
      } else {
        unawaited(_commandService.sendCommand(RobotCommand.manualMode));
      }

      _logService.addLog(
        LogLevel.info,
        nextMode == RobotMode.auto
            ? 'Mode changed to AUTO (A) — manual directional controls disabled'
            : 'Mode changed to MANUAL (M) — manual directional controls enabled',
        'Controller',
      );
    }

    notifyListeners();
  }

  void updateJoystick(JoystickVector rawVector) {
    if (!isBluetoothConnected) return;

    if (!isManualControlEnabled) {
      _logBlockedSimultaneousInput(
        'Blocked joystick move: AUTO mode is active',
      );
      return;
    }

    if (_pressedButtonDirection != null) {
      _logBlockedSimultaneousInput(
        'Blocked joystick drag while button ${_pressedButtonDirection!.label} (${_pressedButtonDirection!.keyCode}) is held',
      );
      return;
    }

    final nz = _settings.joystickNeutralZone;
    if (rawVector.isNeutralFor(nz)) {
      final wasActive = !_joystickVector.isNeutralFor(nz);
      _joystickVector = JoystickVector.zero;
      if (wasActive) {
        _lastJoystickLogTime = null;
        _logService.addLog(
          LogLevel.info,
          'Joystick returned to neutral zone (${(nz * 100).round()}%) -> sending S',
          'Controller',
        );
        unawaited(_commandService.sendCommand(RobotCommand.stop));
      }
      notifyListeners();
      return;
    }

    double sx = rawVector.dx * _settings.joystickSensitivity;
    double sy = rawVector.dy * _settings.joystickSensitivity;
    final mag = math.sqrt(sx * sx + sy * sy);
    if (mag > 1.0) {
      sx /= mag;
      sy /= mag;
    }

    _joystickVector = JoystickVector(dx: sx, dy: sy);
    if (_stopActive) {
      _stopActive = false;
    }

    final dir = _joystickVector.directionFor(nz);
    final cmd = RobotCommand.fromDirection(dir);
    if (cmd != null) {
      unawaited(_commandService.sendCommand(cmd));
    }

    final now = DateTime.now();
    if (_lastJoystickLogTime == null ||
        now.difference(_lastJoystickLogTime!) >
            const Duration(milliseconds: 260)) {
      _lastJoystickLogTime = now;
      final dispPct = (_joystickVector.displacementFor(nz) * 100).round();
      _logService.addLog(
        LogLevel.info,
        'Joystick moved: ${dir.label} (${dir.keyCode}) disp=$dispPct% x=${sx.toStringAsFixed(2)} y=${(-sy).toStringAsFixed(2)}',
        'Controller',
      );
    }

    notifyListeners();
  }

  void resetJoystick() {
    if (!isBluetoothConnected) {
      _joystickVector = JoystickVector.zero;
      _lastJoystickLogTime = null;
      notifyListeners();
      return;
    }

    final wasActive = !_joystickVector.isNeutralFor(_settings.joystickNeutralZone);
    _joystickVector = JoystickVector.zero;
    _lastJoystickLogTime = null;
    if (wasActive) {
      _logService.addLog(
        LogLevel.info,
        'Joystick neutral return on release -> sending S',
        'Controller',
      );
      unawaited(_commandService.sendCommand(RobotCommand.stop));
    }
    notifyListeners();
  }

  void setDirectionalButtonPressed(DriveDirection? direction) {
    if (!isBluetoothConnected) return;

    if (direction != null) {
      if (!isManualControlEnabled) {
        _logBlockedSimultaneousInput(
          'Blocked ${direction.label} (${direction.keyCode}): AUTO mode is active',
        );
        return;
      }
      if (!_joystickVector.isNeutralFor(_settings.joystickNeutralZone)) {
        _logBlockedSimultaneousInput(
          'Blocked ${direction.label} (${direction.keyCode}) while joystick is active',
        );
        return;
      }
      if (_pressedButtonDirection != null &&
          _pressedButtonDirection != direction) {
        _logBlockedSimultaneousInput(
          'Blocked conflicting ${direction.label} (${direction.keyCode}) while ${_pressedButtonDirection!.label} is pressed',
        );
        return;
      }
    }

    if (_pressedButtonDirection == direction) return;
    final previous = _pressedButtonDirection;
    _pressedButtonDirection = direction;

    if (direction != null) {
      _stopActive = false;
      _triggerUiFeedback();
      final cmd = RobotCommand.fromDirection(direction);
      if (cmd != null) {
        unawaited(_commandService.sendCommand(cmd));
      }
      _logService.addLog(
        LogLevel.info,
        'Direction button pressed: ${direction.label} (${direction.keyCode}) "${_resolveLabelForDirection(direction)}"',
        'Controller',
      );
    } else if (previous != null) {
      _logService.addLog(
        LogLevel.info,
        'Direction button released: ${previous.label} (${previous.keyCode}) -> sending S',
        'Controller',
      );
      unawaited(_commandService.sendCommand(RobotCommand.stop));
    }
    notifyListeners();
  }

  /// Software Stop (S): sends 'S' immediately and resets active controller states.
  void triggerEmergencyStop() {
    if (!isBluetoothConnected) return;

    _stopActive = true;
    _pressedButtonDirection = null;
    _joystickVector = JoystickVector.zero;
    _lastJoystickLogTime = null;
    _emergencyPulseCount += 1;
    _triggerStopFeedback();

    unawaited(_commandService.sendCommand(RobotCommand.stop, force: true));
    _logService.addLog(
      LogLevel.warning,
      'Stop (S) button pressed (pulse #$_emergencyPulseCount) — active controller inputs reset',
      'Controller',
    );
    notifyListeners();
  }

  void selectBluetoothDevice(PairedBluetoothDevice device) {
    if (bluetoothStatus.isBusy) return;
    _selectedDevice = device;
    _triggerUiFeedback();
    _logService.addLog(
      LogLevel.info,
      'Device selected: ${device.displayName} (${device.address})',
      'Bluetooth',
    );
    if (_settings.rememberLastDevice) {
      _settings = _settings.copyWith(
        lastDeviceName: device.displayName,
        lastDeviceAddress: device.address,
      );
      unawaited(_storageService.saveSettings(_settings));
    }
    notifyListeners();
  }

  Future<void> refreshPairedDevices() async {
    _triggerUiFeedback();
    await _bluetoothService.refreshPairedDevices();
  }

  Future<void> requestEnableBluetooth() async {
    _triggerUiFeedback();
    final enabled = await _bluetoothService.requestEnableBluetooth();
    if (enabled) {
      await _bluetoothService.refreshPairedDevices();
    }
  }

  Future<void> openBluetoothPermissionSettings() async {
    _triggerUiFeedback();
    await _bluetoothService.openPermissionSettings();
  }

  Future<void> connectSelectedBluetoothDevice() async {
    if (bluetoothStatus.isBusy || isBluetoothConnected) return;
    final target = _selectedDevice;
    if (target == null) {
      _triggerUiFeedback();
      _logService.addLog(
        LogLevel.warning,
        'Connect requested without a selected paired device.',
        'Bluetooth',
      );
      notifyListeners();
      return;
    }
    _triggerUiFeedback();
    final ok = await _bluetoothService.connect(target);
    if (ok && _settings.rememberLastDevice) {
      _settings = _settings.copyWith(
        lastDeviceName: target.displayName,
        lastDeviceAddress: target.address,
      );
      await _storageService.saveSettings(_settings);
    }
  }

  Future<bool> reconnectSavedBluetoothDevice() async {
    if (bluetoothStatus.isBusy || isBluetoothConnected) return false;
    if (!_settings.hasSavedDevice) {
      _triggerUiFeedback();
      _logService.addLog(
        LogLevel.warning,
        'Manual reconnect skipped: no saved Bluetooth device preference.',
        'Bluetooth',
      );
      notifyListeners();
      return false;
    }

    final saved = PairedBluetoothDevice(
      name: _settings.lastDeviceName ?? 'HC-05',
      address: _settings.lastDeviceAddress!,
      isPaired: true,
    );
    _selectedDevice = saved;
    _triggerUiFeedback();
    _logService.addLog(
      LogLevel.info,
      'Manual reconnect requested for ${saved.displayName} (${saved.address})',
      'Bluetooth',
    );
    notifyListeners();
    return _bluetoothService.connect(saved);
  }

  Future<void> clearSavedBluetoothDevice() async {
    _triggerUiFeedback();
    _settings = _settings.copyWith(clearSavedDevice: true);
    await _storageService.saveSettings(_settings);
    _logService.addLog(
      LogLevel.info,
      'Bluetooth preference updated: cleared saved last-device preference',
      'Settings',
    );
    notifyListeners();
  }

  Future<void> disconnectBluetooth() async {
    _triggerUiFeedback();
    _resetControllerStateOnDisconnect();
    await _bluetoothService.disconnect(manual: true);
  }

  Future<void> handleAppLifecycleState(AppLifecycleState state) async {
    await _bluetoothService.handleLifecycleState(state);
  }

  Future<void> updateSettings(RobotSettings updated) async {
    final previous = _settings;
    _settings = updated;
    _triggerUiFeedback();
    await _storageService.saveSettings(updated);

    if (previous.themeMode != updated.themeMode ||
        previous.themePreset != updated.themePreset) {
      _logService.addLog(
        LogLevel.info,
        'Theme changed: mode=${updated.themeMode.id}, accent=${updated.themePreset.id}',
        'Settings',
      );
    }
    if ((previous.joystickSensitivity - updated.joystickSensitivity).abs() >
        0.001) {
      _logService.addLog(
        LogLevel.info,
        'Joystick sensitivity changed to ${updated.joystickSensitivity.toStringAsFixed(1)}x',
        'Settings',
      );
    }
    if (previous.controllerLayout != updated.controllerLayout) {
      _logService.addLog(
        LogLevel.info,
        'Controller layout changed to ${updated.controllerLayout.id}',
        'Settings',
      );
    }
    if (previous.vibrationEnabled != updated.vibrationEnabled ||
        previous.soundEffectsEnabled != updated.soundEffectsEnabled ||
        previous.uiFeedbackConfirmations != updated.uiFeedbackConfirmations) {
      _logService.addLog(
        LogLevel.info,
        'Audio/feedback preferences changed: vibration=${updated.vibrationEnabled}, sound=${updated.soundEffectsEnabled}, uiConfirm=${updated.uiFeedbackConfirmations}',
        'Settings',
      );
    }
    if (previous.rememberLastDevice != updated.rememberLastDevice) {
      _logService.addLog(
        LogLevel.info,
        'Bluetooth preference changed: rememberLastDevice=${updated.rememberLastDevice}',
        'Settings',
      );
    }
    if (previous.joystickSize != updated.joystickSize ||
        previous.buttonSize != updated.buttonSize ||
        (previous.buttonSpacing - updated.buttonSpacing).abs() > 0.01 ||
        (previous.joystickNeutralZone - updated.joystickNeutralZone).abs() >
            0.001 ||
        previous.robotName != updated.robotName ||
        previous.forwardLabel != updated.forwardLabel ||
        previous.backwardLabel != updated.backwardLabel ||
        previous.leftLabel != updated.leftLabel ||
        previous.rightLabel != updated.rightLabel ||
        previous.stopLabel != updated.stopLabel) {
      _logService.addLog(
        LogLevel.info,
        'Controller settings updated: joySize=${updated.joystickSize.id}, btnSize=${updated.buttonSize.id}, spacing=${updated.buttonSpacing.round()}px, nz=${(updated.joystickNeutralZone * 100).round()}%',
        'Settings',
      );
    }
    notifyListeners();
  }

  Future<void> resetSettingsToDefaults() async {
    _settings = RobotSettings.defaults();
    _triggerUiFeedback();
    await _storageService.clearSettings();
    _logService.addLog(
      LogLevel.warning,
      'All settings reset to defaults (Bluetooth permissions & system pairing untouched)',
      'Settings',
    );
    notifyListeners();
  }

  void clearConsoleLogs() {
    _triggerUiFeedback();
    _logService.clearLogs();
    notifyListeners();
  }

  String _resolveLabelForDirection(DriveDirection direction) {
    return switch (direction) {
      DriveDirection.forward => _settings.forwardLabel,
      DriveDirection.backward => _settings.backwardLabel,
      DriveDirection.left => _settings.leftLabel,
      DriveDirection.right => _settings.rightLabel,
      DriveDirection.stop => _settings.stopLabel,
      DriveDirection.neutral => 'NEUTRAL',
    };
  }

  void _logBlockedSimultaneousInput(String reason) {
    final now = DateTime.now();
    if (_lastCollisionWarningTime != null &&
        now.difference(_lastCollisionWarningTime!) <
            const Duration(milliseconds: 500)) {
      return;
    }
    _lastCollisionWarningTime = now;
    _logService.addLog(LogLevel.warning, reason, 'Controller');
    notifyListeners();
  }

  void _seedInitialConsoleEvents() {
    _logService.addLog(
      LogLevel.info,
      'ROBOSYNC initialized — awaiting real Bluetooth, Command, and Controller events',
      'Controller',
    );
  }

  void _triggerUiFeedback() {
    if (_settings.vibrationEnabled) {
      HapticFeedback.selectionClick();
    }
    if (_settings.soundEffectsEnabled) {
      SystemSound.play(SystemSoundType.click);
    }
  }

  void _triggerStopFeedback() {
    if (_settings.vibrationEnabled) {
      HapticFeedback.heavyImpact();
    }
    if (_settings.soundEffectsEnabled) {
      SystemSound.play(SystemSoundType.alert);
    }
  }

  @override
  void dispose() {
    _btStateSub?.cancel();
    unawaited(_commandService.dispose());
    unawaited(_bluetoothService.dispose());
    if (_ownsLogService) {
      _logService.dispose();
    }
    super.dispose();
  }
}
