import 'package:flutter/material.dart';
import '../core/theme/hud_theme.dart';
import '../data/models/robot_mode.dart';

/// Dual tactical mode buttons for AUTO and MANUAL selection.
class ModeSelector extends StatelessWidget {
  const ModeSelector({
    super.key,
    required this.preset,
    required this.currentMode,
    required this.onModeSelected,
  });

  final HudThemePreset preset;
  final RobotMode currentMode;
  final ValueChanged<RobotMode> onModeSelected;

  @override
  Widget build(BuildContext context) {
    final palette = HudPalette.of(context, preset);
    return Row(
      children: [
        Expanded(
          child: _ModeButton(
            palette: palette,
            mode: RobotMode.auto,
            icon: Icons.auto_awesome_rounded,
            active: currentMode == RobotMode.auto,
            activeColor: palette.success,
            onTap: () => onModeSelected(RobotMode.auto),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _ModeButton(
            palette: palette,
            mode: RobotMode.manual,
            icon: Icons.sports_esports_rounded,
            active: currentMode == RobotMode.manual,
            activeColor: palette.primary,
            onTap: () => onModeSelected(RobotMode.manual),
          ),
        ),
      ],
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.palette,
    required this.mode,
    required this.icon,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  final HudPalette palette;
  final RobotMode mode;
  final IconData icon;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          color: active
              ? activeColor.withValues(alpha: 0.22)
              : palette.backgroundDeep.withValues(alpha: 0.72),
          border: Border.all(
            color: active ? activeColor : activeColor.withValues(alpha: 0.30),
            width: active ? 1.8 : 1.0,
          ),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: activeColor.withValues(alpha: 0.35),
                    blurRadius: 12,
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: active ? activeColor : palette.textMuted,
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                mode.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: HudTheme.telemetryStyle(
                  fontSize: 11.5,
                  color: active ? palette.textPrimary : palette.textMuted,
                  letterSpacing: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
