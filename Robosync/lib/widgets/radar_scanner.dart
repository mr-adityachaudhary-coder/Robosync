import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/hud_theme.dart';

/// Animated radar sweep widget for the Cockpit center telemetry panel.
/// Intentionally renders NO fake obstacle blips or simulated sensor readings
/// in Phase 1.
class RadarScanner extends StatefulWidget {
  const RadarScanner({
    super.key,
    required this.preset,
    required this.isAutoMode,
    required this.isEmergencyStopped,
  });

  final HudThemePreset preset;
  final bool isAutoMode;
  final bool isEmergencyStopped;

  @override
  State<RadarScanner> createState() => _RadarScannerState();
}

class _RadarScannerState extends State<RadarScanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweepController;

  @override
  void initState() {
    super.initState();
    _sweepController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat();
  }

  @override
  void dispose() {
    _sweepController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = HudPalette.of(context, widget.preset);
    final activeColor = widget.isEmergencyStopped
        ? palette.danger
        : widget.isAutoMode
            ? palette.success
            : palette.primary;

    return LayoutBuilder(
      builder: (context, constraints) {
        const labelReserve = 24.0;
        final availableHeight =
            (constraints.maxHeight - labelReserve).clamp(64.0, 190.0);
        final side = math.min(constraints.maxWidth, availableHeight);
        final diameter = side.clamp(64.0, 190.0);

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: diameter,
              height: diameter,
              child: AnimatedBuilder(
                animation: _sweepController,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _RadarPainter(
                      sweepProgress: _sweepController.value,
                      accent: activeColor,
                      isDark: palette.isDark,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 6),
            Text(
              widget.isEmergencyStopped
                  ? 'STOP (S) ACTIVE • NO SENSOR FEED'
                  : 'RADAR STANDBY • NO SENSOR FEED',
              textAlign: TextAlign.center,
              style: HudTheme.telemetryStyle(
                fontSize: 9.5,
                color: activeColor.withValues(alpha: 0.85),
                letterSpacing: 1.2,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _RadarPainter extends CustomPainter {
  const _RadarPainter({
    required this.sweepProgress,
    required this.accent,
    required this.isDark,
  });

  final double sweepProgress;
  final Color accent;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 3;

    // Dark or frosted-slate radar backing
    final bgPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          accent.withValues(alpha: 0.10),
          isDark
              ? Colors.black.withValues(alpha: 0.65)
              : const Color(0xFFD6E3F3),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, bgPaint);

    // Rotating sweep wedge
    final angle = sweepProgress * 2 * math.pi;
    final sweepPaint = Paint()
      ..shader = SweepGradient(
        startAngle: 0.0,
        endAngle: math.pi * 0.55,
        transform: GradientRotation(angle),
        colors: [
          Colors.transparent,
          accent.withValues(alpha: 0.04),
          accent.withValues(alpha: 0.36),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, sweepPaint);

    // Leading sweep ray
    final leadAngle = angle + math.pi * 0.55;
    final rayEnd = Offset(
      center.dx + math.cos(leadAngle) * radius,
      center.dy + math.sin(leadAngle) * radius,
    );
    canvas.drawLine(
      center,
      rayEnd,
      Paint()
        ..color = accent.withValues(alpha: 0.9)
        ..strokeWidth = 1.6,
    );

    // Concentric distance rings (no fake target blips)
    final ringPaint = Paint()
      ..color = accent.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    for (final factor in const [0.33, 0.66, 1.0]) {
      canvas.drawCircle(center, radius * factor, ringPaint);
    }

    // Crosshairs
    final crossPaint = Paint()
      ..color = accent.withValues(alpha: 0.18)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(center.dx - radius, center.dy),
      Offset(center.dx + radius, center.dy),
      crossPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - radius),
      Offset(center.dx, center.dy + radius),
      crossPaint,
    );

    // Center emitter dot
    canvas.drawCircle(
      center,
      3.5,
      Paint()..color = accent,
    );
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) {
    return oldDelegate.sweepProgress != sweepProgress ||
        oldDelegate.accent != accent ||
        oldDelegate.isDark != isDark;
  }
}
