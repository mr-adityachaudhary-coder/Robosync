import 'dart:async';
import '../models/log_entry.dart';
import '../models/robot_command.dart';
import 'bluetooth_service.dart';
import 'log_service.dart';

/// Dedicated command transmission service for the HC-05 -> Arduino protocol.
///
/// Injects [LogService] to record exact queued, sent, and failed single-character
/// commands (`F`, `B`, `L`, `R`, `S`, `A`, `M`) with timestamps.
class RobotCommandService {
  RobotCommandService({
    required RoboSyncBluetoothService bluetoothService,
    LogService? logService,
  })  : _bluetoothService = bluetoothService,
        _logService = logService ?? LogService(),
        _ownsLogService = logService == null;

  static const String _logSource = 'Commands';

  final RoboSyncBluetoothService _bluetoothService;
  final LogService _logService;
  final bool _ownsLogService;

  bool _isSending = false;
  bool _disposed = false;
  RobotCommand? _inFlightCommand;
  RobotCommand? _queuedCommand;
  bool _queuedForce = false;
  RobotCommand? _lastSentCommand;
  Completer<bool>? _queuedCompleter;

  RobotCommand? get lastSentCommand => _lastSentCommand;
  bool get isConnected =>
      _bluetoothService.status.isConnected &&
      _bluetoothService.isBluetoothEnabled;

  /// Clears tracked command history and drops any pending command on disconnect.
  void resetSession() {
    _lastSentCommand = null;
    _queuedCommand = null;
    _queuedForce = false;
    if (_queuedCompleter != null && !_queuedCompleter!.isCompleted) {
      _queuedCompleter!.complete(false);
    }
    _queuedCompleter = null;
  }

  /// Queues and sends a single-character [command] to the connected HC-05.
  /// Returns `true` only if the Bluetooth SPP write actually succeeded.
  Future<bool> sendCommand(
    RobotCommand command, {
    bool force = false,
  }) async {
    if (_disposed) return false;

    if (!isConnected) {
      _logService.addLog(
        LogLevel.warning,
        'Blocked "${command.wireChar}" (${command.description}): HC-05 not connected',
        _logSource,
      );
      return false;
    }

    final effectiveLatest =
        _queuedCommand ?? _inFlightCommand ?? _lastSentCommand;
    if (!force && effectiveLatest == command) {
      return true;
    }

    if (_queuedCommand == RobotCommand.stop &&
        command != RobotCommand.stop &&
        !force) {
      return false;
    }

    _logService.addLog(
      LogLevel.info,
      'Queued "${command.wireChar}" (${command.description})',
      _logSource,
    );

    if (!_isSending) {
      return _executeSingleWrite(command);
    }

    if (_queuedCompleter != null && !_queuedCompleter!.isCompleted) {
      _queuedCompleter!.complete(false);
    }
    final completer = Completer<bool>();
    _queuedCommand = command;
    _queuedForce = force;
    _queuedCompleter = completer;
    return completer.future;
  }

  Future<bool> _executeSingleWrite(RobotCommand command) async {
    _isSending = true;
    _inFlightCommand = command;
    bool firstResult = false;

    try {
      firstResult = await _writeNow(command);

      while (!_disposed && _queuedCommand != null) {
        final next = _queuedCommand!;
        final nextForce = _queuedForce;
        final nextCompleter = _queuedCompleter;
        _queuedCommand = null;
        _queuedForce = false;
        _queuedCompleter = null;

        if (!isConnected) {
          _logService.addLog(
            LogLevel.warning,
            'Dropped queued "${next.wireChar}" (${next.description}): connection lost',
            _logSource,
          );
          if (nextCompleter != null && !nextCompleter.isCompleted) {
            nextCompleter.complete(false);
          }
          continue;
        }

        if (!nextForce && _lastSentCommand == next) {
          if (nextCompleter != null && !nextCompleter.isCompleted) {
            nextCompleter.complete(true);
          }
          continue;
        }

        _inFlightCommand = next;
        final ok = await _writeNow(next);
        if (nextCompleter != null && !nextCompleter.isCompleted) {
          nextCompleter.complete(ok);
        }
      }
    } finally {
      _inFlightCommand = null;
      _isSending = false;
    }

    return firstResult;
  }

  Future<bool> _writeNow(RobotCommand command) async {
    if (!isConnected) {
      _logService.addLog(
        LogLevel.error,
        'Write failed for "${command.wireChar}" (${command.description}): Bluetooth disconnected',
        _logSource,
      );
      return false;
    }

    try {
      final ok = await _bluetoothService.writeCommand(command.wireChar);
      if (ok) {
        _lastSentCommand = command;
        _logService.addLog(
          LogLevel.info,
          'Sent "${command.wireChar}" (${command.description}) successfully',
          _logSource,
        );
        return true;
      }

      _logService.addLog(
        LogLevel.error,
        'Write failed for "${command.wireChar}" (${command.description}): SPP write returned false',
        _logSource,
      );
      return false;
    } catch (error) {
      _logService.addLog(
        LogLevel.error,
        'Write failed for "${command.wireChar}" (${command.description}): $error',
        _logSource,
      );
      return false;
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    resetSession();
    if (_ownsLogService) {
      _logService.dispose();
    }
  }
}
