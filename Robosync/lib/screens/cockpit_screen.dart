import 'package:flutter/material.dart';
import '../core/theme/hud_theme.dart';
import '../data/models/drive_command.dart';
import '../data/models/robot_mode.dart';
import '../data/models/robot_settings.dart';
import '../state/robosync_controller.dart';
import '../widgets/emergency_stop_button.dart';
import '../widgets/glass_hud_panel.dart';
import '../widgets/mode_selector.dart';
import '../widgets/radar_scanner.dart';
import '../widgets/tactical_dpad.dart';
import '../widgets/virtual_joystick.dart';

/// Home / Control Dashboard ("Cockpit") inspired by futuristic racing HUDs.
/// Supports local Phase 4 joystick, directional buttons, Auto/Manual mode locks,
/// Stop state reset, custom sizing/layout, and live Bluetooth status display.
class CockpitScreen extends StatelessWidget {
  const CockpitScreen({
    super.key,
    required this.controller,
  });

  final RoboSyncController controller;

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;

    return SafeArea(
      left: false,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isLandscape =
                constraints.maxWidth >= constraints.maxHeight ||
                    constraints.maxWidth >= 620;

            if (isLandscape) {
              final swapped =
                  settings.controllerLayout == ControllerButtonLayout.swapped;
              final joystickPanel = Expanded(
                flex: 32,
                child: _LeftJoystickPanel(controller: controller),
              );
              final telemetryPanel = Expanded(
                flex: 36,
                child: _CentreTelemetryPanel(controller: controller),
              );
              final buttonsPanel = Expanded(
                flex: 32,
                child: _RightControlsPanel(controller: controller),
              );

              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: swapped
                    ? [
                        buttonsPanel,
                        const SizedBox(width: 10),
                        telemetryPanel,
                        const SizedBox(width: 10),
                        joystickPanel,
                      ]
                    : [
                        joystickPanel,
                        const SizedBox(width: 10),
                        telemetryPanel,
                        const SizedBox(width: 10),
                        buttonsPanel,
                      ],
              );
            }

            // Portrait fallback: scrollable stack ensures zero overflow.
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 335,
                    child: _CentreTelemetryPanel(controller: controller),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 270,
                    child: _LeftJoystickPanel(controller: controller),
                  ),
                  const SizedBox(height: 10),
                  _RightControlsPanel(
                    controller: controller,
                    compactPortrait: true,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _LeftJoystickPanel extends StatelessWidget {
  const _LeftJoystickPanel({required this.controller});

  final RoboSyncController controller;

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    final preset = settings.themePreset;
    final palette = HudPalette.of(context, preset);
    final isBtConnected = controller.isBluetoothConnected;
    final manualEnabled = controller.isManualControlEnabled;
    final lockedByBt = !isBtConnected;
    final lockedByAuto = isBtConnected && !manualEnabled;
    final lockedByDpad = controller.isJoystickLockedByDpad;
    final isLocked = lockedByBt || lockedByAuto || lockedByDpad;

    return GlassHudPanel(
      preset: preset,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'VECTOR STICK',
                style: HudTheme.hudLabelStyle(
                  fontSize: 10,
                  color: palette.primary,
                ),
              ),
              Text(
                lockedByBt
                    ? 'NO BT LINK'
                    : lockedByAuto
                        ? 'AUTO LOCKED'
                        : 'SENS ${settings.joystickSensitivity.toStringAsFixed(1)}x',
                style: HudTheme.telemetryStyle(
                  fontSize: 9.5,
                  color: lockedByBt
                      ? palette.warning
                      : lockedByAuto
                          ? palette.success
                          : palette.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Expanded(
            child: IgnorePointer(
              ignoring: lockedByBt || lockedByAuto,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 180),
                opacity: (lockedByBt || lockedByAuto) ? 0.36 : 1.0,
                child: Center(
                  child: VirtualJoystick(
                    preset: preset,
                    sensitivity: settings.joystickSensitivity,
                    neutralZone: settings.joystickNeutralZone,
                    sizeScale: settings.joystickSize.scale,
                    externalVector: controller.joystickVector,
                    isLocked: isLocked,
                    lockLabel: lockedByBt
                        ? 'NOT CONNECTED'
                        : lockedByAuto
                            ? 'LOCKED • AUTO MODE'
                            : 'LOCKED • D-PAD ACTIVE',
                    onVectorChanged: controller.updateJoystick,
                    onReleased: controller.resetJoystick,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CentreTelemetryPanel extends StatelessWidget {
  const _CentreTelemetryPanel({required this.controller});

  final RoboSyncController controller;

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    final preset = settings.themePreset;
    final palette = HudPalette.of(context, preset);
    final isBtConnected = controller.isBluetoothConnected;
    final isAuto = controller.mode == RobotMode.auto;
    final isStopped = controller.emergencyStopLatched;

    final statusColor = isStopped
        ? palette.danger
        : isAuto
            ? palette.success
            : palette.primary;

    final btColor = isBtConnected ? palette.success : palette.warning;

    return GlassHudPanel(
      preset: preset,
      accentOverride: isStopped ? palette.danger : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final ultraCompact = constraints.maxHeight < 305;

          return Column(
            children: [
              // Branding & Active Mode Badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ROBOSYNC',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: HudTheme.telemetryStyle(
                            fontSize: ultraCompact ? 15 : 18,
                            color: palette.textPrimary,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 3.0,
                          ),
                        ),
                        Text(
                          settings.robotName.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: HudTheme.telemetryStyle(
                            fontSize: 10,
                            color: palette.primary,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: statusColor.withValues(alpha: 0.14),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.7),
                      ),
                    ),
                    child: Text(
                      isBtConnected
                          ? 'MODE: ${controller.mode.label}'
                          : 'NO BT LINK',
                      style: HudTheme.telemetryStyle(
                        fontSize: 10.5,
                        color: isBtConnected ? statusColor : btColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: ultraCompact ? 4 : 6),

              // Bluetooth Connection Indicator + Connect Action when Disconnected
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: btColor.withValues(alpha: 0.10),
                        border: Border.all(
                          color: btColor.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isBtConnected
                                ? Icons.bluetooth_connected_rounded
                                : Icons.bluetooth_disabled_rounded,
                            size: 13,
                            color: btColor,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              isBtConnected
                                  ? 'CONNECTED • ${controller.connectedDevice?.displayName ?? 'HC-05'}'
                                  : 'NOT CONNECTED',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: HudTheme.telemetryStyle(
                                fontSize: 9.5,
                                color: btColor,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!isBtConnected) ...[
                    const SizedBox(width: 6),
                    SizedBox(
                      height: 26,
                      child: OutlinedButton(
                        onPressed: () => controller.selectTab(HudTab.bluetooth),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          backgroundColor:
                              preset.primary.withValues(alpha: 0.12),
                          side: BorderSide(
                            color: preset.primary.withValues(alpha: 0.7),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(
                          'CONNECT BT',
                          style: HudTheme.telemetryStyle(
                            fontSize: 9.5,
                            color: preset.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              SizedBox(height: ultraCompact ? 4 : 6),

              // Active Input / Auto Mode / Stop Feedback Strip
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(9),
                  color: statusColor.withValues(alpha: 0.10),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.38),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: statusColor,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        controller.robotStatusLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: HudTheme.telemetryStyle(
                          fontSize: 10,
                          color: statusColor,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: ultraCompact ? 4 : 6),

              // Distance Placeholder ("-- cm" — no fake sensor values)
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: ultraCompact ? 4 : 6,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: palette.wellBackground,
                  border: Border.all(
                    color: palette.primary.withValues(alpha: 0.28),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'DISTANCE',
                          style: HudTheme.hudLabelStyle(
                            fontSize: 9.5,
                            color: palette.textMuted,
                          ),
                        ),
                        Text(
                          'SENSOR STANDBY',
                          style: HudTheme.telemetryStyle(
                            fontSize: 8.5,
                            color: palette.primary.withValues(alpha: 0.72),
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      controller.distancePlaceholder,
                      style: HudTheme.telemetryStyle(
                        fontSize: ultraCompact ? 20 : 25,
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2.0,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: ultraCompact ? 4 : 6),

              // Animated Radar (no fake sensor readings)
              Expanded(
                child: Center(
                  child: RadarScanner(
                    preset: preset,
                    isAutoMode: isAuto,
                    isEmergencyStopped: isStopped,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RightControlsPanel extends StatelessWidget {
  const _RightControlsPanel({
    required this.controller,
    this.compactPortrait = false,
  });

  final RoboSyncController controller;
  final bool compactPortrait;

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    final preset = settings.themePreset;
    final palette = HudPalette.of(context, preset);
    final isBtConnected = controller.isBluetoothConnected;
    final isManual = controller.isManualControlEnabled;
    final activeDir = controller.activeDirection;
    final activeIndicator = !isBtConnected
        ? 'NO BT'
        : controller.emergencyStopLatched
            ? 'STOP (S)'
            : !isManual
                ? 'AUTO (A)'
                : activeDir == DriveDirection.neutral
                    ? 'IDLE'
                    : '${activeDir.shortCode} (${activeDir.keyCode})';

    final dpadWidget = IgnorePointer(
      ignoring: !isManual,
      child: TacticalDpad(
        preset: preset,
        forwardLabel: settings.forwardLabel,
        backwardLabel: settings.backwardLabel,
        leftLabel: settings.leftLabel,
        rightLabel: settings.rightLabel,
        activeDirection: controller.pressedButtonDirection,
        sizeScale: settings.buttonSize.scale,
        spacing: settings.buttonSpacing,
        isLocked: !isManual || controller.isDpadLockedByJoystick,
        onDirectionPressed: controller.setDirectionalButtonPressed,
        onDirectionReleased: () => controller.setDirectionalButtonPressed(null),
      ),
    );

    final controlsColumn = Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'DRIVE MODE',
                  style: HudTheme.hudLabelStyle(
                    fontSize: 10,
                    color: palette.primary,
                  ),
                ),
                Text(
                  activeIndicator,
                  style: HudTheme.telemetryStyle(
                    fontSize: 9.5,
                    color: !isBtConnected
                        ? palette.warning
                        : controller.emergencyStopLatched
                            ? palette.danger
                            : isManual
                                ? palette.primary
                                : palette.success,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ModeSelector(
              preset: preset,
              currentMode: controller.mode,
              onModeSelected: controller.setMode,
            ),
          ],
        ),
        if (compactPortrait)
          const SizedBox(height: 12)
        else
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: dpadWidget,
              ),
            ),
          ),
        if (compactPortrait) ...[
          dpadWidget,
          const SizedBox(height: 12),
        ],
        EmergencyStopButton(
          label: '${settings.stopLabel} (S)',
          isLatched: isBtConnected && controller.emergencyStopLatched,
          pulseTriggerCount: controller.emergencyPulseCount,
          onPressed: controller.triggerEmergencyStop,
        ),
      ],
    );

    return GlassHudPanel(
      preset: preset,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: IgnorePointer(
        ignoring: !isBtConnected,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 180),
          opacity: isBtConnected ? 1.0 : 0.36,
          child: controlsColumn,
        ),
      ),
    );
  }
}
