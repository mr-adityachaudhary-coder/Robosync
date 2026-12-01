import 'package:flutter/material.dart';
import '../core/theme/hud_theme.dart';
import '../data/models/robot_settings.dart';
import '../state/robosync_controller.dart';
import '../widgets/glass_hud_panel.dart';

/// Organized 6-section Settings screen for ROBOSYNC:
/// 1. General Settings
/// 2. Controller Settings
/// 3. Appearance
/// 4. Audio & Feedback
/// 5. Bluetooth Preferences
/// 6. About ROBOSYNC
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
  });

  final RoboSyncController controller;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const String _appVersion = '1.0.0+1';

  late final TextEditingController _robotNameController;
  late final TextEditingController _forwardController;
  late final TextEditingController _backwardController;
  late final TextEditingController _leftController;
  late final TextEditingController _rightController;
  late final TextEditingController _stopController;

  @override
  void initState() {
    super.initState();
    final s = widget.controller.settings;
    _robotNameController = TextEditingController(text: s.robotName);
    _forwardController = TextEditingController(text: s.forwardLabel);
    _backwardController = TextEditingController(text: s.backwardLabel);
    _leftController = TextEditingController(text: s.leftLabel);
    _rightController = TextEditingController(text: s.rightLabel);
    _stopController = TextEditingController(text: s.stopLabel);
  }

  @override
  void dispose() {
    _robotNameController.dispose();
    _forwardController.dispose();
    _backwardController.dispose();
    _leftController.dispose();
    _rightController.dispose();
    _stopController.dispose();
    super.dispose();
  }

  void _syncTextControllers(RobotSettings s) {
    _robotNameController.text = s.robotName;
    _forwardController.text = s.forwardLabel;
    _backwardController.text = s.backwardLabel;
    _leftController.text = s.leftLabel;
    _rightController.text = s.rightLabel;
    _stopController.text = s.stopLabel;
  }

  RobotSettings _mergeTextFieldsInto(RobotSettings base) {
    final defaults = RobotSettings.defaults();
    String nonEmpty(TextEditingController c, String fallback) {
      final trimmed = c.text.trim();
      return trimmed.isEmpty ? fallback : trimmed;
    }

    return base.copyWith(
      robotName: nonEmpty(_robotNameController, defaults.robotName),
      forwardLabel: nonEmpty(_forwardController, defaults.forwardLabel),
      backwardLabel: nonEmpty(_backwardController, defaults.backwardLabel),
      leftLabel: nonEmpty(_leftController, defaults.leftLabel),
      rightLabel: nonEmpty(_rightController, defaults.rightLabel),
      stopLabel: nonEmpty(_stopController, defaults.stopLabel),
    );
  }

  Future<void> _applySettings(
    RobotSettings updated, {
    String? confirmationMessage,
  }) async {
    await widget.controller.updateSettings(updated);
    if (!mounted) return;
    if (confirmationMessage != null && updated.uiFeedbackConfirmations) {
      _showHudMessage(confirmationMessage);
    }
  }

  void _showHudMessage(String message) {
    final palette =
        HudPalette.of(context, widget.controller.settings.themePreset);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          backgroundColor: palette.backgroundMid,
          content: Text(
            message,
            style: HudTheme.telemetryStyle(
              fontSize: 11.5,
              color: palette.primary,
              letterSpacing: 0.7,
            ),
          ),
        ),
      );
  }

  Future<void> _saveGeneralLabels() async {
    final updated = _mergeTextFieldsInto(widget.controller.settings);
    await _applySettings(
      updated,
      confirmationMessage: 'General settings saved locally.',
    );
  }

  Future<void> _confirmAndResetAllSettings() async {
    final preset = widget.controller.settings.themePreset;
    final palette = HudPalette.of(context, preset);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: palette.backgroundMid,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: palette.primary.withValues(alpha: 0.6)),
          ),
          title: Text(
            'RESET ALL SETTINGS?',
            style: HudTheme.telemetryStyle(
              fontSize: 15,
              color: palette.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            'Restore General, Controller, Appearance, Audio/Feedback, and saved-device preferences to defaults. Android Bluetooth permissions and system pairing will remain intact.',
            style: TextStyle(fontSize: 13, color: palette.textMuted),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                'CANCEL',
                style: HudTheme.telemetryStyle(
                  fontSize: 11.5,
                  color: palette.textMuted,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: palette.danger,
              ),
              child: Text(
                'CONFIRM RESET',
                style: HudTheme.telemetryStyle(
                  fontSize: 11.5,
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;
    await widget.controller.resetSettingsToDefaults();
    if (!mounted) return;
    _syncTextControllers(widget.controller.settings);
    _showHudMessage('All settings restored to defaults.');
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.controller.settings;
    final preset = s.themePreset;
    final palette = HudPalette.of(context, preset);

    return SafeArea(
      left: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Settings Bar
            GlassHudPanel(
              preset: preset,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SETTINGS & CUSTOMIZATION',
                        style: HudTheme.telemetryStyle(
                          fontSize: 16,
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Changes save automatically to local storage',
                        style: TextStyle(
                          fontSize: 12,
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _confirmAndResetAllSettings,
                        icon: Icon(
                          Icons.restore_rounded,
                          size: 15,
                          color: palette.danger,
                        ),
                        label: Text(
                          'RESET ALL',
                          style: HudTheme.telemetryStyle(
                            fontSize: 11,
                            color: palette.danger,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: palette.danger.withValues(alpha: 0.6),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: _saveGeneralLabels,
                        icon: Icon(
                          Icons.save_rounded,
                          size: 16,
                          color: palette.isDark
                              ? palette.backgroundDeep
                              : Colors.white,
                        ),
                        label: Text(
                          'SAVE LABELS',
                          style: HudTheme.telemetryStyle(
                            fontSize: 11,
                            color: palette.isDark
                                ? palette.backgroundDeep
                                : Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: palette.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 660;
                final leftColumn = [
                  _buildGeneralSection(s, palette),
                  const SizedBox(height: 12),
                  _buildControllerSection(s, palette),
                  const SizedBox(height: 12),
                  _buildBluetoothPrefsSection(s, palette),
                ];
                final rightColumn = [
                  _buildAppearanceSection(s, palette),
                  const SizedBox(height: 12),
                  _buildAudioFeedbackSection(s, palette),
                  const SizedBox(height: 12),
                  _buildAboutSection(palette),
                ];

                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: leftColumn,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: rightColumn,
                        ),
                      ),
                    ],
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ...leftColumn,
                    const SizedBox(height: 12),
                    ...rightColumn,
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGeneralSection(RobotSettings s, HudPalette palette) {
    return GlassHudPanel(
      preset: s.themePreset,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            icon: Icons.tune_rounded,
            title: 'GENERAL SETTINGS',
            subtitle: 'Robot display identity and custom directional labels',
            palette: palette,
          ),
          const SizedBox(height: 12),
          _HudTextField(
            controller: _robotNameController,
            label: 'Robot Display Name',
            palette: palette,
            onSubmitted: (_) => _saveGeneralLabels(),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _HudTextField(
                  controller: _forwardController,
                  label: 'Forward (F) Label',
                  palette: palette,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HudTextField(
                  controller: _backwardController,
                  label: 'Backward (B) Label',
                  palette: palette,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _HudTextField(
                  controller: _leftController,
                  label: 'Left (L) Label',
                  palette: palette,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HudTextField(
                  controller: _rightController,
                  label: 'Right (R) Label',
                  palette: palette,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _HudTextField(
            controller: _stopController,
            label: 'Stop (S) Button Label',
            palette: palette,
          ),
        ],
      ),
    );
  }

  Widget _buildControllerSection(RobotSettings s, HudPalette palette) {
    return GlassHudPanel(
      preset: s.themePreset,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            icon: Icons.sports_esports_rounded,
            title: 'CONTROLLER SETTINGS',
            subtitle: 'Tuning for joystick, directional pad, and layout',
            palette: palette,
          ),
          const SizedBox(height: 12),
          Text(
            'Controller Layout',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ControllerButtonLayout.values.map((layout) {
              final selected = layout == s.controllerLayout;
              return ChoiceChip(
                selected: selected,
                onSelected: (_) => _applySettings(
                  _mergeTextFieldsInto(s).copyWith(controllerLayout: layout),
                  confirmationMessage: 'Layout set to ${layout.label}.',
                ),
                label: Text(
                  '${layout.label} (${layout.description})',
                  style: HudTheme.telemetryStyle(
                    fontSize: 10.5,
                    color: selected ? palette.textPrimary : palette.textMuted,
                    letterSpacing: 0.4,
                  ),
                ),
                backgroundColor: palette.backgroundDeep,
                selectedColor: palette.primary.withValues(alpha: 0.22),
                side: BorderSide(
                  color: selected
                      ? palette.primary
                      : palette.primary.withValues(alpha: 0.28),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          _SizePresetSelector(
            title: 'Joystick Size',
            selected: s.joystickSize,
            palette: palette,
            onSelected: (size) => _applySettings(
              _mergeTextFieldsInto(s).copyWith(joystickSize: size),
            ),
          ),
          const SizedBox(height: 10),
          _SizePresetSelector(
            title: 'Direction Button Size',
            selected: s.buttonSize,
            palette: palette,
            onSelected: (size) => _applySettings(
              _mergeTextFieldsInto(s).copyWith(buttonSize: size),
            ),
          ),
          const SizedBox(height: 12),
          _LabeledSlider(
            label: 'Joystick Sensitivity',
            valueText: '${s.joystickSensitivity.toStringAsFixed(1)}x',
            value: s.joystickSensitivity,
            min: 0.5,
            max: 2.0,
            divisions: 15,
            palette: palette,
            onChanged: (v) => _applySettings(
              _mergeTextFieldsInto(s).copyWith(joystickSensitivity: v),
            ),
          ),
          _LabeledSlider(
            label: 'Joystick Neutral Zone',
            valueText: '${(s.joystickNeutralZone * 100).round()}%',
            value: s.joystickNeutralZone,
            min: 0.05,
            max: 0.30,
            divisions: 5,
            palette: palette,
            onChanged: (v) => _applySettings(
              _mergeTextFieldsInto(s).copyWith(joystickNeutralZone: v),
            ),
          ),
          _LabeledSlider(
            label: 'Button Spacing',
            valueText: '${s.buttonSpacing.round()} px',
            value: s.buttonSpacing,
            min: 4.0,
            max: 14.0,
            divisions: 5,
            palette: palette,
            onChanged: (v) => _applySettings(
              _mergeTextFieldsInto(s).copyWith(buttonSpacing: v),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Controller Vibration',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: palette.textPrimary,
              ),
            ),
            subtitle: Text(
              'Vibrate on directional button presses & Stop',
              style: TextStyle(fontSize: 11.5, color: palette.textMuted),
            ),
            value: s.vibrationEnabled,
            onChanged: (enabled) => _applySettings(
              _mergeTextFieldsInto(s).copyWith(vibrationEnabled: enabled),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppearanceSection(RobotSettings s, HudPalette palette) {
    return GlassHudPanel(
      preset: s.themePreset,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            icon: Icons.palette_rounded,
            title: 'APPEARANCE',
            subtitle: 'Theme brightness mode and HUD accent color palette',
            palette: palette,
          ),
          const SizedBox(height: 12),
          Text(
            'Theme Mode',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: AppThemeMode.values.map((mode) {
              final selected = mode == s.themeMode;
              final icon = switch (mode) {
                AppThemeMode.dark => Icons.dark_mode_rounded,
                AppThemeMode.light => Icons.light_mode_rounded,
                AppThemeMode.system => Icons.brightness_auto_rounded,
              };
              return ChoiceChip(
                selected: selected,
                onSelected: (_) => _applySettings(
                  _mergeTextFieldsInto(s).copyWith(themeMode: mode),
                  confirmationMessage: 'Theme mode switched to ${mode.label}.',
                ),
                avatar: Icon(
                  icon,
                  size: 16,
                  color: selected ? palette.primary : palette.textMuted,
                ),
                label: Text(
                  mode.label,
                  style: HudTheme.telemetryStyle(
                    fontSize: 11,
                    color: selected ? palette.textPrimary : palette.textMuted,
                    letterSpacing: 0.7,
                  ),
                ),
                backgroundColor: palette.backgroundDeep,
                selectedColor: palette.primary.withValues(alpha: 0.22),
                side: BorderSide(
                  color: selected
                      ? palette.primary
                      : palette.primary.withValues(alpha: 0.28),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Text(
            'Accent Color Palette',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: HudThemePreset.values.map((option) {
              final selected = option == s.themePreset;
              final chipAccent =
                  palette.isDark ? option.primary : option.lightPrimary;
              return ChoiceChip(
                selected: selected,
                onSelected: (_) => _applySettings(
                  _mergeTextFieldsInto(s).copyWith(themePreset: option),
                  confirmationMessage: 'Accent set to ${option.label}.',
                ),
                label: Text(
                  option.label,
                  style: HudTheme.telemetryStyle(
                    fontSize: 11,
                    color: selected ? palette.textPrimary : palette.textMuted,
                    letterSpacing: 0.7,
                  ),
                ),
                avatar: CircleAvatar(
                  backgroundColor: chipAccent,
                  radius: 6,
                ),
                backgroundColor: palette.backgroundDeep,
                selectedColor: chipAccent.withValues(alpha: 0.22),
                side: BorderSide(
                  color: selected
                      ? chipAccent
                      : chipAccent.withValues(alpha: 0.28),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildAudioFeedbackSection(RobotSettings s, HudPalette palette) {
    return GlassHudPanel(
      preset: s.themePreset,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            icon: Icons.volume_up_rounded,
            title: 'AUDIO & FEEDBACK',
            subtitle: 'Subtle audio clicks, haptics, and UI confirmations',
            palette: palette,
          ),
          const SizedBox(height: 6),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Button Sound Effects',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: palette.textPrimary,
              ),
            ),
            subtitle: Text(
              'Play short click/alert sound on control taps',
              style: TextStyle(fontSize: 11.5, color: palette.textMuted),
            ),
            value: s.soundEffectsEnabled,
            onChanged: (enabled) => _applySettings(
              _mergeTextFieldsInto(s).copyWith(soundEffectsEnabled: enabled),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Haptic Feedback',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: palette.textPrimary,
              ),
            ),
            subtitle: Text(
              'Tactile pulse on tab, mode, and button interactions',
              style: TextStyle(fontSize: 11.5, color: palette.textMuted),
            ),
            value: s.vibrationEnabled,
            onChanged: (enabled) => _applySettings(
              _mergeTextFieldsInto(s).copyWith(vibrationEnabled: enabled),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'UI Interaction Confirmations',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: palette.textPrimary,
              ),
            ),
            subtitle: Text(
              'Show brief toast notifications when preferences update',
              style: TextStyle(fontSize: 11.5, color: palette.textMuted),
            ),
            value: s.uiFeedbackConfirmations,
            onChanged: (enabled) => _applySettings(
              _mergeTextFieldsInto(s)
                  .copyWith(uiFeedbackConfirmations: enabled),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBluetoothPrefsSection(RobotSettings s, HudPalette palette) {
    final c = widget.controller;
    final connected = c.connectedDevice;
    final status = c.bluetoothStatus;

    return GlassHudPanel(
      preset: s.themePreset,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            icon: Icons.bluetooth_rounded,
            title: 'BLUETOOTH PREFERENCES',
            subtitle: 'Saved target device and manual reconnect options',
            palette: palette,
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: palette.wellBackground,
              border: Border.all(
                color: palette.primary.withValues(alpha: 0.28),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _KeyValueRow(
                  label: 'LINK STATUS',
                  value: status.badgeText,
                  valueColor: status.isConnected
                      ? palette.success
                      : status.isError
                          ? palette.danger
                          : palette.warning,
                  palette: palette,
                ),
                const SizedBox(height: 5),
                _KeyValueRow(
                  label: 'CONNECTED DEVICE',
                  value: connected != null
                      ? '${connected.displayName} (${connected.address})'
                      : 'None',
                  palette: palette,
                ),
                const SizedBox(height: 5),
                _KeyValueRow(
                  label: 'SAVED TARGET',
                  value: s.hasSavedDevice
                      ? '${s.lastDeviceName ?? 'HC-05'} (${s.lastDeviceAddress})'
                      : 'No saved device',
                  palette: palette,
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Remember Last Selected Device',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: palette.textPrimary,
              ),
            ),
            subtitle: Text(
              'Stores device name & MAC locally (never connects automatically)',
              style: TextStyle(fontSize: 11.5, color: palette.textMuted),
            ),
            value: s.rememberLastDevice,
            onChanged: (enabled) => _applySettings(
              _mergeTextFieldsInto(s).copyWith(rememberLastDevice: enabled),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed:
                    s.hasSavedDevice && !c.isBluetoothConnected && !status.isBusy
                        ? () => c.reconnectSavedBluetoothDevice()
                        : null,
                icon: Icon(Icons.link_rounded, size: 16, color: palette.primary),
                label: Text(
                  'MANUAL RECONNECT',
                  style: HudTheme.telemetryStyle(
                    fontSize: 10.5,
                    color: palette.primary,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: palette.primary.withValues(alpha: 0.65),
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: s.hasSavedDevice
                    ? () async {
                        await c.clearSavedBluetoothDevice();
                        if (!mounted) return;
                        _showHudMessage('Saved device preference cleared.');
                      }
                    : null,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 16,
                  color: palette.danger,
                ),
                label: Text(
                  'CLEAR SAVED DEVICE',
                  style: HudTheme.telemetryStyle(
                    fontSize: 10.5,
                    color: palette.danger,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: palette.danger.withValues(alpha: 0.6),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAboutSection(HudPalette palette) {
    final s = widget.controller.settings;
    return GlassHudPanel(
      preset: s.themePreset,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            icon: Icons.info_outline_rounded,
            title: 'ABOUT ROBOSYNC',
            subtitle: 'Application metadata and open-source components',
            palette: palette,
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: palette.wellBackground,
              border: Border.all(
                color: palette.primary.withValues(alpha: 0.25),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _KeyValueRow(
                  label: 'APP NAME',
                  value: 'ROBOSYNC',
                  palette: palette,
                ),
                const SizedBox(height: 5),
                _KeyValueRow(
                  label: 'VERSION',
                  value: _appVersion,
                  palette: palette,
                ),
                const SizedBox(height: 8),
                Text(
                  'Android Classic Bluetooth (HC-05 SPP) racing-HUD controller for Arduino robot cars.',
                  style: TextStyle(
                    fontSize: 12,
                    color: palette.textPrimary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'OPEN-SOURCE LIBRARIES',
                  style: HudTheme.hudLabelStyle(
                    fontSize: 9.5,
                    color: palette.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '• Flutter SDK (BSD-3-Clause)\n'
                  '• flutter_bluetooth_classic_serial (^1.3.2)\n'
                  '• permission_handler (^11.3.1)\n'
                  '• shared_preferences (^2.3.2)',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: palette.textMuted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.palette,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final HudPalette palette;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            color: palette.primary.withValues(alpha: 0.14),
            border: Border.all(color: palette.primary.withValues(alpha: 0.45)),
          ),
          child: Icon(icon, size: 17, color: palette.primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: HudTheme.hudLabelStyle(
                  fontSize: 11,
                  color: palette.primary,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(fontSize: 11, color: palette.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LabeledSlider extends StatelessWidget {
  const _LabeledSlider({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.palette,
    required this.onChanged,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final HudPalette palette;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: palette.textPrimary,
              ),
            ),
            Text(
              valueText,
              style: HudTheme.telemetryStyle(
                fontSize: 12.5,
                color: palette.primary,
              ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _SizePresetSelector extends StatelessWidget {
  const _SizePresetSelector({
    required this.title,
    required this.selected,
    required this.palette,
    required this.onSelected,
  });

  final String title;
  final ControlSizePreset selected;
  final HudPalette palette;
  final ValueChanged<ControlSizePreset> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: palette.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: ControlSizePreset.values.map((size) {
            final isSelected = size == selected;
            return ChoiceChip(
              selected: isSelected,
              onSelected: (_) => onSelected(size),
              label: Text(
                size.label,
                style: HudTheme.telemetryStyle(
                  fontSize: 10.5,
                  color: isSelected ? palette.textPrimary : palette.textMuted,
                  letterSpacing: 0.7,
                ),
              ),
              backgroundColor: palette.backgroundDeep,
              selectedColor: palette.primary.withValues(alpha: 0.22),
              side: BorderSide(
                color: isSelected
                    ? palette.primary
                    : palette.primary.withValues(alpha: 0.28),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _KeyValueRow extends StatelessWidget {
  const _KeyValueRow({
    required this.label,
    required this.value,
    required this.palette,
    this.valueColor,
  });

  final String label;
  final String value;
  final HudPalette palette;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: HudTheme.hudLabelStyle(fontSize: 9.5, color: palette.textMuted),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: HudTheme.telemetryStyle(
              fontSize: 11,
              color: valueColor ?? palette.textPrimary,
              letterSpacing: 0.6,
            ),
          ),
        ),
      ],
    );
  }
}

class _HudTextField extends StatelessWidget {
  const _HudTextField({
    required this.controller,
    required this.label,
    required this.palette,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final HudPalette palette;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLength: 18,
      onSubmitted: onSubmitted,
      style: HudTheme.telemetryStyle(
        fontSize: 13,
        color: palette.textPrimary,
        letterSpacing: 1.0,
      ),
      decoration: InputDecoration(
        counterText: '',
        labelText: label,
        labelStyle: TextStyle(fontSize: 12, color: palette.textMuted),
        filled: true,
        fillColor: palette.wellBackground,
        isDense: true,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: palette.primary.withValues(alpha: 0.30),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: palette.primary, width: 1.5),
        ),
      ),
    );
  }
}
