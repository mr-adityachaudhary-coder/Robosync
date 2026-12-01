import 'package:flutter/material.dart';
import '../core/theme/hud_theme.dart';
import '../data/models/log_entry.dart';
import '../state/robosync_controller.dart';
import '../widgets/glass_hud_panel.dart';

/// Advanced Developer Console powered by [LogService].
/// Uses [ListView.builder], level color coding, HH:mm:ss.SSS timestamps,
/// source badges, confirmation-guarded Clear Logs, and smart auto-scroll
/// that automatically pauses when the user manually scrolls up.
class DeveloperConsoleScreen extends StatefulWidget {
  const DeveloperConsoleScreen({
    super.key,
    required this.controller,
  });

  final RoboSyncController controller;

  @override
  State<DeveloperConsoleScreen> createState() => _DeveloperConsoleScreenState();
}

class _DeveloperConsoleScreenState extends State<DeveloperConsoleScreen> {
  final ScrollController _scrollController = ScrollController();

  int _lastSeenEntryId = -1;
  bool _autoScrollPaused = false;
  bool _isProgrammaticScroll = false;
  LogLevel? _levelFilter;

  @override
  void initState() {
    super.initState();
    _scheduleScrollToBottom(animate: false, entries: widget.controller.consoleEvents);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scheduleScrollToBottom({
    required bool animate,
    required List<LogEntry> entries,
  }) {
    final latestId = entries.isEmpty ? -1 : entries.last.id;
    if (latestId == _lastSeenEntryId && animate) return;
    _lastSeenEntryId = latestId;

    if (_autoScrollPaused || entries.isEmpty) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final target = _scrollController.position.maxScrollExtent;
      _isProgrammaticScroll = true;
      if (animate) {
        _scrollController
            .animateTo(
              target,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
            )
            .whenComplete(() => _isProgrammaticScroll = false);
      } else {
        _scrollController.jumpTo(target);
        _isProgrammaticScroll = false;
      }
    });
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (_isProgrammaticScroll || !_scrollController.hasClients) return false;

    if (notification is ScrollUpdateNotification &&
        notification.dragDetails != null) {
      final metrics = notification.metrics;
      final atBottom = metrics.pixels >= metrics.maxScrollExtent - 16;
      if (!atBottom && !_autoScrollPaused) {
        setState(() => _autoScrollPaused = true);
      } else if (atBottom && _autoScrollPaused) {
        setState(() => _autoScrollPaused = false);
      }
    }
    return false;
  }

  void _resumeAutoScroll(List<LogEntry> entries) {
    setState(() => _autoScrollPaused = false);
    _lastSeenEntryId = -1;
    _scheduleScrollToBottom(animate: true, entries: entries);
  }

  Future<void> _confirmAndClearLogs() async {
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
            'CLEAR LOGS?',
            style: HudTheme.telemetryStyle(
              fontSize: 15,
              color: palette.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            'Remove all logged Bluetooth, Command, Controller, and Settings entries from the Developer Console?',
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
              style: ElevatedButton.styleFrom(backgroundColor: palette.danger),
              child: Text(
                'CLEAR LOGS',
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

    if (confirmed == true) {
      widget.controller.clearConsoleLogs();
      if (mounted) {
        setState(() {
          _lastSeenEntryId = -1;
          _autoScrollPaused = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final preset = controller.settings.themePreset;
    final palette = HudPalette.of(context, preset);
    final btStatus = controller.bluetoothStatus;

    final statusColor = btStatus.isConnected
        ? palette.success
        : btStatus.isError
            ? palette.danger
            : palette.warning;

    return SafeArea(
      left: false,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: ValueListenableBuilder<List<LogEntry>>(
          valueListenable: controller.logService.entriesNotifier,
          builder: (context, allEntries, _) {
            final filteredEntries = _levelFilter == null
                ? allEntries
                : allEntries.where((e) => e.level == _levelFilter).toList();

            _scheduleScrollToBottom(
              animate: true,
              entries: filteredEntries,
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header + Controls
                GlassHudPanel(
                  preset: preset,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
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
                            'DEVELOPER CONSOLE // LIVE DIAGNOSTICS',
                            style: HudTheme.telemetryStyle(
                              fontSize: 14,
                              color: palette.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'SPP: ${btStatus.badgeText}  •  SHOWING ${filteredEntries.length}/${allEntries.length}',
                            style: HudTheme.telemetryStyle(
                              fontSize: 10,
                              color: statusColor,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _LevelFilterBar(
                            selected: _levelFilter,
                            palette: palette,
                            onSelected: (level) {
                              setState(() {
                                _levelFilter = level;
                                _lastSeenEntryId = -1;
                              });
                            },
                          ),
                          ActionChip(
                            onPressed: _autoScrollPaused
                                ? () => _resumeAutoScroll(filteredEntries)
                                : () => setState(() => _autoScrollPaused = true),
                            avatar: Icon(
                              _autoScrollPaused
                                  ? Icons.pause_circle_outline_rounded
                                  : Icons.vertical_align_bottom_rounded,
                              size: 16,
                              color: _autoScrollPaused
                                  ? palette.warning
                                  : palette.primary,
                            ),
                            label: Text(
                              _autoScrollPaused
                                  ? 'PAUSED • JUMP'
                                  : 'AUTO-SCROLL',
                              style: HudTheme.telemetryStyle(
                                fontSize: 10,
                                color: _autoScrollPaused
                                    ? palette.warning
                                    : palette.primary,
                              ),
                            ),
                            backgroundColor: palette.backgroundDeep,
                            side: BorderSide(
                              color: (_autoScrollPaused
                                      ? palette.warning
                                      : palette.primary)
                                  .withValues(alpha: 0.7),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: allEntries.isEmpty
                                ? null
                                : _confirmAndClearLogs,
                            icon: Icon(
                              Icons.delete_sweep_rounded,
                              size: 16,
                              color: allEntries.isEmpty
                                  ? palette.textMuted
                                  : palette.danger,
                            ),
                            label: Text(
                              'CLEAR LOGS',
                              style: HudTheme.telemetryStyle(
                                fontSize: 10.5,
                                color: allEntries.isEmpty
                                    ? palette.textMuted
                                    : palette.danger,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(
                                color: (allEntries.isEmpty
                                        ? palette.textMuted
                                        : palette.danger)
                                    .withValues(alpha: 0.6),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Scrollable High-Performance Terminal Body (ListView.builder)
                Expanded(
                  child: GlassHudPanel(
                    preset: preset,
                    animateGlow: false,
                    padding: const EdgeInsets.all(10),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: palette.wellBackground,
                      ),
                      child: filteredEntries.isEmpty
                          ? Center(
                              child: Text(
                                allEntries.isEmpty
                                    ? '> NO LOG ENTRIES RECORDED'
                                    : '> NO ${_levelFilter?.label ?? ''} ENTRIES',
                                style: HudTheme.telemetryStyle(
                                  fontSize: 12,
                                  color: palette.textMuted,
                                ),
                              ),
                            )
                          : NotificationListener<ScrollNotification>(
                              onNotification: _handleScrollNotification,
                              child: ListView.builder(
                                controller: _scrollController,
                                padding: const EdgeInsets.all(10),
                                addAutomaticKeepAlives: false,
                                itemCount: filteredEntries.length,
                                itemBuilder: (context, index) {
                                  final entry = filteredEntries[index];
                                  return _LogEntryRow(
                                    entry: entry,
                                    palette: palette,
                                  );
                                },
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LevelFilterBar extends StatelessWidget {
  const _LevelFilterBar({
    required this.selected,
    required this.palette,
    required this.onSelected,
  });

  final LogLevel? selected;
  final HudPalette palette;
  final ValueChanged<LogLevel?> onSelected;

  @override
  Widget build(BuildContext context) {
    final items = <(LogLevel?, String, Color)>[
      (null, 'ALL', palette.primary),
      (LogLevel.info, 'INFO', palette.success),
      (LogLevel.warning, 'WARN', const Color(0xFFFF9800)),
      (LogLevel.error, 'ERR', palette.danger),
    ];

    return Wrap(
      spacing: 4,
      children: items.map((item) {
        final isSelected = selected == item.$1;
        return ChoiceChip(
          selected: isSelected,
          onSelected: (_) => onSelected(item.$1),
          label: Text(
            item.$2,
            style: HudTheme.telemetryStyle(
              fontSize: 9.5,
              color: isSelected ? item.$3 : palette.textMuted,
            ),
          ),
          backgroundColor: palette.backgroundDeep,
          selectedColor: item.$3.withValues(alpha: 0.16),
          visualDensity: VisualDensity.compact,
          side: BorderSide(
            color: isSelected
                ? item.$3.withValues(alpha: 0.75)
                : palette.textMuted.withValues(alpha: 0.35),
          ),
        );
      }).toList(),
    );
  }
}

class _LogEntryRow extends StatelessWidget {
  const _LogEntryRow({
    required this.entry,
    required this.palette,
  });

  final LogEntry entry;
  final HudPalette palette;

  @override
  Widget build(BuildContext context) {
    final levelColor = switch (entry.level) {
      LogLevel.info => palette.success,
      LogLevel.warning => const Color(0xFFFF9800),
      LogLevel.error => palette.danger,
    };

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: palette.primary.withValues(alpha: 0.10),
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            entry.formattedTime,
            style: HudTheme.telemetryStyle(
              fontSize: 10.5,
              color: palette.textMuted,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 64,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              color: levelColor.withValues(alpha: 0.16),
              border: Border.all(color: levelColor.withValues(alpha: 0.7)),
            ),
            child: Text(
              entry.level.label,
              style: HudTheme.telemetryStyle(
                fontSize: 9.5,
                color: levelColor,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              color: palette.primary.withValues(alpha: 0.10),
              border: Border.all(
                color: palette.primary.withValues(alpha: 0.30),
              ),
            ),
            child: Text(
              entry.source,
              style: HudTheme.telemetryStyle(
                fontSize: 9,
                color: palette.primary,
                letterSpacing: 0.4,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              entry.message,
              style: HudTheme.telemetryStyle(
                fontSize: 11,
                color: palette.textPrimary,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
