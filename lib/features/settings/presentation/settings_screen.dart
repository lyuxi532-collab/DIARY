import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_info.dart';
import '../../../core/design_system/icons.dart';
import '../../../core/design_system/spacing.dart';
import '../../../core/design_system/theme.dart';
import '../../../core/design_system/radius.dart';
import '../../../core/utils/date_labels.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/app_bar_large_title.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/motif_watermark.dart';
import '../../../shared/widgets/settings_group.dart';
import '../../backup/presentation/backup_screen.dart';
import '../../journal/domain/journal_entry.dart';
import '../../journal/presentation/providers/journal_providers.dart';
import '../../settings/data/settings_repository.dart';
import '../../settings/domain/settings_state.dart';

/// Settings (PRD §6.7 / FR-024) — a form page, so it uses Forui's grouped tiles.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final settings = ref.watch(currentSettingsProvider);
    final trash =
        ref.watch(trashEntriesProvider).value ?? const <JournalEntry>[];
    final usage = ref.watch(storageUsageProvider).value;
    final entryCount = ref.watch(entryCountProvider).value ?? 0;
    final repository = ref.watch(settingsRepositoryProvider);

    Future<void> update(SettingsState next) async {
      await repository.writeAll(next.toMap());
    }

    return Scaffold(
      appBar: AppBar(
        leading: AppIconButton(
          icon: AppIcons.back,
          semanticLabel: l10n.actionBack,
          onPressed: () => context.pop(),
        ),
        leadingWidth: 48,
        toolbarHeight: 48,
        bottom: AppBarLargeTitle.preferred(l10n.settingsTitle),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageInset,
            0,
            AppSpacing.pageInset,
            AppSpacing.s6,
          ),
          children: [
            SettingsGroup(
              label: l10n.settingsAppearance,
              children: [
                settingsTile(
                  context,
                  label: l10n.settingsTheme,
                  value: switch (settings.themeMode) {
                    AppThemeMode.system => l10n.themeSystem,
                    AppThemeMode.light => l10n.themeLight,
                    AppThemeMode.dark => l10n.themeDark,
                  },
                  onPress: () async {
                    final picked = await _pickTheme(
                      context,
                      settings.themeMode,
                    );
                    if (picked != null) {
                      await update(settings.copyWith(themeMode: picked));
                    }
                  },
                ),
                settingsTile(
                  context,
                  label: l10n.settingsBodySize,
                  suffix: _BodySizeStepper(
                    value: settings.bodySize,
                    onDecrease: settings.bodySize <= 14
                        ? null
                        : () => update(
                            settings.copyWith(bodySize: settings.bodySize - 2),
                          ),
                    onIncrease: settings.bodySize >= 24
                        ? null
                        : () => update(
                            settings.copyWith(bodySize: settings.bodySize + 2),
                          ),
                  ),
                ),
                settingsTile(
                  context,
                  label: l10n.settingsReduceMotion,
                  value: settings.reduceMotion == ReduceMotionMode.always
                      ? l10n.reduceMotionAlways
                      : l10n.themeSystem,
                  onPress: () async {
                    final picked = await _pickReduceMotion(
                      context,
                      settings.reduceMotion,
                    );
                    if (picked != null) {
                      await update(settings.copyWith(reduceMotion: picked));
                    }
                  },
                ),
              ],
            ),
            SettingsGroup(
              label: l10n.settingsWriting,
              children: [
                settingsTile(
                  context,
                  label: l10n.settingsAutosave,
                  value: l10n.settingsAutosaveValue(
                    (settings.autosaveIntervalMs / 1000).toStringAsFixed(1),
                  ),
                  onPress: () async {
                    final picked = await _pickAutosave(
                      context,
                      settings.autosaveIntervalMs,
                    );
                    if (picked != null) {
                      await update(
                        settings.copyWith(autosaveIntervalMs: picked),
                      );
                    }
                  },
                ),
              ],
            ),
            SettingsGroup(
              label: l10n.settingsData,
              children: [
                settingsTile(
                  context,
                  label: l10n.backupSheetTitle,
                  value: settings.lastBackupAt == null
                      ? l10n.backupNever
                      : l10n.backupLast(
                          DateLabels.of(context).minuteStamp(
                            DateTime.fromMillisecondsSinceEpoch(
                              settings.lastBackupAt!,
                            ),
                          ),
                        ),
                  onPress: () => context.push('/backup'),
                ),
                settingsTile(
                  context,
                  label: l10n.settingsTrash,
                  value: l10n.entryCount(trash.length),
                  onPress: () => context.push('/trash'),
                ),
              ],
            ),
            SettingsGroup(
              label: l10n.settingsStorage,
              children: [
                settingsTile(
                  context,
                  label: l10n.settingsStorage,
                  hint: l10n.storageLocation,
                  value: l10n.storageSummary(
                    formatBytes(usage ?? 0),
                    entryCount,
                  ),
                ),
                settingsTile(
                  context,
                  label: l10n.settingsPrivacy,
                  hint: l10n.settingsPrivacyBody,
                ),
              ],
            ),
            SettingsGroup(
              label: l10n.settingsAbout,
              children: [
                settingsTile(
                  context,
                  label: l10n.helpTitle,
                  onPress: () => context.push('/help'),
                ),
                settingsTile(
                  context,
                  label: l10n.profileTitle,
                  hint: l10n.profileLocalOnly,
                  onPress: () => context.push('/profile'),
                ),
                settingsTile(
                  context,
                  label: l10n.settingsVersion(appVersion),
                  hint: l10n.appNameLatin,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s6),
            // The motif signs off the page (design.md §4.6).
            const Center(child: MotifWatermark(size: 88)),
            const SizedBox(height: AppSpacing.s5),
          ],
        ),
      ),
    );
  }

  Future<ReduceMotionMode?> _pickReduceMotion(
    BuildContext context,
    ReduceMotionMode current,
  ) {
    final l10n = context.l10n;
    return showModalBottomSheet<ReduceMotionMode>(
      context: context,
      backgroundColor: context.palette.bgPrimary,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final mode in ReduceMotionMode.values)
              _SheetChoice(
                label: mode == ReduceMotionMode.system
                    ? l10n.themeSystem
                    : l10n.reduceMotionAlways,
                selected: mode == current,
                onTap: () => Navigator.of(sheetContext).pop(mode),
              ),
          ],
        ),
      ),
    );
  }

  Future<int?> _pickAutosave(BuildContext context, int currentMs) {
    final l10n = context.l10n;
    const options = <int>[500, 700, 1000, 1500];
    return showModalBottomSheet<int>(
      context: context,
      backgroundColor: context.palette.bgPrimary,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final ms in options)
              _SheetChoice(
                label: l10n.settingsAutosaveValue(
                  (ms / 1000).toStringAsFixed(1),
                ),
                selected: ms == currentMs,
                onTap: () => Navigator.of(sheetContext).pop(ms),
              ),
          ],
        ),
      ),
    );
  }

  Future<AppThemeMode?> _pickTheme(BuildContext context, AppThemeMode current) {
    final l10n = context.l10n;
    return showModalBottomSheet<AppThemeMode>(
      context: context,
      backgroundColor: context.palette.bgPrimary,
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final mode in AppThemeMode.values)
                _SheetChoice(
                  label: switch (mode) {
                    AppThemeMode.system => l10n.themeSystem,
                    AppThemeMode.light => l10n.themeLight,
                    AppThemeMode.dark => l10n.themeDark,
                  },
                  selected: mode == current,
                  onTap: () => Navigator.of(sheetContext).pop(mode),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _BodySizeStepper extends StatelessWidget {
  const _BodySizeStepper({
    required this.value,
    required this.onDecrease,
    required this.onIncrease,
  });

  final double value;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: palette.border),
        borderRadius: AppRadius.all8,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 34,
            height: 34,
            child: AppIconButton(
              icon: AppIcons.remove,
              size: 16,
              semanticLabel: context.l10n.settingsBodySize,
              onPressed: onDecrease,
            ),
          ),
          SizedBox(
            width: 46,
            child: Text(
              '${value.toStringAsFixed(0)} px',
              textAlign: TextAlign.center,
              style: text.small.copyWith(color: palette.textPrimary),
            ),
          ),
          SizedBox(
            width: 34,
            height: 34,
            child: AppIconButton(
              icon: AppIcons.add,
              size: 16,
              semanticLabel: context.l10n.settingsBodySize,
              onPressed: onIncrease,
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetChoice extends StatelessWidget {
  const _SheetChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.pageInset,
          vertical: AppSpacing.s4,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: context.text.body.copyWith(color: palette.textPrimary),
              ),
            ),
            if (selected)
              Icon(AppIcons.check, size: 16, color: palette.textPrimary),
          ],
        ),
      ),
    );
  }
}
