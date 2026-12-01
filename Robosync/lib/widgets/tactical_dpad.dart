import 'package:flutter/material.dart';
import '../core/theme/hud_theme.dart';
import '../data/models/drive_command.dart';

/// Four-way gaming directional control pad (Forward F, Backward B, Left L, Right R)
/// with customizable labels, size scaling, configurable spacing, and conflict guard.
class TacticalDpad extends StatelessWidget {
  const TacticalDpad({
    super.key,
    required this.preset,
    required this.forwardLabel,
    required this.backwardLabel,
    required this.leftLabel,
    required this.rightLabel,
    required this.activeDirection,
    required this.onDirectionPressed,
    required this.onDirectionReleased,
    this.sizeScale = 1.0,
    this.spacing = 8.0,
    this.isLocked = false,
  });

  final HudThemePreset preset;
  final String forwardLabel;
  final String backwardLabel;
  final String leftLabel;
  final String rightLabel;
  final DriveDirection? activeDirection;
  final ValueChanged<DriveDirection> onDirectionPressed;
  final VoidCallback onDirectionReleased;
  final double sizeScale;
  final double spacing;
  final bool isLocked;

  @override
  Widget build(BuildContext context) {
    final palette = HudPalette.of(context, preset);

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 176 || constraints.maxWidth < 210;
        final gap = compact ? spacing.clamp(3.0, 8.0) : spacing.clamp(4.0, 14.0);
        final maxAvailableBtnH = constraints.maxHeight.isFinite
            ? ((constraints.maxHeight - (gap * 2)) / 3).clamp(30.0, 58.0)
            : 54.0;
        final baseBtnH = compact ? 38.0 : 46.0;
        final btnHeight = (baseBtnH * sizeScale).clamp(30.0, maxAvailableBtnH);
        final maxCenterW = constraints.maxWidth.isFinite
            ? (constraints.maxWidth - gap).clamp(80.0, 180.0)
            : 160.0;
        final centerBtnWidth =
            ((compact ? 104.0 : 122.0) * sizeScale).clamp(80.0, maxCenterW);

        bool canActivate(DriveDirection dir) =>
            !isLocked && (activeDirection == null || activeDirection == dir);

        return AnimatedOpacity(
          duration: const Duration(milliseconds: 140),
          opacity: isLocked ? 0.45 : 1.0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top Row: Forward (F)
              SizedBox(
                width: centerBtnWidth,
                height: btnHeight,
                child: _TacticalDirectionButton(
                  palette: palette,
                  label: forwardLabel,
                  keyCode: DriveDirection.forward.keyCode,
                  icon: Icons.keyboard_double_arrow_up_rounded,
                  isPressed: activeDirection == DriveDirection.forward,
                  canPress: canActivate(DriveDirection.forward),
                  onPressStart: () =>
                      onDirectionPressed(DriveDirection.forward),
                  onPressEnd: onDirectionReleased,
                ),
              ),
              SizedBox(height: gap),
              // Middle Row: Left (L) + Right (R)
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: btnHeight,
                      child: _TacticalDirectionButton(
                        palette: palette,
                        label: leftLabel,
                        keyCode: DriveDirection.left.keyCode,
                        icon: Icons.keyboard_double_arrow_left_rounded,
                        isPressed: activeDirection == DriveDirection.left,
                        canPress: canActivate(DriveDirection.left),
                        onPressStart: () =>
                            onDirectionPressed(DriveDirection.left),
                        onPressEnd: onDirectionReleased,
                      ),
                    ),
                  ),
                  SizedBox(width: gap),
                  Expanded(
                    child: SizedBox(
                      height: btnHeight,
                      child: _TacticalDirectionButton(
                        palette: palette,
                        label: rightLabel,
                        keyCode: DriveDirection.right.keyCode,
                        icon: Icons.keyboard_double_arrow_right_rounded,
                        isPressed: activeDirection == DriveDirection.right,
                        canPress: canActivate(DriveDirection.right),
                        onPressStart: () =>
                            onDirectionPressed(DriveDirection.right),
                        onPressEnd: onDirectionReleased,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: gap),
              // Bottom Row: Backward (B)
              SizedBox(
                width: centerBtnWidth,
                height: btnHeight,
                child: _TacticalDirectionButton(
                  palette: palette,
                  label: backwardLabel,
                  keyCode: DriveDirection.backward.keyCode,
                  icon: Icons.keyboard_double_arrow_down_rounded,
                  isPressed: activeDirection == DriveDirection.backward,
                  canPress: canActivate(DriveDirection.backward),
                  onPressStart: () =>
                      onDirectionPressed(DriveDirection.backward),
                  onPressEnd: onDirectionReleased,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TacticalDirectionButton extends StatefulWidget {
  const _TacticalDirectionButton({
    required this.palette,
    required this.label,
    required this.keyCode,
    required this.icon,
    required this.isPressed,
    required this.canPress,
    required this.onPressStart,
    required this.onPressEnd,
  });

  final HudPalette palette;
  final String label;
  final String keyCode;
  final IconData icon;
  final bool isPressed;
  final bool canPress;
  final VoidCallback onPressStart;
  final VoidCallback onPressEnd;

  @override
  State<_TacticalDirectionButton> createState() =>
      _TacticalDirectionButtonState();
}

class _TacticalDirectionButtonState extends State<_TacticalDirectionButton> {
  bool _localDown = false;

  bool get _engaged => _localDown || widget.isPressed;

  void _down() {
    if (!widget.canPress) {
      widget.onPressStart();
      return;
    }
    if (!_localDown) {
      setState(() => _localDown = true);
      widget.onPressStart();
    }
  }

  void _up() {
    if (_localDown) {
      setState(() => _localDown = false);
      widget.onPressEnd();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final primary = palette.primary;
    final secondary = palette.secondary;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _down(),
      onTapUp: (_) => _up(),
      onTapCancel: _up,
      child: AnimatedScale(
        scale: _engaged ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: _engaged
                  ? [
                      primary.withValues(alpha: palette.isDark ? 0.42 : 0.85),
                      secondary.withValues(
                        alpha: palette.isDark ? 0.55 : 0.92,
                      ),
                    ]
                  : [
                      palette.backgroundMid.withValues(alpha: 0.92),
                      palette.backgroundDeep.withValues(alpha: 0.95),
                    ],
            ),
            border: Border.all(
              color: _engaged ? primary : primary.withValues(alpha: 0.38),
              width: _engaged ? 2.0 : 1.2,
            ),
            boxShadow: _engaged
                ? [
                    BoxShadow(
                      color: primary.withValues(alpha: 0.45),
                      blurRadius: 16,
                      spreadRadius: 1,
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: palette.isDark ? 0.4 : 0.08,
                      ),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                widget.icon,
                size: 16,
                color: _engaged ? Colors.white : primary,
              ),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  widget.label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: HudTheme.telemetryStyle(
                    fontSize: 10.5,
                    color: _engaged ? Colors.white : palette.textPrimary,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                widget.keyCode,
                style: HudTheme.telemetryStyle(
                  fontSize: 9,
                  color: _engaged
                      ? Colors.white.withValues(alpha: 0.9)
                      : primary.withValues(alpha: 0.75),
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
