import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/hud_theme.dart';
import '../data/models/drive_command.dart';

/// Futuristic circular virtual joystick with 4 directional rim indicators,
/// animated spring-return movement, configurable neutral zone, and size scaling.
class VirtualJoystick extends StatefulWidget {
  const VirtualJoystick({
    super.key,
    required this.preset,
    required this.sensitivity,
    required this.onVectorChanged,
    required this.onReleased,
    this.externalVector = JoystickVector.zero,
    this.neutralZone = 0.15,
    this.sizeScale = 1.0,
    this.isLocked = false,
    this.lockLabel = 'LOCKED • D-PAD ACTIVE',
  });

  final HudThemePreset preset;
  final double sensitivity;
  final ValueChanged<JoystickVector> onVectorChanged;
  final VoidCallback onReleased;
  final JoystickVector externalVector;
  final double neutralZone;
  final double sizeScale;
  final bool isLocked;
  final String lockLabel;

  @override
  State<VirtualJoystick> createState() => _VirtualJoystickState();
}

class _VirtualJoystickState extends State<VirtualJoystick>
    with SingleTickerProviderStateMixin {
  late final AnimationController _returnController;
  Animation<Offset>? _returnAnimation;

  /// Normalized thumb offset inside the unit circle (-1..1).
  Offset _thumbOffset = Offset.zero;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _returnController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addListener(() {
        if (_returnAnimation != null) {
          setState(() {
            _thumbOffset = _returnAnimation!.value;
          });
        }
      });
  }

  @override
  void didUpdateWidget(covariant VirtualJoystick oldWidget) {
    super.didUpdateWidget(oldWidget);
    // If an external reset (e.g. Stop or Auto mode) zeroes the vector, animate back.
    if (!_isDragging &&
        widget.externalVector.isNeutralFor(widget.neutralZone) &&
        _thumbOffset.distance > 0.02 &&
        !_returnController.isAnimating) {
      _animateToCenter();
    }
  }

  @override
  void dispose() {
    _returnController.dispose();
    super.dispose();
  }

  void _updateFromLocalPosition(Offset localPosition, double diameter) {
    final center = Offset(diameter / 2, diameter / 2);
    final maxTravel = (diameter * 0.34).clamp(24.0, 120.0);
    final delta = localPosition - center;
    final distance = delta.distance;

    // Restrict handle strictly within circular boundary.
    final clampedDelta =
        distance > maxTravel ? (delta / distance) * maxTravel : delta;
    final normalized = Offset(
      (clampedDelta.dx / maxTravel).clamp(-1.0, 1.0),
      (clampedDelta.dy / maxTravel).clamp(-1.0, 1.0),
    );

    if (_returnController.isAnimating) {
      _returnController.stop();
    }

    setState(() {
      _thumbOffset = normalized;
    });

    widget.onVectorChanged(
      JoystickVector(dx: normalized.dx, dy: normalized.dy),
    );
  }

  void _animateToCenter() {
    _returnAnimation = Tween<Offset>(
      begin: _thumbOffset,
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _returnController,
        curve: Curves.easeOutBack,
      ),
    );
    _returnController.forward(from: 0);
  }

  void _handleRelease() {
    _isDragging = false;
    _animateToCenter();
    widget.onReleased();
  }

  @override
  Widget build(BuildContext context) {
    final palette = HudPalette.of(context, widget.preset);
    final primary = palette.primary;
    final secondary = palette.secondary;
    final vector = JoystickVector(dx: _thumbOffset.dx, dy: _thumbOffset.dy);
    final direction = vector.directionFor(widget.neutralZone);
    final isNeutral = vector.isNeutralFor(widget.neutralZone);
    final dispPct = (vector.displacementFor(widget.neutralZone) * 100).round();

    return LayoutBuilder(
      builder: (context, constraints) {
        const footerReserve = 36.0;
        final availableHeight =
            (constraints.maxHeight - footerReserve).clamp(84.0, 280.0);
        final maxAllowed = math.min(constraints.maxWidth, availableHeight);
        final baseDiameter = maxAllowed.clamp(84.0, 230.0);
        final diameter =
            (baseDiameter * widget.sizeScale).clamp(84.0, maxAllowed);
        final maxTravel = diameter * 0.31;
        final knobSize = (diameter * 0.30).clamp(34.0, 76.0);

        return Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: diameter,
              height: diameter,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanStart: (details) {
                  if (widget.isLocked) {
                    widget.onVectorChanged(JoystickVector.zero);
                    return;
                  }
                  _isDragging = true;
                  _updateFromLocalPosition(details.localPosition, diameter);
                },
                onPanUpdate: (details) {
                  if (widget.isLocked) return;
                  _updateFromLocalPosition(details.localPosition, diameter);
                },
                onPanEnd: (_) {
                  if (_isDragging) _handleRelease();
                },
                onPanCancel: () {
                  if (_isDragging) _handleRelease();
                },
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Outer circular dial, crosshairs & neutral zone reticle.
                    CustomPaint(
                      size: Size.square(diameter),
                      painter: _JoystickBasePainter(
                        primary: primary,
                        secondary: secondary,
                        isDark: palette.isDark,
                        isNeutral: isNeutral,
                        neutralZone: widget.neutralZone,
                        thumbNormalized: _thumbOffset,
                      ),
                    ),

                    // 4 Directional Rim Indicators
                    Positioned(
                      top: 6,
                      child: _DirectionChevron(
                        icon: Icons.keyboard_arrow_up_rounded,
                        active: direction == DriveDirection.forward,
                        color: primary,
                      ),
                    ),
                    Positioned(
                      bottom: 6,
                      child: _DirectionChevron(
                        icon: Icons.keyboard_arrow_down_rounded,
                        active: direction == DriveDirection.backward,
                        color: primary,
                      ),
                    ),
                    Positioned(
                      left: 6,
                      child: _DirectionChevron(
                        icon: Icons.keyboard_arrow_left_rounded,
                        active: direction == DriveDirection.left,
                        color: primary,
                      ),
                    ),
                    Positioned(
                      right: 6,
                      child: _DirectionChevron(
                        icon: Icons.keyboard_arrow_right_rounded,
                        active: direction == DriveDirection.right,
                        color: primary,
                      ),
                    ),

                    // Neutral center anchor dot
                    AnimatedOpacity(
                      duration: const Duration(milliseconds: 160),
                      opacity: isNeutral ? 1.0 : 0.35,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isNeutral ? HudTheme.onlineGreen : primary,
                            width: 1.5,
                          ),
                          color: (isNeutral ? HudTheme.onlineGreen : primary)
                              .withValues(alpha: 0.25),
                        ),
                      ),
                    ),

                    // Movable glowing joystick thumb handle
                    Transform.translate(
                      offset: Offset(
                        _thumbOffset.dx * maxTravel,
                        _thumbOffset.dy * maxTravel,
                      ),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 120),
                        width: knobSize,
                        height: knobSize,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              primary.withValues(
                                alpha: _isDragging ? 0.95 : 0.72,
                              ),
                              secondary.withValues(alpha: 0.85),
                              widget.preset.backgroundDeep,
                            ],
                            stops: const [0.0, 0.55, 1.0],
                          ),
                          border: Border.all(
                            color: isNeutral
                                ? primary.withValues(alpha: 0.8)
                                : primary,
                            width: _isDragging ? 2.4 : 1.8,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: primary.withValues(
                                alpha: _isDragging ? 0.6 : 0.28,
                              ),
                              blurRadius: _isDragging ? 22 : 12,
                              spreadRadius: _isDragging ? 2 : 0,
                            ),
                          ],
                        ),
                        child: Center(
                          child: Container(
                            width: knobSize * 0.38,
                            height: knobSize * 0.38,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.75),
                                width: 1.4,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Direction, Displacement & Neutral State Telemetry Pill
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: widget.isLocked
                    ? HudTheme.warningAmber.withValues(alpha: 0.14)
                    : isNeutral
                        ? HudTheme.onlineGreen.withValues(alpha: 0.12)
                        : primary.withValues(alpha: 0.14),
                border: Border.all(
                  color: widget.isLocked
                      ? HudTheme.warningAmber.withValues(alpha: 0.65)
                      : isNeutral
                          ? HudTheme.onlineGreen.withValues(alpha: 0.55)
                          : primary.withValues(alpha: 0.65),
                ),
              ),
              child: Text(
                widget.isLocked
                    ? widget.lockLabel
                    : isNeutral
                        ? 'NEUTRAL • IDLE'
                        : '${direction.label} (${direction.keyCode}) • $dispPct%',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: HudTheme.telemetryStyle(
                  fontSize: 10,
                  color: widget.isLocked
                      ? HudTheme.warningAmber
                      : isNeutral
                          ? HudTheme.onlineGreen
                          : primary,
                  letterSpacing: 0.9,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DirectionChevron extends StatelessWidget {
  const _DirectionChevron({
    required this.icon,
    required this.active,
    required this.color,
  });

  final IconData icon;
  final bool active;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? color.withValues(alpha: 0.25) : Colors.transparent,
        boxShadow: active
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.65),
                  blurRadius: 10,
                ),
              ]
            : null,
      ),
      child: Icon(
        icon,
        size: 20,
        color: active ? color : HudTheme.textMuted.withValues(alpha: 0.5),
      ),
    );
  }
}

class _JoystickBasePainter extends CustomPainter {
  const _JoystickBasePainter({
    required this.primary,
    required this.secondary,
    required this.isDark,
    required this.isNeutral,
    required this.neutralZone,
    required this.thumbNormalized,
  });

  final Color primary;
  final Color secondary;
  final bool isDark;
  final bool isNeutral;
  final double neutralZone;
  final Offset thumbNormalized;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width / 2 - 4;

    // Outer recessed circular well
    final bgPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          secondary.withValues(alpha: 0.14),
          isDark
              ? Colors.black.withValues(alpha: 0.68)
              : const Color(0xFFD2DFEF),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: outerRadius));
    canvas.drawCircle(center, outerRadius, bgPaint);

    // Outer neon boundary ring
    final ringPaint = Paint()
      ..color = primary.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawCircle(center, outerRadius, ringPaint);

    // Inner guide ring
    final innerRingPaint = Paint()
      ..color = primary.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawCircle(center, outerRadius * 0.62, innerRingPaint);

    // Configurable neutral zone deadband ring
    final nzRadius = outerRadius * (neutralZone.clamp(0.05, 0.35) * 1.15);
    final deadzonePaint = Paint()
      ..color = (isNeutral ? HudTheme.onlineGreen : primary)
          .withValues(alpha: isNeutral ? 0.55 : 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(center, nzRadius, deadzonePaint);

    // Crosshairs
    final crossPaint = Paint()
      ..color = primary.withValues(alpha: 0.15)
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(center.dx - outerRadius * 0.78, center.dy),
      Offset(center.dx + outerRadius * 0.78, center.dy),
      crossPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - outerRadius * 0.78),
      Offset(center.dx, center.dy + outerRadius * 0.78),
      crossPaint,
    );

    // Degree tick marks around outer bezel
    final tickPaint = Paint()
      ..color = primary.withValues(alpha: 0.32)
      ..strokeWidth = 1.2;
    for (int i = 0; i < 24; i++) {
      final angle = (i * 15) * math.pi / 180;
      final isMajor = i % 6 == 0;
      final inner = outerRadius - (isMajor ? 9 : 5);
      final p1 = Offset(
        center.dx + math.cos(angle) * inner,
        center.dy + math.sin(angle) * inner,
      );
      final p2 = Offset(
        center.dx + math.cos(angle) * outerRadius,
        center.dy + math.sin(angle) * outerRadius,
      );
      canvas.drawLine(p1, p2, tickPaint);
    }

    // Vector tether line when outside neutral zone
    if (!isNeutral) {
      final travel = size.width * 0.31;
      final target = Offset(
        center.dx + thumbNormalized.dx * travel,
        center.dy + thumbNormalized.dy * travel,
      );
      final tetherPaint = Paint()
        ..color = primary.withValues(alpha: 0.55)
        ..strokeWidth = 2.0;
      canvas.drawLine(center, target, tetherPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _JoystickBasePainter oldDelegate) {
    return oldDelegate.isNeutral != isNeutral ||
        oldDelegate.isDark != isDark ||
        oldDelegate.neutralZone != neutralZone ||
        oldDelegate.thumbNormalized != thumbNormalized ||
        oldDelegate.primary != primary;
  }
}
