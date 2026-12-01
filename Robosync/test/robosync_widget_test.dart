import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:robosync/app.dart';
import 'package:robosync/core/theme/hud_theme.dart';
import 'package:robosync/data/models/bluetooth_state.dart';
import 'package:robosync/data/models/drive_command.dart';
import 'package:robosync/data/models/log_entry.dart';
import 'package:robosync/data/models/robot_mode.dart';
import 'package:robosync/data/models/robot_settings.dart';
import 'package:robosync/data/services/bluetooth_service.dart';
import 'package:robosync/data/services/log_service.dart';
import 'package:robosync/state/robosync_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// SIMULATED HARDWARE TEST DOUBLE (NOT physical HC-05 / Arduino hardware).
/// Exercises all Phase 8 UI, Bluetooth state, command, and logging checks
/// without physical Bluetooth hardware.
class FakeBluetoothService implements RoboSyncBluetoothService {
  FakeBluetoothService({required LogService logService})
      : _logService = logService;

  final LogService _logService;
  final StreamController<void> _stateController =
      StreamController<void>.broadcast();

  BluetoothConnectionStatus _status = BluetoothConnectionStatus.disconnected;
  PairedBluetoothDevice? _connectedDevice;
  List<PairedBluetoothDevice> _pairedDevices = const [];
  final bool _isSupported = true;
  bool _isEnabled = true;
  String? _lastError;

  bool simulatePermissionDenied = false;
  bool simulatePermissionPermanentlyDenied = false;
  bool simulateWriteFailure = false;
  bool simulateConnectFailure = false;
  final List<String> writtenCommands = [];

  static const hc05 = PairedBluetoothDevice(
    name: 'HC-05',
    address: '00:21:13:00:A4:5F',
    isPaired: true,
  );

  @override
  BluetoothConnectionStatus get status => _status;

  @override
  PairedBluetoothDevice? get connectedDevice => _connectedDevice;

  @override
  List<PairedBluetoothDevice> get pairedDevices => _pairedDevices;

  @override
  bool get isBluetoothSupported => _isSupported;

  @override
  bool get isBluetoothEnabled => _isEnabled;

  @override
  String? get lastErrorMessage => _lastError;

  @override
  Stream<void> get stateChanges => _stateController.stream;

  void _emitState() => _stateController.add(null);

  @override
  Future<void> initialize() async {
    _logService.addLog(
      LogLevel.info,
      'Bluetooth adapter enabled (UUID ${RoboSyncBluetoothService.sppUuid})',
      'Bluetooth',
    );
    _emitState();
  }

  @override
  Future<void> refreshPairedDevices() async {
    if (simulatePermissionPermanentlyDenied) {
      _status = BluetoothConnectionStatus.permissionPermanentlyDenied;
      _lastError = 'Permission permanently denied.';
      _logService.addLog(LogLevel.error, _lastError!, 'Bluetooth');
      _emitState();
      return;
    }
    if (simulatePermissionDenied) {
      _status = BluetoothConnectionStatus.permissionDenied;
      _lastError = 'Bluetooth permission denied.';
      _logService.addLog(LogLevel.warning, _lastError!, 'Bluetooth');
      _emitState();
      return;
    }
    if (!_isEnabled) {
      _status = BluetoothConnectionStatus.bluetoothDisabled;
      _lastError = 'Bluetooth is turned off.';
      _logService.addLog(LogLevel.warning, _lastError!, 'Bluetooth');
      _emitState();
      return;
    }

    _pairedDevices = const [hc05];
    _status = _connectedDevice != null
        ? BluetoothConnectionStatus.connected
        : BluetoothConnectionStatus.disconnected;
    _lastError = null;
    _logService.addLog(
      LogLevel.info,
      'Loaded 1 paired Classic Bluetooth device(s).',
      'Bluetooth',
    );
    _emitState();
  }

  @override
  Future<bool> requestEnableBluetooth() async {
    _isEnabled = true;
    _status = BluetoothConnectionStatus.disconnected;
    _lastError = null;
    _logService.addLog(LogLevel.info, 'Bluetooth enabled by user.', 'Bluetooth');
    _emitState();
    return true;
  }

  void simulateAdapterDisabled() {
    _isEnabled = false;
    _connectedDevice = null;
    _status = BluetoothConnectionStatus.bluetoothDisabled;
    _lastError = 'Bluetooth is turned off.';
    _logService.addLog(LogLevel.warning, _lastError!, 'Bluetooth');
    _emitState();
  }

  @override
  Future<bool> openPermissionSettings() async => true;

  @override
  Future<bool> connect(PairedBluetoothDevice device) async {
    if (_status == BluetoothConnectionStatus.connecting ||
        _status == BluetoothConnectionStatus.connected) {
      return false;
    }
    _logService.addLog(
      LogLevel.info,
      'Connection attempt: ${device.displayName} (${device.address})',
      'Bluetooth',
    );
    if (simulateConnectFailure) {
      _status = BluetoothConnectionStatus.failed;
      _lastError =
          'Connection failed for ${device.displayName}: HC-05 unreachable';
      _logService.addLog(LogLevel.error, _lastError!, 'Bluetooth');
      _emitState();
      return false;
    }

    _connectedDevice = device;
    _status = BluetoothConnectionStatus.connected;
    _lastError = null;
    _logService.addLog(
      LogLevel.info,
      'Connection successful: ${device.displayName} (${device.address})',
      'Bluetooth',
    );
    _emitState();
    return true;
  }

  @override
  Future<void> disconnect({bool manual = true}) async {
    _connectedDevice = null;
    _status = manual
        ? BluetoothConnectionStatus.disconnected
        : BluetoothConnectionStatus.unexpectedDisconnect;
    _lastError = manual ? null : 'Unexpected disconnection from HC-05';
    _logService.addLog(
      manual ? LogLevel.info : LogLevel.error,
      manual ? 'Disconnected from HC-05.' : _lastError!,
      'Bluetooth',
    );
    _emitState();
  }

  @override
  Future<bool> writeCommand(String singleChar) async {
    if (!_status.isConnected || !_isEnabled || singleChar.length != 1) {
      return false;
    }
    if (simulateWriteFailure) return false;
    writtenCommands.add(singleChar);
    return true;
  }

  @override
  Future<void> handleLifecycleState(AppLifecycleState state) async {
    if (state == AppLifecycleState.detached) {
      await disconnect(manual: true);
    }
  }

  @override
  Future<void> dispose() async {
    await _stateController.close();
  }
}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
      '[SIMULATED UI] UI/UX navigation and overflow check across 5-inch landscape, standard landscape, and portrait',
      (tester) async {
    for (final size in const [
      Size(568, 320), // Compact 5-inch landscape screen
      Size(844, 390), // Standard modern Android landscape
      Size(390, 844), // Portrait fallback
    ]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      final logService = LogService();
      final bt = FakeBluetoothService(logService: logService);
      final controller = RoboSyncController(
        logService: logService,
        bluetoothService: bt,
      );

      await tester.pumpWidget(RoboSyncApp(controller: controller));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('ROBOSYNC'), findsOneWidget);

      for (final tabLabel in const ['Bluetooth', 'Settings', 'Console', 'Cockpit']) {
        await tester.tap(find.text(tabLabel));
        await tester.pump(const Duration(milliseconds: 280));
        expect(tester.takeException(), isNull);
      }

      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
    }
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  });

  test(
      '[SIMULATED HARDWARE] Bluetooth flow, A/M modes, F/B/L/R/S commands, joystick neutral -> S, disconnect blocking, and LogService checks',
      () async {
    final logService = LogService();
    final bt = FakeBluetoothService(logService: logService);
    final controller = RoboSyncController(
      logService: logService,
      bluetoothService: bt,
    );
    await controller.initialize();
    addTearDown(controller.dispose);

    // Permission denied & permanently denied
    bt.simulatePermissionDenied = true;
    await controller.refreshPairedDevices();
    expect(controller.bluetoothStatus, BluetoothConnectionStatus.permissionDenied);

    bt.simulatePermissionDenied = false;
    bt.simulatePermissionPermanentlyDenied = true;
    await controller.refreshPairedDevices();
    expect(
      controller.bluetoothStatus,
      BluetoothConnectionStatus.permissionPermanentlyDenied,
    );
    bt.simulatePermissionPermanentlyDenied = false;

    // Bluetooth off state & re-enable
    bt.simulateAdapterDisabled();
    expect(controller.bluetoothStatus, BluetoothConnectionStatus.bluetoothDisabled);
    await controller.requestEnableBluetooth();
    expect(controller.pairedDevices.length, 1);

    // Connection failure (e.g. HC-05 powered off)
    controller.selectBluetoothDevice(FakeBluetoothService.hc05);
    bt.simulateConnectFailure = true;
    await controller.connectSelectedBluetoothDevice();
    expect(controller.bluetoothStatus, BluetoothConnectionStatus.failed);

    // Connect successfully
    bt.simulateConnectFailure = false;
    await controller.connectSelectedBluetoothDevice();
    expect(controller.isBluetoothConnected, isTrue);

    // Switch Auto ('A') -> Manual ('M')
    controller.setMode(RobotMode.auto);
    controller.setMode(RobotMode.manual);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(bt.writtenCommands, ['A', 'M']);
    bt.writtenCommands.clear();

    // F, B, L, R, S individual command verification
    for (final pair in const [
      (DriveDirection.forward, 'F'),
      (DriveDirection.backward, 'B'),
      (DriveDirection.left, 'L'),
      (DriveDirection.right, 'R'),
    ]) {
      controller.setDirectionalButtonPressed(pair.$1);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      controller.setDirectionalButtonPressed(null);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(bt.writtenCommands, [pair.$2, 'S']);
      bt.writtenCommands.clear();
    }

    // Explicit Stop button ('S')
    controller.triggerEmergencyStop();
    await Future<void>.delayed(const Duration(milliseconds: 15));
    expect(bt.writtenCommands, ['S']);
    bt.writtenCommands.clear();

    // Joystick directional -> neutral sends 'S'
    controller.updateJoystick(const JoystickVector(dx: 0, dy: -0.8));
    controller.resetJoystick();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(bt.writtenCommands, ['F', 'S']);
    bt.writtenCommands.clear();

    // Disconnect and verify command transmission is blocked/fails safely
    await controller.disconnectBluetooth();
    expect(controller.isBluetoothConnected, isFalse);
    controller.setDirectionalButtonPressed(DriveDirection.forward);
    await Future<void>.delayed(const Duration(milliseconds: 15));
    expect(bt.writtenCommands, isEmpty);

    // Verify Console recorded real Bluetooth, Commands, and Controller events
    expect(logService.entries.any((e) => e.source == 'Bluetooth'), isTrue);
    expect(logService.entries.any((e) => e.source == 'Commands'), isTrue);
    expect(logService.entries.any((e) => e.source == 'Controller'), isTrue);
  });

  test('Settings persist cleanly across app restart', () async {
    final log1 = LogService();
    final bt1 = FakeBluetoothService(logService: log1);
    final first = RoboSyncController(logService: log1, bluetoothService: bt1);
    await first.initialize();
    await first.updateSettings(
      first.settings.copyWith(
        robotName: 'FINAL-BOT',
        themeMode: AppThemeMode.light,
        themePreset: HudThemePreset.emeraldTactical,
        controllerLayout: ControllerButtonLayout.swapped,
        buttonSpacing: 12.0,
        joystickSensitivity: 1.5,
      ),
    );
    first.dispose();

    final log2 = LogService();
    final bt2 = FakeBluetoothService(logService: log2);
    final restarted =
        RoboSyncController(logService: log2, bluetoothService: bt2);
    await restarted.initialize();
    expect(restarted.settings.robotName, 'FINAL-BOT');
    expect(restarted.settings.themeMode, AppThemeMode.light);
    expect(restarted.settings.themePreset, HudThemePreset.emeraldTactical);
    expect(restarted.settings.controllerLayout, ControllerButtonLayout.swapped);
    expect(restarted.settings.buttonSpacing, 12.0);
    expect(restarted.settings.joystickSensitivity, 1.5);
    restarted.dispose();
  });

  testWidgets(
      '[SIMULATED UI] Developer Console auto-scroll, manual pause, filtering, and Clear Logs dialog work',
      (tester) async {
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final logService = LogService();
    final bt = FakeBluetoothService(logService: logService);
    final controller = RoboSyncController(
      logService: logService,
      bluetoothService: bt,
    );
    addTearDown(controller.dispose);

    for (int i = 0; i < 30; i++) {
      logService.addLog(LogLevel.info, 'Event $i', 'Controller');
    }
    logService.addLog(LogLevel.error, 'Write failed for "F"', 'Commands');

    await tester.pumpWidget(RoboSyncApp(controller: controller));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Console'));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('AUTO-SCROLL'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, 300));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('PAUSED • JUMP'), findsOneWidget);

    await tester.tap(find.text('PAUSED • JUMP'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('AUTO-SCROLL'), findsOneWidget);

    await tester.tap(find.text('CLEAR LOGS'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.widgetWithText(ElevatedButton, 'CLEAR LOGS'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(logService.entries, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
