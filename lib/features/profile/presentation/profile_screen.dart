import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/app_info.dart';
import '../../../core/di.dart';
import '../../../core/design_system/icons.dart';
import '../../../core/design_system/spacing.dart';
import '../../../core/utils/date_labels.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/app_bar_large_title.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/settings_group.dart';
import '../../journal/presentation/providers/journal_providers.dart';
import '../../settings/data/settings_repository.dart';
import '../../settings/domain/settings_state.dart';

/// Total bytes owned by attachments; recomputed when the screen opens.
final profileStorageProvider = FutureProvider<int>((ref) {
  return ref.watch(journalRepositoryProvider).storageBytes();
});

/// 个人中心 — a form-like summary page, so it uses Forui's grouped tiles.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;

    final entries = ref.watch(archiveEntriesProvider).value;
    final total = entries?.length ?? 0;
    final usage = ref.watch(profileStorageProvider).value ?? 0;
    final trash = ref.watch(trashEntriesProvider).value?.length ?? 0;
    final settings = ref.watch(currentSettingsProvider);
    final lastBackup = settings.lastBackupAt;

    return Scaffold(
      appBar: AppBar(
        leading: AppIconButton(
          icon: AppIcons.back,
          semanticLabel: l10n.actionBack,
          onPressed: () => context.pop(),
        ),
        leadingWidth: 48,
        toolbarHeight: 48,
        bottom: AppBarLargeTitle.preferred(l10n.profileTitle),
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
              label: l10n.profileRecords,
              children: [
                settingsTile(
                  context,
                  label: l10n.archiveTitle,
                  prefix: AppIcons.archive,
                  value: l10n.entryCount(total),
                  onPress: () => context.push('/archive'),
                ),
                settingsTile(
                  context,
                  label: l10n.settingsTrash,
                  prefix: AppIcons.trash,
                  value: l10n.entryCount(trash),
                  onPress: () => context.push('/trash'),
                ),
              ],
            ),
            SettingsGroup(
              label: l10n.profileData,
              children: [
                settingsTile(
                  context,
                  label: l10n.backupSheetTitle,
                  prefix: AppIcons.backup,
                  value: lastBackup == null
                      ? l10n.backupNever
                      : l10n.backupLast(
                          DateLabels.of(context).minuteStamp(
                            DateTime.fromMillisecondsSinceEpoch(lastBackup),
                          ),
                        ),
                  onPress: () => context.push('/backup'),
                ),
                settingsTile(
                  context,
                  label: l10n.settingsStorage,
                  prefix: AppIcons.storage,
                  hint: l10n.storageLocation,
                  value: formatBytes(usage),
                ),
              ],
            ),
            SettingsGroup(
              label: l10n.settingsAppearance,
              children: [
                settingsTile(
                  context,
                  label: l10n.settingsTheme,
                  prefix: AppIcons.settings,
                  value: switch (settings.themeMode) {
                    AppThemeMode.system => l10n.themeSystem,
                    AppThemeMode.light => l10n.themeLight,
                    AppThemeMode.dark => l10n.themeDark,
                  },
                  onPress: () => context.push('/settings'),
                ),
                settingsTile(
                  context,
                  label: l10n.settingsBodySize,
                  value: '${settings.bodySize.toStringAsFixed(0)} px',
                  onPress: () => context.push('/settings'),
                ),
              ],
            ),
            SettingsGroup(
              label: l10n.settingsAbout,
              children: [
                settingsTile(
                  context,
                  label: l10n.settingsPrivacy,
                  prefix: AppIcons.privacy,
                  onPress: () => context.push('/settings'),
                ),
                settingsTile(
                  context,
                  label: l10n.settingsVersion(appVersion),
                  hint: l10n.appNameLatin,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
