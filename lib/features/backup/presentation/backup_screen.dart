import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design_system/spacing.dart';
import '../../../core/design_system/theme.dart';
import '../../../core/design_system/icons.dart';
import '../../../core/di.dart';
import '../../../core/errors/result.dart';
import '../../../core/providers.dart';
import '../../../core/storage/backup_service.dart';
import '../../../core/utils/date_labels.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/dialogs.dart';
import '../../../shared/widgets/app_bar_large_title.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/settings_group.dart';
import '../../settings/data/settings_repository.dart';

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(
    repository: ref.watch(journalRepositoryProvider),
    attachments: ref.watch(attachmentStoreProvider),
    clock: ref.watch(systemClockProvider),
  );
});

/// Storage numbers shown in Settings (FR-031).
final storageUsageProvider = FutureProvider<int>((ref) async {
  ref.watch(backupSignatureProvider);
  return ref.watch(journalRepositoryProvider).storageBytes();
});

/// Bumped after any backup/restore/export so the numbers refresh.
final backupSignatureProvider = NotifierProvider<BackupSignature, int>(
  BackupSignature.new,
);

class BackupSignature extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state = state + 1;
}

/// Backup / restore / export / import screen (FR-021 … FR-023, FR-028).
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool _busy = false;
  String? _lastMessage;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final text = context.text;
    final settings = ref.watch(currentSettingsProvider);
    final backupService = ref.watch(backupServiceProvider);

    return Scaffold(
      appBar: AppBar(
        leading: AppIconButton(
          icon: AppIcons.previous,
          semanticLabel: l10n.actionBack,
          onPressed: () => context.pop(),
        ),
        leadingWidth: 48,
        toolbarHeight: 48,
        bottom: AppBarLargeTitle.preferred(l10n.backupSheetTitle),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageInset,
            AppSpacing.s2,
            AppSpacing.pageInset,
            AppSpacing.s6,
          ),
          children: [
            SettingsGroup(
              label: l10n.profileData,
              children: [
                settingsTile(
                  context,
                  label: l10n.backupCreate,
                  hint: _busy ? l10n.backupCreating : null,
                  prefix: AppIcons.archive,
                  value: settings.lastBackupAt == null
                      ? l10n.backupNever
                      : l10n.backupLast(
                          DateLabels.of(context).minuteStamp(
                            DateTime.fromMillisecondsSinceEpoch(
                              settings.lastBackupAt!,
                            ),
                          ),
                        ),
                  onPress: _busy
                      ? null
                      : () =>
                            _createBackup(backupService, settings.lastBackupAt),
                ),
                settingsTile(
                  context,
                  label: l10n.backupRestore,
                  prefix: AppIcons.folder,
                  onPress: _busy ? null : () => _restore(backupService),
                ),
              ],
            ),
            SettingsGroup(
              label: l10n.settingsExport,
              children: [
                settingsTile(
                  context,
                  label: l10n.exportJson,
                  hint: 'JSON',
                  prefix: AppIcons.fileJson,
                  onPress: _busy ? null : () => _export(backupService, true),
                ),
                settingsTile(
                  context,
                  label: l10n.exportMarkdown,
                  hint: 'Markdown',
                  prefix: AppIcons.fileText,
                  onPress: _busy ? null : () => _export(backupService, false),
                ),
              ],
            ),
            SettingsGroup(
              label: l10n.settingsImport,
              children: [
                settingsTile(
                  context,
                  label: l10n.importPickFiles,
                  hint: 'Markdown / JSON',
                  prefix: AppIcons.import,
                  onPress: _busy ? null : () => _import(backupService),
                ),
              ],
            ),
            if (_lastMessage != null) ...[
              const SizedBox(height: AppSpacing.s5),
              Text(
                _lastMessage!,
                style: text.small.copyWith(color: palette.textSecondary),
              ),
            ],
            const SizedBox(height: AppSpacing.s6),
            Text(
              l10n.settingsPrivacyBody,
              style: text.caption.copyWith(color: palette.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createBackup(BackupService service, int? lastBackupAt) async {
    setState(() => _busy = true);
    final result = await service.createBackup();
    if (!mounted) {
      return;
    }
    setState(() => _busy = false);
    switch (result) {
      case Ok(:final value):
        await ref
            .read(settingsRepositoryProvider)
            .write(
              'last_backup_at',
              DateTime.now().millisecondsSinceEpoch.toString(),
            );
        ref.read(backupSignatureProvider.notifier).bump();
        if (!mounted) {
          return;
        }
        setState(() => _lastMessage = context.l10n.backupCreated);
        await showAppSheet<void>(
          context,
          builder: (sheetContext) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                sheetContext.l10n.backupCreated,
                style: sheetContext.text.card,
              ),
              const SizedBox(height: AppSpacing.s2),
              Text(
                sheetContext.l10n.backupCreatedBody,
                style: sheetContext.text.small.copyWith(
                  color: sheetContext.palette.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.s4),
              AppButton(
                label: sheetContext.l10n.backupShare,
                variant: AppButtonVariant.primary,
                expanded: true,
                onPressed: () async {
                  Navigator.of(sheetContext).pop();
                  await service.share(value);
                },
              ),
            ],
          ),
        );
      case Err():
        setState(() => _lastMessage = context.l10n.errorBackup);
    }
  }

  Future<void> _restore(BackupService service) async {
    final l10n = context.l10n;
    final picked = await pickFiles();
    if (picked.isEmpty || !mounted) {
      return;
    }
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.backupRestoreTitle,
      body: l10n.backupRestoreBody,
      confirmLabel: l10n.actionRestore,
      cancelLabel: l10n.actionCancel,
      destructive: true,
    );
    if (!confirmed || !mounted) {
      return;
    }
    setState(() => _busy = true);
    final result = await service.restore(picked.first);
    if (!mounted) {
      return;
    }
    setState(() => _busy = false);
    switch (result) {
      case Ok(:final value):
        ref.read(backupSignatureProvider.notifier).bump();
        showAppSnackBar(context, l10n.backupRestoreDone(value));
      case Err():
        showAppSnackBar(context, l10n.errorBackup);
    }
  }

  Future<void> _export(BackupService service, bool asJson) async {
    setState(() => _busy = true);
    final result = asJson
        ? await service.exportJson()
        : await service.exportMarkdown();
    if (!mounted) {
      return;
    }
    setState(() => _busy = false);
    switch (result) {
      case Ok(:final value):
        await service.share(value);
      case Err():
        showAppSnackBar(context, context.l10n.errorBackup);
    }
  }

  Future<void> _import(BackupService service) async {
    final l10n = context.l10n;
    final picked = await pickFiles(multiple: true);
    if (picked.isEmpty || !mounted) {
      return;
    }
    setState(() => _busy = true);
    final plan = await service.preflightImport(picked);
    if (!mounted) {
      return;
    }
    setState(() => _busy = false);
    final ImportPlan importPlan;
    switch (plan) {
      case Err():
        showAppSnackBar(context, l10n.errorImport);
        return;
      case Ok(:final value):
        importPlan = value;
        if (value.entryCount == 0) {
          showAppSnackBar(context, l10n.importNothingToImport);
          return;
        }
    }
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.importConfirmTitle,
      body: l10n.importConfirmBody(
        importPlan.entryCount,
        importPlan.imageCount,
        importPlan.conflictCount,
        importPlan.skippedFiles.length,
      ),
      confirmLabel: l10n.settingsImport,
      cancelLabel: l10n.actionCancel,
    );
    if (!confirmed || !mounted) {
      return;
    }
    setState(() => _busy = true);
    final result = await service.commitImport(importPlan);
    if (!mounted) {
      return;
    }
    setState(() => _busy = false);
    switch (result) {
      case Ok(:final value):
        ref.read(backupSignatureProvider.notifier).bump();
        showAppSnackBar(context, l10n.importDone(value));
      case Err():
        showAppSnackBar(context, l10n.errorImport);
    }
  }
}

/// Thin wrapper so the screen never talks to the picker directly.
Future<List<File>> pickFiles({bool multiple = false}) async {
  final List<PlatformFile> picked;
  if (multiple) {
    picked = await FilePicker.pickFiles();
  } else {
    final single = await FilePicker.pickFile();
    picked = single == null ? <PlatformFile>[] : <PlatformFile>[single];
  }
  return picked
      .map((file) => file.path)
      .whereType<String>()
      .map(File.new)
      .toList();
}
