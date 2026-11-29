import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design_system/radius.dart';
import '../../../core/design_system/spacing.dart';
import '../../../core/design_system/theme.dart';
import '../../../core/di.dart';
import '../../../core/errors/result.dart';
import '../../../core/providers.dart';
import '../../../core/utils/date_labels.dart';
import '../../../core/utils/local_date.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/dialogs.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_illustration.dart';
import '../../../shared/widgets/page_chrome.dart';
import '../../journal/domain/journal_entry.dart';
import '../../journal/presentation/providers/journal_providers.dart';
import '../../journal/presentation/widgets/entry_actions.dart';
import '../../journal/presentation/widgets/entry_tiles.dart';
import 'widgets/on_this_day_row.dart';
import 'widgets/postmark_day_header.dart';

/// The journal feed: every entry, newest first, grouped by day.
///
/// Each group is stamped with a [PostmarkDayHeader] that pins to the top and
/// folds to one line as the group scrolls past (design.md §4.1). Entries are
/// separated by hairlines — never cards, never shadows (§4.2).
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final entries = ref.watch(recentEntriesProvider);
    final l10n = context.l10n;
    final labels = DateLabels.of(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageInset,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppPageHeader(onSearch: () => context.push('/search')),
                    OnThisDayRow(today: today),
                  ],
                ),
              ),
            ),
            ...entries.when(
              loading: () => const <Widget>[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.s8),
                    child: Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 1.5),
                      ),
                    ),
                  ),
                ),
              ],
              error: (error, stack) => <Widget>[
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: AppErrorState(
                    title: l10n.errorUnknown,
                    body: l10n.errorPersist,
                    retryLabel: l10n.actionRetry,
                    onRetry: () => ref.invalidate(recentEntriesProvider),
                  ),
                ),
              ],
              data: (items) {
                if (items.isEmpty) {
                  return <Widget>[
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: AppEmptyState(
                        title: l10n.todayEmptyTitle,
                        body: l10n.todayEmptyBody,
                        actionLabel: l10n.todayNewEntry,
                        onAction: () => createEntry(context, ref),
                        illustration: AppIllustrations.notebook,
                        watermark: true,
                      ),
                    ),
                  ];
                }
                final groups = _groupByDay(items);
                final slivers = <Widget>[];
                for (final group in groups) {
                  slivers.add(
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: PostmarkHeaderDelegate(
                        date: group.date,
                        count: group.entries.length,
                        isToday: group.date.isSameDay(today),
                        weekday: labels.weekday(
                          group.date.toDateTime(),
                          context,
                        ),
                      ),
                    ),
                  );
                  slivers.add(
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.pageInset,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            if (index.isOdd) {
                              return const _Hairline();
                            }
                            final entry = group.entries[index ~/ 2];
                            return EntryFeedTile(
                              entry: entry,
                              onTap: () =>
                                  context.push('/entry/${entry.id}'),
                              onLongPress: (position) => showEntryActions(
                                context,
                                ref,
                                entry,
                                position: position,
                              ),
                            );
                          },
                          childCount: group.entries.length * 2 - 1,
                        ),
                      ),
                    ),
                  );
                }
                if (items.length >= 200) {
                  slivers.add(
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.only(
                          top: AppSpacing.s4,
                          bottom: 96,
                        ),
                        child: Text(
                          l10n.feedOlderEntriesHint,
                          textAlign: TextAlign.center,
                          style: context.text.caption.copyWith(
                            color: context.palette.textMuted,
                          ),
                        ),
                      ),
                    ),
                  );
                } else {
                  slivers.add(
                    const SliverToBoxAdapter(child: SizedBox(height: 96)),
                  );
                }
                return slivers;
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Hairline extends StatelessWidget {
  const _Hairline();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: AppStroke.hairline,
      thickness: AppStroke.hairline,
      color: context.palette.border,
    );
  }
}

class _DayGroup {
  const _DayGroup(this.date, this.entries);

  final LocalDate date;
  final List<JournalEntry> entries;
}

List<_DayGroup> _groupByDay(List<JournalEntry> entries) {
  final groups = <_DayGroup>[];
  for (final entry in entries) {
    if (groups.isNotEmpty && groups.last.date.isSameDay(entry.localDate)) {
      groups.last.entries.add(entry);
    } else {
      groups.add(_DayGroup(entry.localDate, <JournalEntry>[entry]));
    }
  }
  return groups;
}

/// Creates a fresh entry and opens the editor. Used by the shell FAB too.
Future<void> createEntry(
  BuildContext context,
  WidgetRef ref, {
  LocalDate? date,
}) async {
  final LocalDate target =
      date ?? LocalDate.fromDateTime(ref.read(systemClockProvider).now());
  final result = await ref.read(journalRepositoryProvider).create(date: target);
  if (!context.mounted) {
    return;
  }
  switch (result) {
    case Ok(:final value):
      await context.push<Object?>('/entry/${value.id}/edit');
    case Err():
      showAppSnackBar(context, context.l10n.errorPersist);
  }
}
