import 'package:flutter/material.dart';
import '../core/theme/hud_theme.dart';
import '../state/robosync_controller.dart';

/// Adaptive navigation shell:
/// - Landscape / wide viewports: compact vertical Gaming HUD Side Rail on the left.
/// - Portrait / narrow viewports: sleek Bottom Navigation Bar.
class HudNavShell extends StatelessWidget {
  const HudNavShell({
    super.key,
    required this.preset,
    required this.activeTab,
    required this.onTabSelected,
    required this.isBluetoothConnected,
    required this.child,
  });

  final HudThemePreset preset;
  final HudTab activeTab;
  final ValueChanged<HudTab> onTabSelected;
  final bool isBluetoothConnected;
  final Widget child;

  static IconData _iconForTab(HudTab tab) {
    return switch (tab) {
      HudTab.cockpit => Icons.gamepad_rounded,
      HudTab.bluetooth => Icons.bluetooth_searching_rounded,
      HudTab.settings => Icons.tune_rounded,
      HudTab.console => Icons.terminal_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final useSideRail =
            constraints.maxWidth >= constraints.maxHeight ||
                constraints.maxWidth >= 660;

        if (useSideRail) {
          return Row(
            children: [
              _SideHudRail(
                preset: preset,
                activeTab: activeTab,
                onTabSelected: onTabSelected,
                isBluetoothConnected: isBluetoothConnected,
              ),
              Expanded(child: child),
            ],
          );
        }

        return Column(
          children: [
            Expanded(child: child),
            _BottomHudBar(
              preset: preset,
              activeTab: activeTab,
              onTabSelected: onTabSelected,
            ),
          ],
        );
      },
    );
  }
}

class _SideHudRail extends StatelessWidget {
  const _SideHudRail({
    required this.preset,
    required this.activeTab,
    required this.onTabSelected,
    required this.isBluetoothConnected,
  });

  final HudThemePreset preset;
  final HudTab activeTab;
  final ValueChanged<HudTab> onTabSelected;
  final bool isBluetoothConnected;

  @override
  Widget build(BuildContext context) {
    final palette = HudPalette.of(context, preset);
    final badgeColor =
        isBluetoothConnected ? palette.success : palette.textMuted;

    return Container(
      width: 78,
      decoration: BoxDecoration(
        color: palette.navBackground,
        border: Border(
          right: BorderSide(
            color: palette.primary.withValues(alpha: 0.25),
            width: 1.2,
          ),
        ),
      ),
      child: SafeArea(
        right: false,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 36,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                gradient: LinearGradient(
                  colors: [palette.primary, palette.secondary],
                ),
                boxShadow: [
                  BoxShadow(
                    color: palette.primary.withValues(alpha: 0.38),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: Icon(
                Icons.precision_manufacturing_rounded,
                color: palette.isDark ? palette.backgroundDeep : Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'SPP',
              style: HudTheme.telemetryStyle(
                fontSize: 9,
                color: palette.primary,
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                children: HudTab.values.map((tab) {
                  final selected = tab == activeTab;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _RailItem(
                      palette: palette,
                      icon: HudNavShell._iconForTab(tab),
                      label: tab.label,
                      selected: selected,
                      badgeDot: tab == HudTab.bluetooth && isBluetoothConnected,
                      onTap: () => onTabSelected(tab),
                    ),
                  );
                }).toList(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: badgeColor.withValues(alpha: 0.55),
                  ),
                  color: badgeColor.withValues(alpha: 0.12),
                ),
                child: Text(
                  isBluetoothConnected ? 'LINK' : 'OFF',
                  style: HudTheme.telemetryStyle(
                    fontSize: 8.5,
                    color: badgeColor,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.palette,
    required this.icon,
    required this.label,
    required this.selected,
    required this.badgeDot,
    required this.onTap,
  });

  final HudPalette palette;
  final IconData icon;
  final String label;
  final bool selected;
  final bool badgeDot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: selected
              ? palette.primary.withValues(alpha: 0.18)
              : Colors.transparent,
          border: Border.all(
            color: selected
                ? palette.primary.withValues(alpha: 0.8)
                : Colors.transparent,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected ? palette.primary : palette.textMuted,
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? palette.textPrimary : palette.textMuted,
                  ),
                ),
              ],
            ),
            if (badgeDot)
              Positioned(
                top: 0,
                right: 6,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette.success,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BottomHudBar extends StatelessWidget {
  const _BottomHudBar({
    required this.preset,
    required this.activeTab,
    required this.onTabSelected,
  });

  final HudThemePreset preset;
  final HudTab activeTab;
  final ValueChanged<HudTab> onTabSelected;

  @override
  Widget build(BuildContext context) {
    final palette = HudPalette.of(context, preset);
    return Container(
      decoration: BoxDecoration(
        color: palette.navBackground,
        border: Border(
          top: BorderSide(
            color: palette.primary.withValues(alpha: 0.25),
            width: 1.2,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: HudTab.values.map((tab) {
              final selected = tab == activeTab;
              return Expanded(
                child: GestureDetector(
                  onTap: () => onTabSelected(tab),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: selected
                          ? palette.primary.withValues(alpha: 0.16)
                          : Colors.transparent,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          HudNavShell._iconForTab(tab),
                          size: 20,
                          color: selected ? palette.primary : palette.textMuted,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tab.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected
                                ? palette.textPrimary
                                : palette.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
