import '../data/models/drive_command.dart';
import '../data/models/robot_mode.dart';

/// Immutable snapshot of all centralized Phase 4 controller state fields,
/// kept completely independent from UI widgets and Bluetooth transmission.
class ControllerState {
  const ControllerState({
    required this.selectedMode,
    required this.joystickX,
    required this.joystickY,
    required this.joystickDisplacement,
    required this.joystickDirection,
    required this.activeDirectionalInput,
    required this.stopActive,
    required this.sensitivity,
    required this.neutralZone,
  });

  final RobotMode selectedMode;
  final double joystickX;
  final double joystickY;
  final double joystickDisplacement;
  final DriveDirection joystickDirection;
  final DriveDirection? activeDirectionalInput;
  final bool stopActive;
  final double sensitivity;
  final double neutralZone;

  bool get isManualMode => selectedMode == RobotMode.manual;
  bool get isAutoMode => selectedMode == RobotMode.auto;
  bool get isJoystickNeutral => joystickDirection == DriveDirection.neutral;
  bool get isIdle =>
      !stopActive && activeDirectionalInput == null && isJoystickNeutral;
}
