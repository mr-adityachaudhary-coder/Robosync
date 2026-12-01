import 'package:flutter/material.dart';
import '../core/theme/hud_theme.dart';
import '../data/models/bluetooth_state.dart';
import '../data/services/bluetooth_service.dart';
import '../state/robosync_controller.dart';
import '../widgets/glass_hud_panel.dart';

/// Real Android Classic Bluetooth (RFCOMM / SPP) connection screen for HC-05.
/// Prioritizes paired devices, handles Android permissions & adapter states,
/// and surfaces live connection progress and errors cleanly.
class BluetoothScreen extends StatefulWidget {
  const BluetoothScreen({
    super.key,
    required this.controller,
  });

  final RoboSyncController controller;

  @override
  State<BluetoothScreen> createState() => _BluetoothScreenState();
}

class _BluetoothScreenState extends State<BluetoothScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Color _colorForStatus(
    BluetoothConnectionStatus status,
    HudThemePreset preset,
  ) {
    return switch (status) {
      BluetoothConnectionStatus.connected => HudTheme.onlineGreen,
      BluetoothConnectionStatus.connecting ||
      BluetoothConnectionStatus.refreshing =>
        preset.primary,
      BluetoothConnectionStatus.bluetoothDisabled ||
      BluetoothConnectionStatus.permissionDenied =>
        HudTheme.warningAmber,
      BluetoothConnectionStatus.failed ||
      BluetoothConnectionStatus.timedOut ||
      BluetoothConnectionStatus.unexpectedDisconnect ||
      BluetoothConnectionStatus.permissionPermanentlyDenied ||
      BluetoothConnectionStatus.unsupported =>
        HudTheme.dangerRed,
      BluetoothConnectionStatus.disconnected => HudTheme.textMuted,
    };
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final preset = controller.settings.themePreset;
    final palette = HudPalette.of(context, preset);
    final status = controller.bluetoothStatus;
    final statusColor = _colorForStatus(status, preset);

    return SafeArea(
      left: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header with Bluetooth icon, SPP UUID & Connection Status Indicator
            GlassHudPanel(
              preset: preset,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedBuilder(
                        animation: _pulseController,
                        builder: (context, child) {
                          final glow = status.isBusy || status.isConnected
                              ? 0.25 + (_pulseController.value * 0.45)
                              : 0.15;
                          return Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: statusColor.withValues(alpha: 0.15),
                              border: Border.all(
                                color: statusColor.withValues(alpha: 0.75),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: statusColor.withValues(alpha: glow),
                                  blurRadius: 16,
                                ),
                              ],
                            ),
                            child: Icon(
                              status.isConnected
                                  ? Icons.bluetooth_connected_rounded
                                  : status.isBusy
                                      ? Icons.bluetooth_searching_rounded
                                      : status ==
                                              BluetoothConnectionStatus
                                                  .bluetoothDisabled
                                          ? Icons.bluetooth_disabled_rounded
                                          : Icons.bluetooth_rounded,
                              color: statusColor,
                              size: 24,
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'BLUETOOTH CLASSIC // SPP',
                            style: HudTheme.telemetryStyle(
                              fontSize: 16,
                              color: palette.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'SPP UUID: ${RoboSyncBluetoothService.sppUuid}',
                            style: HudTheme.telemetryStyle(
                              fontSize: 9.5,
                              color: palette.primary.withValues(alpha: 0.9),
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  _StatusIndicatorPill(
                    label: status.badgeText,
                    color: statusColor,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 620;
                final devicePanel = _PairedDevicesPanel(
                  preset: preset,
                  controller: controller,
                  status: status,
                );
                final controlsPanel = _ConnectionControlsPanel(
                  preset: preset,
                  controller: controller,
                  status: status,
                  statusColor: statusColor,
                );

                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 56, child: devicePanel),
                      const SizedBox(width: 12),
                      Expanded(flex: 44, child: controlsPanel),
                    ],
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    devicePanel,
                    const SizedBox(height: 12),
                    controlsPanel,
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusIndicatorPill extends StatelessWidget {
  const _StatusIndicatorPill({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: color.withValues(alpha: 0.14),
        border: Border.all(color: color.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: HudTheme.telemetryStyle(
              fontSize: 10.5,
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _PairedDevicesPanel extends StatelessWidget {
  const _PairedDevicesPanel({
    required this.preset,
    required this.controller,
    required this.status,
  });

  final HudThemePreset preset;
  final RoboSyncController controller;
  final BluetoothConnectionStatus status;

  @override
  Widget build(BuildContext context) {
    final devices = controller.pairedDevices;
    final selected = controller.selectedDevice;
    final connected = controller.connectedDevice;

    return GlassHudPanel(
      preset: preset,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'PAIRED DEVICES (CLASSIC SPP)',
                style: HudTheme.hudLabelStyle(
                  fontSize: 10.5,
                  color: preset.primary,
                ),
              ),
              OutlinedButton.icon(
                onPressed:
                    status.isBusy ? null : controller.refreshPairedDevices,
                icon: Icon(
                  Icons.refresh_rounded,
                  size: 15,
                  color: status.isBusy ? HudTheme.textMuted : preset.primary,
                ),
                label: Text(
                  status == BluetoothConnectionStatus.refreshing
                      ? 'REFRESHING...'
                      : 'REFRESH PAIRED',
                  style: HudTheme.telemetryStyle(
                    fontSize: 10,
                    color: status.isBusy ? HudTheme.textMuted : preset.primary,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  side: BorderSide(
                    color: preset.primary.withValues(alpha: 0.45),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (status == BluetoothConnectionStatus.permissionDenied ||
              status == BluetoothConnectionStatus.permissionPermanentlyDenied)
            _PermissionNoticeCard(
              preset: preset,
              isPermanent:
                  status == BluetoothConnectionStatus.permissionPermanentlyDenied,
              message: controller.bluetoothErrorMessage ?? status.detail,
              onRetryPermission: controller.refreshPairedDevices,
              onOpenSettings: controller.openBluetoothPermissionSettings,
            )
          else if (status == BluetoothConnectionStatus.bluetoothDisabled)
            _BluetoothDisabledCard(
              preset: preset,
              onEnableBluetooth: controller.requestEnableBluetooth,
            )
          else if (devices.isEmpty)
            _EmptyPairedDevicesCard(
              preset: preset,
              isRefreshing: status == BluetoothConnectionStatus.refreshing,
              onRefresh: controller.refreshPairedDevices,
            )
          else
            Column(
              children: devices.map((device) {
                final isSelected = selected == device;
                final isConnected =
                    status.isConnected && connected == device;
                final isConnecting =
                    status == BluetoothConnectionStatus.connecting && isSelected;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _PairedDeviceTile(
                    preset: preset,
                    device: device,
                    isSelected: isSelected,
                    isConnected: isConnected,
                    isConnecting: isConnecting,
                    onTap: () => controller.selectBluetoothDevice(device),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

class _PermissionNoticeCard extends StatelessWidget {
  const _PermissionNoticeCard({
    required this.preset,
    required this.isPermanent,
    required this.message,
    required this.onRetryPermission,
    required this.onOpenSettings,
  });

  final HudThemePreset preset;
  final bool isPermanent;
  final String message;
  final VoidCallback onRetryPermission;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final color = isPermanent ? HudTheme.dangerRed : HudTheme.warningAmber;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: color.withValues(alpha: 0.10),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.security_rounded, color: color, size: 20),
              const SizedBox(width: 8),
              Text(
                isPermanent
                    ? 'PERMISSION PERMANENTLY DENIED'
                    : 'BLUETOOTH PERMISSION REQUIRED',
                style: HudTheme.telemetryStyle(
                  fontSize: 12,
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: const TextStyle(fontSize: 12, color: HudTheme.textPrimary),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (!isPermanent)
                ElevatedButton.icon(
                  onPressed: onRetryPermission,
                  icon: Icon(
                    Icons.verified_user_rounded,
                    size: 16,
                    color: preset.backgroundDeep,
                  ),
                  label: Text(
                    'GRANT PERMISSION',
                    style: HudTheme.telemetryStyle(
                      fontSize: 10.5,
                      color: preset.backgroundDeep,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: HudTheme.warningAmber,
                  ),
                ),
              OutlinedButton.icon(
                onPressed: onOpenSettings,
                icon: Icon(Icons.settings_rounded, size: 16, color: color),
                label: Text(
                  'OPEN APP SETTINGS',
                  style: HudTheme.telemetryStyle(fontSize: 10.5, color: color),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: color.withValues(alpha: 0.7)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BluetoothDisabledCard extends StatelessWidget {
  const _BluetoothDisabledCard({
    required this.preset,
    required this.onEnableBluetooth,
  });

  final HudThemePreset preset;
  final VoidCallback onEnableBluetooth;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: HudTheme.warningAmber.withValues(alpha: 0.10),
        border: Border.all(color: HudTheme.warningAmber.withValues(alpha: 0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.bluetooth_disabled_rounded,
                color: HudTheme.warningAmber,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'BLUETOOTH IS DISABLED',
                style: HudTheme.telemetryStyle(
                  fontSize: 12,
                  color: HudTheme.warningAmber,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Turn on Android Bluetooth to load paired HC-05 devices and establish an SPP link.',
            style: TextStyle(fontSize: 12, color: HudTheme.textPrimary),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: onEnableBluetooth,
            icon: Icon(
              Icons.bluetooth_rounded,
              size: 16,
              color: preset.backgroundDeep,
            ),
            label: Text(
              'ENABLE BLUETOOTH',
              style: HudTheme.telemetryStyle(
                fontSize: 11,
                color: preset.backgroundDeep,
                fontWeight: FontWeight.w800,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: HudTheme.warningAmber,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyPairedDevicesCard extends StatelessWidget {
  const _EmptyPairedDevicesCard({
    required this.preset,
    required this.isRefreshing,
    required this.onRefresh,
  });

  final HudThemePreset preset;
  final bool isRefreshing;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final palette = HudPalette.of(context, preset);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: palette.wellBackground,
        border: Border.all(color: palette.primary.withValues(alpha: 0.24)),
      ),
      child: Column(
        children: [
          Icon(
            Icons.bluetooth_searching_rounded,
            size: 32,
            color: palette.primary.withValues(alpha: 0.75),
          ),
          const SizedBox(height: 10),
          Text(
            isRefreshing
                ? 'LOADING PAIRED DEVICES...'
                : 'NO PAIRED DEVICES LOADED',
            textAlign: TextAlign.center,
            style: HudTheme.telemetryStyle(
              fontSize: 12.5,
              color: palette.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Pair your HC-05 module in Android Bluetooth Settings first (default PIN: 1234 or 0000), then tap Refresh Paired.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: palette.textMuted),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: isRefreshing ? null : onRefresh,
            icon: Icon(Icons.refresh_rounded, size: 16, color: preset.primary),
            label: Text(
              'REFRESH PAIRED DEVICES',
              style: HudTheme.telemetryStyle(
                fontSize: 10.5,
                color: preset.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PairedDeviceTile extends StatelessWidget {
  const _PairedDeviceTile({
    required this.preset,
    required this.device,
    required this.isSelected,
    required this.isConnected,
    required this.isConnecting,
    required this.onTap,
  });

  final HudThemePreset preset;
  final PairedBluetoothDevice device;
  final bool isSelected;
  final bool isConnected;
  final bool isConnecting;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = HudPalette.of(context, preset);
    final borderColor = isConnected
        ? palette.success
        : isSelected
            ? palette.primary
            : palette.primary.withValues(alpha: 0.22);

    final statusLabel = isConnected
        ? 'CONNECTED'
        : isConnecting
            ? 'CONNECTING...'
            : 'DISCONNECTED';

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: isSelected
              ? palette.primary.withValues(alpha: 0.14)
              : palette.wellBackground,
          border: Border.all(
            color: borderColor,
            width: isSelected || isConnected ? 1.6 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isConnected
                  ? Icons.bluetooth_connected_rounded
                  : Icons.memory_rounded,
              color: isConnected
                  ? palette.success
                  : isSelected
                      ? palette.primary
                      : palette.textMuted,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        device.displayName,
                        style: HudTheme.telemetryStyle(
                          fontSize: 13.5,
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (device.isPaired)
                        _TinyBadge(
                          text: 'PAIRED',
                          color: palette.primary,
                        ),
                      if (device.isLikelyHc05)
                        _TinyBadge(
                          text: 'HC-05',
                          color: palette.success,
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'MAC: ${device.address}  •  $statusLabel',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: palette.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              isSelected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: isConnected
                  ? HudTheme.onlineGreen
                  : isSelected
                      ? preset.primary
                      : HudTheme.textMuted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _TinyBadge extends StatelessWidget {
  const _TinyBadge({
    required this.text,
    required this.color,
  });

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5),
        color: color.withValues(alpha: 0.14),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Text(
        text,
        style: HudTheme.telemetryStyle(
          fontSize: 8.5,
          color: color,
        ),
      ),
    );
  }
}

class _ConnectionControlsPanel extends StatelessWidget {
  const _ConnectionControlsPanel({
    required this.preset,
    required this.controller,
    required this.status,
    required this.statusColor,
  });

  final HudThemePreset preset;
  final RoboSyncController controller;
  final BluetoothConnectionStatus status;
  final Color statusColor;

  @override
  Widget build(BuildContext context) {
    final palette = HudPalette.of(context, preset);
    final selected = controller.selectedDevice;
    final connected = controller.connectedDevice;
    final displayDevice = connected ?? selected;

    return GlassHudPanel(
      preset: preset,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'TARGET & CONNECTION CONTROL',
            style: HudTheme.hudLabelStyle(
              fontSize: 10.5,
              color: palette.primary,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              color: palette.wellBackground,
              border: Border.all(color: statusColor.withValues(alpha: 0.45)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayDevice != null
                      ? displayDevice.displayName
                      : 'No Paired Device Selected',
                  style: HudTheme.telemetryStyle(
                    fontSize: 13.5,
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  displayDevice != null
                      ? 'MAC: ${displayDevice.address} • ${displayDevice.isPaired ? "Paired" : "Unpaired"}'
                      : 'Tap Refresh Paired to list bonded HC-05 modules.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: palette.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                if (status.isBusy) ...[
                  LinearProgressIndicator(
                    minHeight: 4,
                    borderRadius: BorderRadius.circular(4),
                    color: preset.primary,
                    backgroundColor: preset.primary.withValues(alpha: 0.16),
                  ),
                  const SizedBox(height: 8),
                ],
                Text(
                  controller.bluetoothErrorMessage ?? status.detail,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: statusColor,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _ActionButton(
            label: status == BluetoothConnectionStatus.connecting
                ? 'CONNECTING...'
                : status.isConnected
                    ? 'CONNECTED'
                    : 'CONNECT',
            icon: Icons.link_rounded,
            color: HudTheme.onlineGreen,
            enabled: !status.isBusy && !status.isConnected && selected != null,
            onPressed: controller.connectSelectedBluetoothDevice,
          ),
          const SizedBox(height: 9),
          _ActionButton(
            label: 'DISCONNECT',
            icon: Icons.link_off_rounded,
            color: HudTheme.dangerRed,
            enabled: status.isConnected ||
                status == BluetoothConnectionStatus.connecting,
            onPressed: controller.disconnectBluetooth,
          ),
          const SizedBox(height: 12),
          Text(
            'Note: Disconnecting closes the phone SPP socket only and does not transmit a stop command to Arduino firmware.',
            style: TextStyle(
              fontSize: 11,
              color: HudTheme.textMuted.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.enabled,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: SizedBox(
        height: 44,
        child: OutlinedButton.icon(
          onPressed: enabled ? onPressed : null,
          icon: Icon(icon, size: 18, color: color),
          label: Text(
            label,
            style: HudTheme.telemetryStyle(
              fontSize: 11.5,
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : const Color(0xFF0F172A),
              letterSpacing: 1.2,
            ),
          ),
          style: OutlinedButton.styleFrom(
            backgroundColor: color.withValues(alpha: 0.14),
            side: BorderSide(color: color.withValues(alpha: 0.75), width: 1.3),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }
}
