import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design_system/radius.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/design_system/theme.dart';
import '../../../../core/utils/local_date.dart';
import '../../../../l10n/l10n.dart';
import '../../../journal/presentation/providers/journal_providers.dart';

/// The postmark day header (design.md §4.1): a collapsing sticky block that
/// stamps each feed group with its date. Expanded it reads like a postmark —
/// big day numeral, weekday, 「第 N 天 · k 篇」; pinned and squeezed it folds
/// to one quiet line so the feed keeps scrolling under it.
class PostmarkDayHeader extends ConsumerWidget {
  const PostmarkDayHeader({
    required this.date,
    required this.count,
    required this.isToday,
    required this.weekday,
    required this.collapsed,
    super.key,
  });

  final LocalDate date;
  final int count;
  final bool isToday;
  final String weekday;
  final bool collapsed;

  static const double expandedHeight = 76;
  static const double collapsedHeight = 40;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final text = context.text;
    final l10n = context.l10n;
    final ordinal = ref
        .watch(writingDayOrdinalProvider(date.toIso()))
        .value;

    final dayLine = Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          '${date.day}',
          style: collapsed
              ? text.label.copyWith(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w700,
                )
              : text.postmark.copyWith(color: palette.textPrimary),
        ),
        const SizedBox(width: AppSpacing.s2),
        Padding(
          padding: EdgeInsets.only(bottom: collapsed ? 0 : 3),
          child: Text(
            weekday,
            style: text.label.copyWith(color: palette.textSecondary),
          ),
        ),
        if (collapsed) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 0),
            child: Text(
              ' · ${l10n.entryCount(count)}',
              style: text.caption.copyWith(color: palette.textMuted),
            ),
          ),
        ],
        const Spacer(),
        if (isToday) _TodayMark(faded: collapsed),
      ],
    );

    return Container(
      color: palette.bgPrimary,
      padding: EdgeInsets.only(
        left: AppSpacing.pageInset,
        right: AppSpacing.pageInset,
        top: collapsed ? AppSpacing.s2 : AppSpacing.s3,
        bottom: AppSpacing.s1,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          dayLine,
          if (!collapsed) ...[
            const SizedBox(height: 2),
            Row(
              children: [
                Text(
                  '${date.year} / ${date.month.toString().padLeft(2, '0')}',
                  style: text.micro.copyWith(color: palette.textMuted),
                ),
                const SizedBox(width: AppSpacing.s2),
                if (ordinal != null && ordinal > 0) ...[
                  if (ordinal == 100 || ordinal == 365)
                    _MilestoneChip(label: l10n.dayOrdinal(ordinal))
                  else
                    Text(
                      l10n.dayOrdinal(ordinal),
                      style: text.micro.copyWith(color: palette.textMuted),
                    ),
                  Text(
                    ' · ${l10n.entryCount(count)}',
                    style: text.micro.copyWith(color: palette.textMuted),
                  ),
                ],
              ],
            ),
          ],
          const Spacer(),
          Divider(
            height: AppStroke.hairline,
            thickness: AppStroke.hairline,
            color: palette.border,
          ),
        ],
      ),
    );
  }
}

/// 「今天」: solid ink dot + word (design.md §2.2). Importance through ink,
/// never hue.
class _TodayMark extends StatelessWidget {
  const _TodayMark({required this.faded});

  final bool faded;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: palette.accent,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: AppSpacing.s1),
        Text(
          context.l10n.feedTodayBadge,
          style: faded
              ? text.caption.copyWith(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w600,
                )
              : text.label.copyWith(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
        ),
      ],
    );
  }
}

/// Day 100 / 365: a tiny solid-ink chip, small as a stamp on the page.
class _MilestoneChip extends StatelessWidget {
  const _MilestoneChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: palette.accent,
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        label,
        style: context.text.micro.copyWith(
          color: palette.onAccent,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Pins one group's postmark and folds it as the group scrolls past.
class PostmarkHeaderDelegate extends SliverPersistentHeaderDelegate {
  PostmarkHeaderDelegate({
    required this.date,
    required this.count,
    required this.isToday,
    required this.weekday,
  });

  final LocalDate date;
  final int count;
  final bool isToday;
  final String weekday;

  @override
  double get minExtent => PostmarkDayHeader.collapsedHeight;

  @override
  double get maxExtent => PostmarkDayHeader.expandedHeight;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    // Snap between the two states at the halfway point; the sliver itself
    // supplies the continuous height change.
    final collapsed = shrinkOffset > (maxExtent - minExtent) * 0.5;
    return PostmarkDayHeader(
      date: date,
      count: count,
      isToday: isToday,
      weekday: weekday,
      collapsed: collapsed,
    );
  }

  @override
  bool shouldRebuild(PostmarkHeaderDelegate oldDelegate) =>
      oldDelegate.date != date ||
      oldDelegate.count != count ||
      oldDelegate.isToday != isToday ||
      oldDelegate.weekday != weekday;
}
