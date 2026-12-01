import 'dart:math' as math;

/// Logical drive inputs triggered by the Cockpit UI.
enum DriveDirection {
  neutral('NEUTRAL', 'IDLE', 'N'),
  forward('FORWARD', 'FWD', 'F'),
  backward('BACKWARD', 'REV', 'B'),
  left('LEFT', 'LEFT', 'L'),
  right('RIGHT', 'RIGHT', 'R'),
  stop('STOP', 'STOP', 'S');

  const DriveDirection(this.label, this.shortCode, this.keyCode);

  final String label;
  final String shortCode;
  final String keyCode;
}

/// Normalized 2D vector emitted by the virtual joystick (-1.0 to 1.0 per axis).
class JoystickVector {
  const JoystickVector({
    required this.dx,
    required this.dy,
  });

  static const JoystickVector zero = JoystickVector(dx: 0, dy: 0);

  /// Horizontal offset: -1.0 (left) to +1.0 (right).
  final double dx;

  /// Vertical offset: -1.0 (up/forward) to +1.0 (down/backward).
  final double dy;

  double get magnitude => math.min(1.0, math.sqrt(dx * dx + dy * dy));

  bool isNeutralFor(double neutralZone) => magnitude < neutralZone;

  bool get isNeutral => isNeutralFor(0.15);

  /// Normalized displacement beyond the neutral zone (0.0 to 1.0).
  double displacementFor(double neutralZone) {
    final mag = magnitude;
    if (mag <= neutralZone) return 0.0;
    final span = (1.0 - neutralZone).clamp(0.05, 1.0);
    return ((mag - neutralZone) / span).clamp(0.0, 1.0);
  }

  /// Maps the current vector to the dominant cardinal direction using [neutralZone].
  DriveDirection directionFor(double neutralZone) {
    if (isNeutralFor(neutralZone)) return DriveDirection.neutral;
    if (dy.abs() >= dx.abs()) {
      return dy < 0 ? DriveDirection.forward : DriveDirection.backward;
    }
    return dx < 0 ? DriveDirection.left : DriveDirection.right;
  }

  DriveDirection get dominantDirection => directionFor(0.15);
}
