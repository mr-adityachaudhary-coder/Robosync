import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/theme/hud_theme.dart';

/// Premium glassmorphism container with corner HUD brackets and optional
/// animated neon border sweep.
class GlassHudPanel extends StatefulWidget {
  const GlassHudPanel({
    super.key,
    required this.preset,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.borderRadius = 18,
    this.animateGlow = true,
    this.accentOverride,
  });

  final HudThemePreset preset;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final bool animateGlow;
  final Color? accentOverride;

  @override
  State<GlassHudPanel> createState() => _GlassHudPanelState();
}

class _GlassHudPanelState extends State<GlassHudPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glowController;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    if (widget.animateGlow) {
      _glowController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant GlassHudPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animateGlow && !_glowController.isAnimating) {
      _glowController.repeat();
    } else if (!widget.animateGlow && _glowController.isAnimating) {
      _glowController.stop();
    }
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = HudPalette.of(context, widget.preset);
    final accent = widget.accentOverride ?? palette.primary;
    final secondary = widget.accentOverride ?? palette.secondary;

    return AnimatedBuilder(
      animation: _glowController,
      builder: (context, child) {
        return CustomPaint(
          foregroundPainter: _AnimatedHudBorderPainter(
            progress: widget.animateGlow ? _glowController.value : 0.0,
            primary: accent,
            secondary: secondary,
            radius: widget.borderRadius,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                padding: widget.padding,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      palette.panelSurface,
                      palette.backgroundDeep.withValues(
                        alpha: palette.isDark ? 0.78 : 0.92,
                      ),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: palette.isDark ? 0.08 : 0.12),
                      blurRadius: 20,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: child,
              ),
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

class _AnimatedHudBorderPainter extends CustomPainter {
  const _AnimatedHudBorderPainter({
    required this.progress,
    required this.primary,
    required this.secondary,
    required this.radius,
  });

  final double progress;
  final Color primary;
  final Color secondary;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.75),
      Radius.circular(radius),
    );

    final angle = progress * 2 * math.pi;
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.35
      ..shader = SweepGradient(
        transform: GradientRotation(angle),
        colors: [
          primary.withValues(alpha: 0.16),
          primary.withValues(alpha: 0.85),
          secondary.withValues(alpha: 0.30),
          primary.withValues(alpha: 0.14),
        ],
        stops: const [0.0, 0.25, 0.55, 1.0],
      ).createShader(rect);

    canvas.drawRRect(rrect, borderPaint);

    // Draw crisp HUD corner brackets.
    final bracketPaint = Paint()
      ..color = primary.withValues(alpha: 0.9)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;

    const len = 12.0;
    const inset = 3.0;
    final left = inset;
    final top = inset;
    final right = size.width - inset;
    final bottom = size.height - inset;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(left, top + len)
        ..lineTo(left, top)
        ..lineTo(left + len, top),
      bracketPaint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(right - len, top)
        ..lineTo(right, top)
        ..lineTo(right, top + len),
      bracketPaint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(left, bottom - len)
        ..lineTo(left, bottom)
        ..lineTo(left + len, bottom),
      bracketPaint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(right - len, bottom)
        ..lineTo(right, bottom)
        ..lineTo(right, bottom - len),
      bracketPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _AnimatedHudBorderPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.primary != primary ||
        oldDelegate.secondary != secondary;
  }
}
