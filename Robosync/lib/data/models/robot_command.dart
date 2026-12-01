import 'drive_command.dart';

/// Strict single-character command protocol supported by the Arduino firmware.
/// No newlines, JSON, speed values, or extra characters are ever appended.
enum RobotCommand {
  forward('F', 'Forward'),
  backward('B', 'Backward'),
  left('L', 'Left'),
  right('R', 'Right'),
  stop('S', 'Stop'),
  autoMode('A', 'Auto Mode'),
  manualMode('M', 'Manual Mode');

  const RobotCommand(this.wireChar, this.description);

  final String wireChar;
  final String description;

  static RobotCommand? fromDirection(DriveDirection direction) {
    return switch (direction) {
      DriveDirection.forward => RobotCommand.forward,
      DriveDirection.backward => RobotCommand.backward,
      DriveDirection.left => RobotCommand.left,
      DriveDirection.right => RobotCommand.right,
      DriveDirection.stop => RobotCommand.stop,
      DriveDirection.neutral => null,
    };
  }
}
