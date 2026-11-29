import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design_system/icons.dart';
import '../../../core/design_system/radius.dart';
import '../../../core/design_system/spacing.dart';
import '../../../core/design_system/theme.dart';
import '../../../core/utils/date_labels.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/app_bar_large_title.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/press_feedback.dart';
import '../../journal/domain/journal_entry.dart';
import '../../journal/presentation/providers/journal_providers.dart';
import '../../journal/presentation/widgets/entry_actions.dart';

/// Which entry's node is emphasised on the timeline.
class TimelineSelection extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String id) => state = id;
}

final timelineSelectionProvider = NotifierProvider<TimelineSelection, String?>(
  TimelineSelection.new,
);

/// History browsing: a vertical timeline, one node per entry.
///
/// The axis is a single 1px rule on the start side; the node marks the day and
/// the card carries title, excerpt and date. Only the selected node uses the
/// accent colour — everything else stays in the light-grey ramp.
class ArchiveScreen extends ConsumerWidget {
  const ArchiveScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(archiveEntriesProvider);
    final selectedId = ref.watch(timelineSelectionProvider);
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        leading: AppIconButton(
          icon: AppIcons.back,
          semanticLabel: l10n.actionBack,
          onPressed: () => context.pop(),
        ),
        leadingWidth: 48,
        toolbarHeight: 48,
        bottom: AppBarLargeTitle.preferred(l10n.archiveTitle),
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
            onRetry: () => ref.invalidate(archiveEntriesProvider),
          ),
          data: (items) {
            if (items.isEmpty) {
              return AppEmptyState(title: l10n.archiveEmptyTitle);
            }
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageInset,
                0,
                AppSpacing.pageInset,
                AppSpacing.s6,
              ),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final entry = items[index];
                final previous = index == 0 ? null : items[index - 1];
                final showMonth =
                    previous == null ||
                    previous.localDate.year != entry.localDate.year ||
                    previous.localDate.month != entry.localDate.month;
                return _TimelineRow(
                  entry: entry,
                  isFirst: index == 0,
                  isLast: index == items.length - 1,
                  selected: entry.id == selectedId,
                  monthLabel: showMonth
                      ? l10n.archiveMonthHeader(
                          entry.localDate.year,
                          entry.localDate.month,
                        )
                      : null,
                  onTap: () {
                    ref
                        .read(timelineSelectionProvider.notifier)
                        .select(entry.id);
                    context.push('/entry/${entry.id}');
                  },
                  onLongPress: (position) =>
                      showEntryActions(context, ref, entry, position: position),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.entry,
    required this.isFirst,
    required this.isLast,
    required this.selected,
    required this.monthLabel,
    required this.onTap,
    required this.onLongPress,
  });

  final JournalEntry entry;
  final bool isFirst;
  final bool isLast;
  final bool selected;
  final String? monthLabel;
  final VoidCallback onTap;
  final ValueChanged<Offset> onLongPress;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (monthLabel != null)
          Padding(
            padding: const EdgeInsets.only(
              top: AppSpacing.s4,
              bottom: AppSpacing.s2,
              left: 2,
            ),
            child: Text(
              monthLabel!,
              // Letter-spaced overline for month groups (design.md v2.1).
              style: text.microLabel.copyWith(color: palette.textMuted),
            ),
          ),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Gutter: continuous axis + node.
              SizedBox(
                width: 28,
                child: Stack(
                  alignment: AlignmentDirectional.topStart,
                  children: [
                    PositionedDirectional(
                      start: 9,
                      top: isFirst ? 22 : 0,
                      bottom: isLast ? 0 : 0,
                      child: Container(width: 1, color: palette.border),
                    ),
                    PositionedDirectional(
                      start: selected ? 5 : 6,
                      top: 18,
                      child: Container(
                        width: selected ? 9 : 7,
                        height: selected ? 9 : 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: selected ? palette.accent : palette.bgPrimary,
                          border: Border.all(
                            color: selected ? palette.accent : palette.border,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(
                    left: AppSpacing.s2,
                    bottom: AppSpacing.s2,
                  ),
                  child: _TimelineCard(
                    entry: entry,
                    selected: selected,
                    onTap: onTap,
                    onLongPress: onLongPress,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TimelineCard extends StatelessWidget {
  const _TimelineCard({
    required this.entry,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  final JournalEntry entry;
  final bool selected;
  final VoidCallback onTap;
  final ValueChanged<Offset> onLongPress;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final labels = DateLabels.of(context);
    final l10n = context.l10n;

    return Semantics(
      button: true,
      selected: selected,
      label: entry.hasTitle ? entry.title! : l10n.untitled,
      child: PressFeedback(
        scale: 0.995,
        pressedOpacity: 0.85,
        child: GestureDetector(
          onLongPressStart: (details) => onLongPress(details.globalPosition),
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.all12,
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.s4),
              decoration: BoxDecoration(
                color: palette.bgSurface,
                borderRadius: AppRadius.all12,
                border: Border.all(
                  color: selected ? palette.textPrimary : palette.border,
                  width: selected ? 1.5 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    labels.monthDayWithWeekday(
                      entry.localDate.toDateTime(),
                      context,
                    ),
                    style: text.caption.copyWith(color: palette.textMuted),
                  ),
                  if (entry.hasTitle) ...[
                    const SizedBox(height: AppSpacing.s1),
                    Text(
                      entry.title!,
                      style: text.card.copyWith(color: palette.textPrimary),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (entry.preview.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      entry.preview,
                      style: text.small.copyWith(
                        color: palette.textSecondary,
                        height: 22 / 14,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
