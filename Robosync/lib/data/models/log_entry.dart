/// Severity levels for Developer Console entries.
enum LogLevel {
  info('INFO'),
  warning('WARNING'),
  error('ERROR');

  const LogLevel(this.label);

  final String label;
}

/// Immutable diagnostic log entry stored in [LogService].
class LogEntry {
  const LogEntry({
    required this.id,
    required this.timestamp,
    required this.level,
    required this.message,
    required this.source,
  });

  final int id;
  final DateTime timestamp;
  final LogLevel level;
  final String message;
  final String source;

  /// Formats timestamp cleanly as HH:mm:ss.SSS.
  String get formattedTime {
    final hh = timestamp.hour.toString().padLeft(2, '0');
    final mm = timestamp.minute.toString().padLeft(2, '0');
    final ss = timestamp.second.toString().padLeft(2, '0');
    final ms = timestamp.millisecond.toString().padLeft(3, '0');
    return '$hh:$mm:$ss.$ms';
  }
}
