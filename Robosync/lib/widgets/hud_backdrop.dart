import 'package:flutter/material.dart';
import '../core/theme/hud_theme.dart';

/// Futuristic racing-HUD background adapting cleanly to Dark and Light themes.
class HudBackdrop extends StatelessWidget {
  const HudBackdrop({
    super.key,
    required this.preset,
    required this.child,
  });

  final HudThemePreset preset;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = HudPalette.of(context, preset);

    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0.0, -0.35),
              radius: 1.25,
              colors: [
                palette.backgroundMid,
                palette.backgroundDeep,
              ],
            ),
          ),
        ),
        IgnorePointer(
          child: CustomPaint(
            painter: _HudGridPainter(
              primary: palette.primary,
              secondary: palette.secondary,
              gridAlpha: palette.isDark ? 0.045 : 0.075,
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _HudGridPainter extends CustomPainter {
  const _HudGridPainter({
    required this.primary,
    required this.secondary,
    required this.gridAlpha,
  });

  final Color primary;
  final Color secondary;
  final double gridAlpha;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = primary.withValues(alpha: gridAlpha)
      ..strokeWidth = 1;

    const spacing = 36.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final horizonPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          secondary.withValues(alpha: 0.25),
          primary.withValues(alpha: 0.45),
          secondary.withValues(alpha: 0.25),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, 2))
      ..strokeWidth = 1.5;
    canvas.drawLine(
      const Offset(0, 1),
      Offset(size.width, 1),
      horizonPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _HudGridPainter oldDelegate) {
    return oldDelegate.primary != primary ||
        oldDelegate.secondary != secondary ||
        oldDelegate.gridAlpha != gridAlpha;
  }
}
