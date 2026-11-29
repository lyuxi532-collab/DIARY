import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design_system/icons.dart';
import '../../../core/design_system/spacing.dart';
import '../../../core/design_system/theme.dart';
import '../../../core/utils/date_labels.dart';
import '../../../core/utils/local_date.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../journal/presentation/providers/journal_providers.dart';
import '../../journal/presentation/widgets/entry_actions.dart';
import '../../journal/presentation/widgets/entry_tiles.dart';
import 'today_screen.dart';

/// One day's entries, reached from the calendar. Same feed style as Today, so a
/// date and its contents never appear twice in two different shapes.
class DayScreen extends ConsumerWidget {
  const DayScreen({required this.isoDate, super.key});

  final String isoDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = LocalDate.parse(isoDate);
    final entries = ref.watch(entriesOnDateProvider(isoDate));
    final l10n = context.l10n;
    final palette = context.palette;
    final text = context.text;
    final labels = DateLabels.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: AppIconButton(
          icon: AppIcons.back,
          semanticLabel: l10n.actionBack,
          onPressed: () => context.pop(),
        ),
        leadingWidth: 48,
        toolbarHeight: 48,
        title: Text(
          '${date.month}月${date.day}日 ${labels.weekday(date.toDateTime(), context)}',
          style: text.card.copyWith(color: palette.textPrimary),
        ),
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
            onRetry: () => ref.invalidate(entriesOnDateProvider(isoDate)),
          ),
          data: (items) {
            if (items.isEmpty) {
              return AppEmptyState(
                title: l10n.calendarNoEntries,
                actionLabel: l10n.calendarWriteForDay,
                onAction: () => createEntry(context, ref, date: date),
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
                for (final entry in items)
                  EntryFeedTile(
                    entry: entry,
                    onTap: () => context.push('/entry/${entry.id}'),
                    onLongPress: (position) => showEntryActions(
                      context,
                      ref,
                      entry,
                      position: position,
                    ),
                  ),
                const SizedBox(height: AppSpacing.s2),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppButton(
                    label: l10n.calendarWriteForDay,
                    icon: AppIcons.add,
                    variant: AppButtonVariant.ghost,
                    onPressed: () => createEntry(context, ref, date: date),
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
