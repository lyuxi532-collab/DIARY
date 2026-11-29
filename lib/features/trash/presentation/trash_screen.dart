import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design_system/spacing.dart';
import '../../../core/design_system/theme.dart';
import '../../../core/design_system/icons.dart';
import '../../../core/di.dart';
import '../../../core/errors/result.dart';
import '../../../core/utils/date_labels.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/dialogs.dart';
import '../../../shared/widgets/app_bar_large_title.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_illustration.dart';
import '../../../shared/widgets/page_chrome.dart';
import '../../journal/domain/journal_entry.dart';
import '../../journal/presentation/providers/journal_providers.dart';

/// Trash (FR-030): 30-day retention, restore or purge, explicit destructive copy.
class TrashScreen extends ConsumerWidget {
  const TrashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(trashEntriesProvider);
    final l10n = context.l10n;
    final palette = context.palette;
    final text = context.text;

    return Scaffold(
      appBar: AppBar(
        leading: AppIconButton(
          icon: AppIcons.previous,
          semanticLabel: l10n.actionBack,
          onPressed: () => context.pop(),
        ),
        leadingWidth: 48,
        toolbarHeight: 48,
        bottom: AppBarLargeTitle.preferred(l10n.trashTitle),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.s4),
            child: AppButton(
              label: l10n.trashEmptyAll,
              variant: AppButtonVariant.secondary,
              onPressed: () => _emptyAll(context, ref),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: entries.when(
          loading: () => const Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 1.5),
            ),
          ),
          error: (error, stack) => AppErrorState(
            title: l10n.errorUnknown,
            body: l10n.errorPersist,
            retryLabel: l10n.actionRetry,
            onRetry: () => ref.invalidate(trashEntriesProvider),
          ),
          data: (items) {
            if (items.isEmpty) {
              return AppEmptyState(
                title: l10n.trashEmptyTitle,
                illustration: AppIllustrations.cat,
              );
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageInset,
                0,
                AppSpacing.pageInset,
                AppSpacing.s6,
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.s4),
                  child: Text(
                    l10n.trashHint,
                    style: text.caption.copyWith(color: palette.textSecondary),
                  ),
                ),
                for (final entry in items) _TrashRow(entry: entry),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _emptyAll(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.trashEmptyAll,
      body: l10n.trashEmptyAllBody,
      confirmLabel: l10n.actionDelete,
      cancelLabel: l10n.actionCancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) {
      return;
    }
    final entries =
        ref.read(trashEntriesProvider).value ?? const <JournalEntry>[];
    final repository = ref.read(journalRepositoryProvider);
    var purged = 0;
    for (final entry in entries) {
      final result = await repository.purge(entry.id);
      if (result.isOk) {
        purged++;
      }
    }
    if (!context.mounted) {
      return;
    }
    showAppSnackBar(context, l10n.entryCount(purged));
  }
}

class _TrashRow extends ConsumerWidget {
  const _TrashRow({required this.entry});

  final JournalEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final palette = context.palette;
    final text = context.text;
    final labels = DateLabels.of(context);
    final deletedAt = entry.deletedAt?.toLocal();
    final remaining = deletedAt == null
        ? 30
        : 30 - DateTime.now().difference(deletedAt).inDays;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.hasTitle ? entry.title! : l10n.untitled,
                      style: text.card.copyWith(color: palette.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      deletedAt == null
                          ? l10n.trashRemainingDays(remaining)
                          : '${l10n.trashDeletedAt(labels.minuteStamp(deletedAt))}'
                                ' · ${l10n.trashRemainingDays(remaining)}',
                      style: text.caption.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              AppButton(
                label: l10n.actionRestore,
                variant: AppButtonVariant.secondary,
                onPressed: () async {
                  final result = await ref
                      .read(journalRepositoryProvider)
                      .restore(entry.id);
                  if (!context.mounted) {
                    return;
                  }
                  if (result case Err()) {
                    showAppSnackBar(context, l10n.errorPersist);
                  }
                },
              ),
              const SizedBox(width: AppSpacing.s2),
              AppButton(
                label: l10n.actionDelete,
                variant: AppButtonVariant.destructive,
                onPressed: () async {
                  final confirmed = await showConfirmDialog(
                    context,
                    title: l10n.trashEmptyAll,
                    body: l10n.trashEmptyAllBody,
                    confirmLabel: l10n.actionDelete,
                    cancelLabel: l10n.actionCancel,
                    destructive: true,
                  );
                  if (!confirmed || !context.mounted) {
                    return;
                  }
                  final result = await ref
                      .read(journalRepositoryProvider)
                      .purge(entry.id);
                  if (!context.mounted) {
                    return;
                  }
                  if (result case Err()) {
                    showAppSnackBar(context, l10n.errorPersist);
                  }
                },
              ),
            ],
          ),
          const AppRule(padding: EdgeInsets.only(top: AppSpacing.s3)),
        ],
      ),
    );
  }
}
