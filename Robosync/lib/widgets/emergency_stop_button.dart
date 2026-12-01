import 'package:flutter/material.dart';
import '../core/theme/hud_theme.dart';

/// Software STOP (S) button with active pulse and shockwave feedback.
/// Note: This is a software command button, not a hardware fail-safe.
class EmergencyStopButton extends StatefulWidget {
  const EmergencyStopButton({
    super.key,
    required this.label,
    required this.isLatched,
    required this.pulseTriggerCount,
    required this.onPressed,
  });

  final String label;
  final bool isLatched;
  final int pulseTriggerCount;
  final VoidCallback onPressed;

  @override
  State<EmergencyStopButton> createState() => _EmergencyStopButtonState();
}

class _EmergencyStopButtonState extends State<EmergencyStopButton>
    with TickerProviderStateMixin {
  late final AnimationController _ambientController;
  late final AnimationController _shockwaveController;
  bool _isPressedDown = false;

  @override
  void initState() {
    super.initState();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _shockwaveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
  }

  @override
  void didUpdateWidget(covariant EmergencyStopButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pulseTriggerCount != oldWidget.pulseTriggerCount) {
      _shockwaveController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _ambientController.dispose();
    _shockwaveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressedDown = true),
      onTapUp: (_) {
        setState(() => _isPressedDown = false);
        widget.onPressed();
      },
      onTapCancel: () => setState(() => _isPressedDown = false),
      child: AnimatedBuilder(
        animation: Listenable.merge([_ambientController, _shockwaveController]),
        builder: (context, child) {
          final ambientGlow = 0.28 + (_ambientController.value * 0.25);
          final shockwave = _shockwaveController.value;
          final showShockwave = _shockwaveController.isAnimating;

          return Stack(
            alignment: Alignment.center,
            children: [
              if (showShockwave)
                Transform.scale(
                  scale: 1.0 + (shockwave * 0.22),
                  child: Container(
                    height: 54,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: HudTheme.dangerRed
                            .withValues(alpha: (1.0 - shockwave).clamp(0.0, 1.0)),
                        width: 3.0 * (1.0 - shockwave * 0.7),
                      ),
                    ),
                  ),
                ),
              AnimatedScale(
                scale: _isPressedDown ? 0.95 : 1.0,
                duration: const Duration(milliseconds: 90),
                child: Container(
                  width: double.infinity,
                  height: 50,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        HudTheme.dangerRed,
                        const Color(0xFFB91C1C),
                        HudTheme.dangerDark,
                      ],
                    ),
                    border: Border.all(
                      color: widget.isLatched
                          ? Colors.white.withValues(alpha: 0.9)
                          : const Color(0xFFFF758F),
                      width: widget.isLatched ? 2.0 : 1.4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: HudTheme.dangerRed.withValues(
                          alpha: widget.isLatched ? 0.65 : ambientGlow,
                        ),
                        blurRadius: widget.isLatched ? 22 : 14,
                        spreadRadius: widget.isLatched ? 2 : 0,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.stop_circle_outlined,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          widget.label.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: HudTheme.telemetryStyle(
                            fontSize: 15,
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2.2,
                          ),
                        ),
                      ),
                      if (widget.isLatched) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(5),
                            color: Colors.white.withValues(alpha: 0.22),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                          child: Text(
                            'ACTIVE',
                            style: HudTheme.telemetryStyle(
                              fontSize: 9.5,
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                      ],
                    ],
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
