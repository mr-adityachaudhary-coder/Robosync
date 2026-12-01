import 'dart:async';
import 'dart:collection';
import 'package:flutter/foundation.dart';
import '../models/log_entry.dart';

/// Centralized diagnostic log service shared across Bluetooth, Command,
/// Controller, and Settings layers.
class LogService {
  LogService({this.maxEntries = 300});

  final int maxEntries;

  final ValueNotifier<List<LogEntry>> entriesNotifier =
      ValueNotifier<List<LogEntry>>(<LogEntry>[]);
  final StreamController<LogEntry> _logStreamController =
      StreamController<LogEntry>.broadcast();

  final List<LogEntry> _entries = <LogEntry>[];
  int _nextId = 1;
  bool _disposed = false;

  UnmodifiableListView<LogEntry> get entries => UnmodifiableListView(_entries);
  Stream<LogEntry> get stream => _logStreamController.stream;

  /// Records a real diagnostic event with [level], [message], and [source].
  void addLog(LogLevel level, String message, String source) {
    if (_disposed) return;

    final entry = LogEntry(
      id: _nextId++,
      timestamp: DateTime.now(),
      level: level,
      message: message,
      source: source,
    );

    _entries.add(entry);
    if (_entries.length > maxEntries) {
      _entries.removeRange(0, _entries.length - maxEntries);
    }

    entriesNotifier.value = List<LogEntry>.unmodifiable(_entries);
    if (!_logStreamController.isClosed) {
      _logStreamController.add(entry);
    }
  }

  /// Clears all logged entries from memory and notifies listeners.
  void clearLogs() {
    if (_disposed) return;
    _entries.clear();
    entriesNotifier.value = const <LogEntry>[];
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    entriesNotifier.dispose();
    _logStreamController.close();
  }
}
