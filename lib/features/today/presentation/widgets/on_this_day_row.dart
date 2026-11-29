import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/design_system/icons.dart';
import '../../../../core/design_system/radius.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/design_system/theme.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../core/utils/local_date.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/app_illustration.dart';
import '../../../../shared/widgets/press_feedback.dart';
import '../../../journal/domain/journal_entry.dart';
import '../../../journal/presentation/providers/journal_providers.dart';
import '../../../journal/presentation/widgets/entry_tiles.dart';

/// 「那年今日」as a single quiet row (design.md §4.4): one line, count on the
/// right, memories expand in a half sheet. It replaces the horizontal card
/// strip — the first screen belongs to the journal itself.
class OnThisDayRow extends ConsumerWidget {
  const OnThisDayRow({required this.today, super.key});

  final LocalDate today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(onThisDayProvider(today.toIso()));
    final items = entries.value ?? const <JournalEntry>[];
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final palette = context.palette;
    final text = context.text;
    final labels = DateLabels.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s4),
      child: PressFeedback(
        scale: 0.99,
        child: Material(
          color: palette.bgSurface,
          borderRadius: AppRadius.all8,
          child: InkWell(
            borderRadius: AppRadius.all8,
            onTap: () => _showMemories(context, items, today, labels),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s3),
              child: Row(
                children: [
                  Icon(
                    AppIcons.calendar,
                    size: 18,
                    color: palette.textPrimary,
                  ),
                  const SizedBox(width: AppSpacing.s2),
                  Expanded(
                    child: Text(
                      l10n.onThisDayDate(
                        labels.monthDay(today.toDateTime()),
                      ),
                      style: text.label.copyWith(color: palette.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '${l10n.memoriesCount(items.length)} ›',
                    style: text.caption.copyWith(color: palette.textMuted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showMemories(
    BuildContext context,
    List<JournalEntry> items,
    LocalDate today,
    DateLabels labels,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.palette.bgPrimary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      builder: (sheetContext) {
        final palette = sheetContext.palette;
        final text = sheetContext.text;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.s4),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.pageInset,
                ),
                child: Row(
                  children: [
                    const AppIllustration(
                      name: AppIllustrations.moon,
                      size: 44,
                    ),
                    const SizedBox(width: AppSpacing.s3),
                    Text(
                      sheetContext.l10n.onThisDayDate(
                        labels.monthDay(today.toDateTime()),
                      ),
                      style: text.card.copyWith(color: palette.textPrimary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s2),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pageInset,
                  ),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => Divider(
                    height: AppStroke.hairline,
                    thickness: AppStroke.hairline,
                    color: palette.border,
                  ),
                  itemBuilder: (context, index) {
                    final entry = items[index];
                    return EntryRowTile(
                      entry: entry,
                      showDate: true,
                      onTap: () {
                        Navigator.of(context).pop();
                        context.push('/entry/${entry.id}');
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.s3),
            ],
          ),
        );
      },
    );
  }
}
