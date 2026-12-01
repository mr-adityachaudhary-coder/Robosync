/// Operating modes displayed in the ROBOSYNC cockpit.
/// Phase 1 updates local UI state only; Phase 2 will sync mode commands to Arduino.
enum RobotMode {
  manual(
    label: 'MANUAL',
    hudCode: 'MNL-CTRL',
    description: 'Direct pilot joystick & tactical pad input',
  ),
  auto(
    label: 'AUTO',
    hudCode: 'AUT-NAV',
    description: 'Autonomous navigation standby (Phase 1 UI)',
  );

  const RobotMode({
    required this.label,
    required this.hudCode,
    required this.description,
  });

  final String label;
  final String hudCode;
  final String description;
}
