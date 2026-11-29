import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/design_system/theme.dart';
import '../../../../core/di.dart';
import '../../../../core/utils/local_date.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/day_count.dart';
import '../providers/journal_providers.dart';

/// A grayscale writing heatmap: one column per week, one square per day.
///
/// It answers one question — "when did I actually write?" — without scores,
/// badges or streaks. Density is the only channel, and it stays in the same
/// grayscale ramp as the rest of the app (no coloured calendar).
class WritingHeatmap extends ConsumerWidget {
  const WritingHeatmap({this.weeks = 24, super.key});

  final int weeks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final start = _startOfWindow(today);
    final counts = ref.watch(dayCountsSinceProvider(start.toIso()));
    final palette = context.palette;
    final text = context.text;
    final l10n = context.l10n;

    final byDate = <String, int>{
      for (final item in counts.value ?? const <DayCount>[])
        item.date.toIso(): item.count,
    };
    final activeDays = byDate.values.where((count) => count > 0).length;

    const cell = 8.0;
    const gap = 3.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.heatmapTitle,
                style: text.caption.copyWith(
                  color: palette.textSecondary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            Text(
              l10n.entryCount(activeDays),
              style: text.caption.copyWith(color: palette.textMuted),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s3),
        Semantics(
          label: l10n.heatmapSemantics(activeDays, weeks),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  for (var weekday = 1; weekday <= 7; weekday++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: gap),
                      child: SizedBox(
                        height: cell,
                        child: Text(
                          _weekdayMark(context, weekday),
                          style: text.micro.copyWith(
                            height: 1,
                            color: palette.textMuted,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: AppSpacing.s1),
              Expanded(
                child: Row(
                  children: [
                    for (var week = 0; week < weeks; week++)
                      Padding(
                        padding: const EdgeInsets.only(right: gap),
                        child: Column(
                          children: [
                            for (var weekday = 1; weekday <= 7; weekday++)
                              _HeatCell(
                                size: cell,
                                count:
                                    byDate[_dayOf(
                                      week,
                                      weekday,
                                      start,
                                    ).toIso()] ??
                                    0,
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s2),
        Row(
          children: [
            Text(
              l10n.heatmapLess,
              style: text.caption.copyWith(color: palette.textMuted),
            ),
            const SizedBox(width: AppSpacing.s1),
            for (final level in const <int>[0, 1, 2, 3])
              Padding(
                padding: const EdgeInsets.only(right: 3),
                child: _HeatCell(size: 8, count: level),
              ),
            const SizedBox(width: 2),
            Text(
              l10n.heatmapMore,
              style: text.caption.copyWith(color: palette.textMuted),
            ),
          ],
        ),
      ],
    );
  }

  LocalDate _startOfWindow(LocalDate today) {
    // End on the Sunday of the current week so the last column is complete.
    final weekday = today.toDateTime().weekday;
    final end = today.addDays(7 - weekday);
    return end.addDays(-(weeks * 7 - 1));
  }

  LocalDate _dayOf(int week, int weekday, LocalDate start) {
    return start.addDays(week * 7 + weekday - 1);
  }

  String _weekdayMark(BuildContext context, int weekday) {
    final l10n = context.l10n;
    return switch (weekday) {
      1 => l10n.weekdayShortMon,
      3 => l10n.weekdayShortWed,
      5 => l10n.weekdayShortFri,
      7 => l10n.weekdayShortSun,
      _ => '',
    };
  }
}

class _HeatCell extends StatelessWidget {
  const _HeatCell({required this.size, required this.count});

  final double size;
  final int count;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    // Ink steps (design.md §2.2): border (none) → textMuted (1) →
    // textSecondary (2–3) → textPrimary (4+). Density, never hue.
    final color = switch (count) {
      0 => palette.border,
      1 => palette.textMuted,
      2 || 3 => palette.textSecondary,
      _ => palette.textPrimary,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}
