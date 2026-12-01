import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_bluetooth_classic_serial/flutter_bluetooth_classic.dart';
import '../models/bluetooth_state.dart';
import '../models/log_entry.dart';
import 'bluetooth_permission_service.dart';
import 'log_service.dart';

/// Reusable Classic Bluetooth SPP service boundary.
/// Keeps platform Bluetooth logic completely separate from UI widgets.
abstract class RoboSyncBluetoothService {
  /// Standard Bluetooth Serial Port Profile (SPP) UUID used by HC-05.
  static const String sppUuid = '00001101-0000-1000-8000-00805F9B34FB';

  BluetoothConnectionStatus get status;
  PairedBluetoothDevice? get connectedDevice;
  List<PairedBluetoothDevice> get pairedDevices;
  bool get isBluetoothSupported;
  bool get isBluetoothEnabled;
  String? get lastErrorMessage;

  Stream<void> get stateChanges;

  Future<void> initialize();
  Future<void> refreshPairedDevices();
  Future<bool> requestEnableBluetooth();
  Future<bool> openPermissionSettings();
  Future<bool> connect(PairedBluetoothDevice device);
  Future<void> disconnect({bool manual = true});
  Future<bool> writeCommand(String singleChar);
  Future<void> handleLifecycleState(AppLifecycleState state);
  Future<void> dispose();
}

/// Production Android Classic Bluetooth (RFCOMM / SPP) implementation backed
/// by `flutter_bluetooth_classic_serial` with injected [LogService].
class AndroidClassicBluetoothService implements RoboSyncBluetoothService {
  AndroidClassicBluetoothService({
    FlutterBluetoothClassic? plugin,
    BluetoothPermissionGateway? permissionGateway,
    LogService? logService,
    this.connectionTimeout = const Duration(seconds: 12),
  })  : _bluetooth = plugin ?? FlutterBluetoothClassic(),
        _permissionGateway =
            permissionGateway ?? AndroidBluetoothPermissionService(),
        _logService = logService ?? LogService(),
        _ownsLogService = logService == null;

  static const String _logSource = 'Bluetooth';

  final FlutterBluetoothClassic _bluetooth;
  final BluetoothPermissionGateway _permissionGateway;
  final LogService _logService;
  final bool _ownsLogService;
  final Duration connectionTimeout;

  final StreamController<void> _stateStreamController =
      StreamController<void>.broadcast();

  StreamSubscription<BluetoothState>? _adapterStateSub;
  StreamSubscription<BluetoothConnectionState>? _connectionStateSub;

  BluetoothConnectionStatus _status = BluetoothConnectionStatus.disconnected;
  PairedBluetoothDevice? _connectedDevice;
  PairedBluetoothDevice? _pendingDevice;
  List<PairedBluetoothDevice> _pairedDevices = const [];
  bool _isSupported = true;
  bool _isEnabled = false;
  bool _manualDisconnectInProgress = false;
  bool _initialized = false;
  bool _disposed = false;
  String? _lastErrorMessage;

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
  String? get lastErrorMessage => _lastErrorMessage;

  @override
  Stream<void> get stateChanges => _stateStreamController.stream;

  @override
  Future<void> initialize() async {
    if (_initialized || _disposed) return;
    _initialized = true;

    _attachListeners();

    try {
      _isSupported = await _bluetooth.isBluetoothSupported();
      if (!_isSupported) {
        _status = BluetoothConnectionStatus.unsupported;
        _lastErrorMessage = 'Device does not support Bluetooth Classic.';
        _log(
          LogLevel.error,
          'Bluetooth Classic hardware is not supported on this device',
        );
        _emitState();
        return;
      }

      _isEnabled = await _bluetooth.isBluetoothEnabled();
      if (_isEnabled) {
        _log(
          LogLevel.info,
          'Bluetooth adapter enabled (SPP UUID ${RoboSyncBluetoothService.sppUuid})',
        );
      } else {
        _status = BluetoothConnectionStatus.bluetoothDisabled;
        _log(
          LogLevel.warning,
          'Bluetooth adapter disabled. Enable Bluetooth to list paired HC-05 devices.',
        );
      }
      _emitState();
    } catch (error) {
      _lastErrorMessage = 'Failed to inspect Bluetooth adapter: $error';
      _log(LogLevel.error, _lastErrorMessage!);
      _emitState();
    }
  }

  void _attachListeners() {
    _adapterStateSub?.cancel();
    _adapterStateSub = _bluetooth.onStateChanged.listen(
      (BluetoothState state) {
        if (_disposed) return;
        final wasEnabled = _isEnabled;
        _isEnabled = state.isEnabled;

        if (!_isEnabled) {
          final droppedActive = _connectedDevice != null || _status.isConnected;
          _connectedDevice = null;
          _pendingDevice = null;
          _status = BluetoothConnectionStatus.bluetoothDisabled;
          _log(
            LogLevel.warning,
            droppedActive
                ? 'Bluetooth turned OFF during active session; local socket cleared.'
                : 'Bluetooth adapter turned OFF.',
          );
          _emitState();
        } else if (!wasEnabled && _isEnabled) {
          if (_status == BluetoothConnectionStatus.bluetoothDisabled) {
            _status = BluetoothConnectionStatus.disconnected;
          }
          _log(LogLevel.info, 'Bluetooth adapter turned ON.');
          _emitState();
        }
      },
      onError: (Object error) {
        _log(LogLevel.error, 'Adapter state stream error: $error');
      },
    );

    _connectionStateSub?.cancel();
    _connectionStateSub = _bluetooth.onConnectionChanged.listen(
      (BluetoothConnectionState connState) {
        if (_disposed) return;

        if (connState.isConnected) {
          final target = _pendingDevice ??
              _connectedDevice ??
              _findDeviceByAddress(connState.deviceAddress) ??
              PairedBluetoothDevice(
                name: 'HC-05',
                address: connState.deviceAddress,
              );
          if (_status != BluetoothConnectionStatus.connected) {
            _connectedDevice = target;
            _pendingDevice = null;
            _status = BluetoothConnectionStatus.connected;
            _lastErrorMessage = null;
            _log(
              LogLevel.info,
              'Connected to ${target.displayName} (${target.address}) via SPP',
            );
            _emitState();
          }
        } else {
          if (_status == BluetoothConnectionStatus.connected &&
              !_manualDisconnectInProgress) {
            final droppedName = _connectedDevice?.displayName ?? 'device';
            final droppedAddr =
                _connectedDevice?.address ?? connState.deviceAddress;
            _connectedDevice = null;
            _pendingDevice = null;
            _status = BluetoothConnectionStatus.unexpectedDisconnect;
            _lastErrorMessage =
                'Unexpected disconnection from $droppedName ($droppedAddr): ${connState.status}';
            _log(LogLevel.error, _lastErrorMessage!);
            _emitState();
          }
        }
      },
      onError: (Object error) {
        _log(LogLevel.error, 'Connection stream error: $error');
      },
    );
  }

  PairedBluetoothDevice? _findDeviceByAddress(String address) {
    for (final d in _pairedDevices) {
      if (d.address.toUpperCase() == address.toUpperCase()) return d;
    }
    return null;
  }

  Future<bool> _verifyPermissionsAndAdapter() async {
    final permResult = await _permissionGateway.ensureBluetoothPermissions();
    if (!permResult.isGranted) {
      _lastErrorMessage = permResult.message;
      final permanent =
          permResult.outcome == BluetoothPermissionOutcome.permanentlyDenied;
      _status = permanent
          ? BluetoothConnectionStatus.permissionPermanentlyDenied
          : BluetoothConnectionStatus.permissionDenied;
      _log(
        permanent ? LogLevel.error : LogLevel.warning,
        permResult.message,
      );
      _emitState();
      return false;
    }

    _log(LogLevel.info, permResult.message);

    _isSupported = await _bluetooth.isBluetoothSupported();
    if (!_isSupported) {
      _status = BluetoothConnectionStatus.unsupported;
      _lastErrorMessage = 'Classic Bluetooth is not supported on this device.';
      _log(LogLevel.error, _lastErrorMessage!);
      _emitState();
      return false;
    }

    _isEnabled = await _bluetooth.isBluetoothEnabled();
    if (!_isEnabled) {
      _status = BluetoothConnectionStatus.bluetoothDisabled;
      _lastErrorMessage = 'Bluetooth is turned off.';
      _log(LogLevel.warning, 'Cannot proceed while Bluetooth is disabled.');
      _emitState();
      return false;
    }

    return true;
  }

  @override
  Future<void> refreshPairedDevices() async {
    if (_disposed || _status.isBusy) return;

    final previousStatus = _status;
    _status = BluetoothConnectionStatus.refreshing;
    _lastErrorMessage = null;
    _emitState();

    try {
      final ready = await _verifyPermissionsAndAdapter();
      if (!ready) return;

      final rawDevices = await _bluetooth.getPairedDevices();
      final mapped = rawDevices
          .where((d) => d.paired)
          .map(
            (d) => PairedBluetoothDevice(
              name: d.name,
              address: d.address,
              isPaired: d.paired,
            ),
          )
          .toList()
        ..sort((a, b) {
          if (a.isLikelyHc05 != b.isLikelyHc05) {
            return a.isLikelyHc05 ? -1 : 1;
          }
          return a.displayName.compareTo(b.displayName);
        });

      _pairedDevices = mapped;
      _status = _connectedDevice != null
          ? BluetoothConnectionStatus.connected
          : previousStatus == BluetoothConnectionStatus.connected
              ? BluetoothConnectionStatus.connected
              : BluetoothConnectionStatus.disconnected;

      _log(
        mapped.isEmpty ? LogLevel.warning : LogLevel.info,
        mapped.isEmpty
            ? 'No paired Bluetooth Classic devices found. Pair HC-05 in Android settings.'
            : 'Loaded ${mapped.length} paired Classic Bluetooth device(s).',
      );
      _emitState();
    } catch (error) {
      _status = BluetoothConnectionStatus.failed;
      _lastErrorMessage = 'Failed to list paired devices: $error';
      _log(LogLevel.error, _lastErrorMessage!);
      _emitState();
    }
  }

  @override
  Future<bool> requestEnableBluetooth() async {
    if (_disposed) return false;
    try {
      final perm = await _permissionGateway.ensureBluetoothPermissions();
      if (!perm.isGranted) {
        _status = perm.outcome == BluetoothPermissionOutcome.permanentlyDenied
            ? BluetoothConnectionStatus.permissionPermanentlyDenied
            : BluetoothConnectionStatus.permissionDenied;
        _lastErrorMessage = perm.message;
        _log(LogLevel.warning, perm.message);
        _emitState();
        return false;
      }

      final enabled = await _bluetooth.enableBluetooth();
      _isEnabled = enabled || await _bluetooth.isBluetoothEnabled();
      if (_isEnabled) {
        _status = BluetoothConnectionStatus.disconnected;
        _lastErrorMessage = null;
        _log(LogLevel.info, 'Bluetooth enabled by user.');
      } else {
        _status = BluetoothConnectionStatus.bluetoothDisabled;
        _log(LogLevel.warning, 'User declined or failed to enable Bluetooth.');
      }
      _emitState();
      return _isEnabled;
    } catch (error) {
      _lastErrorMessage = 'Unable to prompt Bluetooth enable: $error';
      _log(LogLevel.error, _lastErrorMessage!);
      _emitState();
      return false;
    }
  }

  @override
  Future<bool> openPermissionSettings() {
    return _permissionGateway.openAppPermissionSettings();
  }

  @override
  Future<bool> connect(PairedBluetoothDevice device) async {
    if (_disposed) return false;

    if (_status == BluetoothConnectionStatus.connecting ||
        _status == BluetoothConnectionStatus.connected) {
      _log(
        LogLevel.warning,
        'Ignored duplicate connect request while status is ${_status.badgeText}.',
      );
      return false;
    }

    final ready = await _verifyPermissionsAndAdapter();
    if (!ready) return false;

    _pendingDevice = device;
    _status = BluetoothConnectionStatus.connecting;
    _lastErrorMessage = null;
    _log(
      LogLevel.info,
      'Connection attempt: ${device.displayName} (${device.address}) via SPP UUID ${RoboSyncBluetoothService.sppUuid}',
    );
    _emitState();

    try {
      final success = await _bluetooth
          .connect(device.address)
          .timeout(connectionTimeout);

      if (_disposed) return false;

      if (success) {
        _connectedDevice = device;
        _pendingDevice = null;
        _status = BluetoothConnectionStatus.connected;
        _lastErrorMessage = null;
        _log(
          LogLevel.info,
          'Connection successful: ${device.displayName} (${device.address})',
        );
        _emitState();
        return true;
      }

      _pendingDevice = null;
      _connectedDevice = null;
      _status = BluetoothConnectionStatus.failed;
      _lastErrorMessage =
          'Connection failed for ${device.displayName} (${device.address}): plugin returned false.';
      _log(LogLevel.error, _lastErrorMessage!);
      _emitState();
      return false;
    } on TimeoutException {
      _pendingDevice = null;
      _connectedDevice = null;
      _status = BluetoothConnectionStatus.timedOut;
      _lastErrorMessage =
          'Connection timed out for ${device.displayName} after ${connectionTimeout.inSeconds}s.';
      _log(LogLevel.error, _lastErrorMessage!);
      await _safePluginDisconnect();
      _emitState();
      return false;
    } catch (error) {
      _pendingDevice = null;
      _connectedDevice = null;
      _status = BluetoothConnectionStatus.failed;
      _lastErrorMessage =
          'Connection failed for ${device.displayName} (${device.address}): $error';
      _log(LogLevel.error, _lastErrorMessage!);
      _emitState();
      return false;
    }
  }

  @override
  Future<void> disconnect({bool manual = true}) async {
    if (_disposed) return;
    _manualDisconnectInProgress = manual;
    final target = _connectedDevice ?? _pendingDevice;

    try {
      await _safePluginDisconnect();
      _connectedDevice = null;
      _pendingDevice = null;
      _status = _isEnabled
          ? BluetoothConnectionStatus.disconnected
          : BluetoothConnectionStatus.bluetoothDisabled;
      _lastErrorMessage = null;

      _log(
        manual ? LogLevel.info : LogLevel.error,
        target != null
            ? '${manual ? "Disconnected" : "Unexpected disconnect"} from ${target.displayName} (${target.address}).'
            : 'Bluetooth SPP session closed.',
      );
      _emitState();
    } catch (error) {
      _lastErrorMessage = 'Error during disconnect: $error';
      _log(LogLevel.error, _lastErrorMessage!);
      _emitState();
    } finally {
      _manualDisconnectInProgress = false;
    }
  }

  Future<void> _safePluginDisconnect() async {
    try {
      await _bluetooth.disconnect();
    } catch (_) {
      // Best-effort cleanup if socket already closed.
    }
  }

  @override
  Future<bool> writeCommand(String singleChar) async {
    if (_disposed || !_status.isConnected || !_isEnabled) {
      return false;
    }
    if (singleChar.length != 1) {
      return false;
    }
    try {
      final sent = await _bluetooth
          .sendString(singleChar)
          .timeout(const Duration(seconds: 3));
      return sent;
    } catch (error) {
      _lastErrorMessage = 'Command write error: $error';
      return false;
    }
  }

  @override
  Future<void> handleLifecycleState(AppLifecycleState state) async {
    if (_disposed) return;
    if (state == AppLifecycleState.resumed && _initialized) {
      try {
        final enabledNow = await _bluetooth.isBluetoothEnabled();
        if (enabledNow != _isEnabled) {
          _isEnabled = enabledNow;
          if (!enabledNow) {
            _connectedDevice = null;
            _pendingDevice = null;
            _status = BluetoothConnectionStatus.bluetoothDisabled;
            _log(
              LogLevel.warning,
              'Bluetooth was turned OFF while app was paused.',
            );
          } else if (_status == BluetoothConnectionStatus.bluetoothDisabled) {
            _status = BluetoothConnectionStatus.disconnected;
            _log(
              LogLevel.info,
              'Bluetooth adapter is ON after app resume.',
            );
          }
          _emitState();
        }
      } catch (_) {
        // Ignore transient resume probe errors.
      }
    } else if (state == AppLifecycleState.detached) {
      await disconnect(manual: true);
    }
  }

  void _emitState() {
    if (!_disposed && !_stateStreamController.isClosed) {
      _stateStreamController.add(null);
    }
  }

  void _log(LogLevel level, String message) {
    if (!_disposed) {
      _logService.addLog(level, message, _logSource);
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _safePluginDisconnect();
    await _adapterStateSub?.cancel();
    await _connectionStateSub?.cancel();
    await _stateStreamController.close();
    if (_ownsLogService) {
      _logService.dispose();
    }
  }
}
