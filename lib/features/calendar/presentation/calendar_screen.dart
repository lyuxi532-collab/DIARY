import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design_system/icons.dart';
import '../../../core/design_system/radius.dart';
import '../../../core/design_system/spacing.dart';
import '../../../core/design_system/theme.dart';
import '../../../core/di.dart';
import '../../../core/utils/date_labels.dart';
import '../../../core/utils/local_date.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/page_chrome.dart';
import '../data/holidays.dart';
import '../../journal/domain/day_count.dart';
import '../../journal/presentation/providers/journal_providers.dart';
import '../../journal/presentation/widgets/entry_actions.dart';
import '../../journal/presentation/widgets/entry_tiles.dart';
import '../../today/presentation/today_screen.dart';

/// Month currently shown in the calendar grid.
class CalendarMonthNotifier extends Notifier<LocalDate> {
  @override
  LocalDate build() => monthStart(ref.watch(todayProvider), 0);

  void shift(int months) {
    final next = monthStart(state, months);
    state = next;
    // The preview must never show a day outside the visible grid.
    final current = ref.read(selectedDayProvider);
    final day = current.day.clamp(1, daysInMonth(next.year, next.month));
    ref
        .read(selectedDayProvider.notifier)
        .select(LocalDate(next.year, next.month, day));
  }

  void goTo(LocalDate date) {
    state = LocalDate(date.year, date.month, 1);
  }
}

final calendarMonthProvider =
    NotifierProvider<CalendarMonthNotifier, LocalDate>(
      CalendarMonthNotifier.new,
    );

/// Day whose entries are shown under the grid.
class SelectedDayNotifier extends Notifier<LocalDate> {
  @override
  LocalDate build() => ref.watch(todayProvider);

  void select(LocalDate date) => state = date;
}

final selectedDayProvider = NotifierProvider<SelectedDayNotifier, LocalDate>(
  SelectedDayNotifier.new,
);

/// Calendar (PRD §6.4): a date *locator* with a light preview of the day, not a
/// second copy of the Today feed.
class CalendarScreen extends ConsumerWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(calendarMonthProvider);
    final selected = ref.watch(selectedDayProvider);
    final counts = ref.watch(
      monthCountsProvider(MonthArg(month.year, month.month)),
    );
    final l10n = context.l10n;
    final palette = context.palette;
    final text = context.text;
    final labels = DateLabels.of(context);
    final today = ref.watch(todayProvider);

    final countsByDay = <int, int>{
      for (final item in counts.value ?? const <DayCount>[])
        if (item.date.year == month.year && item.date.month == month.month)
          item.date.day: item.count,
    };
    final monthTotal =
        counts.value?.fold<int>(0, (sum, c) => sum + c.count) ?? 0;
    final monthDays = counts.value?.where((c) => c.count > 0).length ?? 0;
    final dayEntries = ref.watch(entriesOnDateProvider(selected.toIso()));

    void selectDay(LocalDate date) {
      ref.read(selectedDayProvider.notifier).select(date);
      if (date.month != month.month || date.year != month.year) {
        ref.read(calendarMonthProvider.notifier).goTo(date);
      }
    }

    void writeForDay(LocalDate date) {
      ref.read(selectedDayProvider.notifier).select(date);
      createEntry(context, ref, date: date);
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageInset,
            0,
            AppSpacing.pageInset,
            96,
          ),
          children: [
            AppPageHeader(onSearch: () => context.push('/search')),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  l10n.monthTitle(month.year, month.month),
                  style: text.section.copyWith(color: palette.textPrimary),
                ),
                const Spacer(),
                AppIconButton(
                  icon: AppIcons.previous,
                  semanticLabel: l10n.calendarPreviousMonth,
                  onPressed: () =>
                      ref.read(calendarMonthProvider.notifier).shift(-1),
                ),
                AppIconButton(
                  icon: AppIcons.next,
                  semanticLabel: l10n.calendarNextMonth,
                  onPressed: () =>
                      ref.read(calendarMonthProvider.notifier).shift(1),
                ),
                const SizedBox(width: AppSpacing.s1),
                _TodayChip(
                  label: l10n.calendarToday,
                  onTap: () {
                    ref.read(calendarMonthProvider.notifier).goTo(today);
                    ref.read(selectedDayProvider.notifier).select(today);
                  },
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s2),
            Text(
              l10n.calendarStats(monthTotal, monthDays),
              style: text.caption.copyWith(color: palette.textMuted),
            ),
            const SizedBox(height: AppSpacing.s3),
            const WeekdayHeader(),
            const SizedBox(height: AppSpacing.s1),
            GestureDetector(
              onHorizontalDragEnd: (details) {
                final velocity = details.primaryVelocity ?? 0;
                if (velocity.abs() < 120) {
                  return;
                }
                ref
                    .read(calendarMonthProvider.notifier)
                    .shift(velocity > 0 ? -1 : 1);
              },
              child: CalendarGrid(
                month: month,
                selected: selected,
                today: today,
                countsByDay: countsByDay,
                onSelect: selectDay,
                onLongPress: writeForDay,
              ),
            ),
            const SizedBox(height: AppSpacing.s2),
            Row(
              children: [
                _LegendDot(label: l10n.calendarLegendEntries),
                const SizedBox(width: AppSpacing.s3),
                _LegendBadge(label: l10n.calendarLegendHoliday),
              ],
            ),
            const SizedBox(height: AppSpacing.s3),
            Row(
              children: [
                Expanded(
                  child: Text(
                    [
                      l10n.todayHeaderDay(
                        selected.month,
                        selected.day,
                        labels.weekday(selected.toDateTime(), context),
                      ),
                      if (holidayFor(selected.toIso()) != null)
                        holidayFor(selected.toIso())!.name,
                    ].join(' · '),
                    style: text.small.copyWith(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  dayEntries.maybeWhen(
                    data: (items) => l10n.entryCount(items.length),
                    orElse: () => '',
                  ),
                  style: text.caption.copyWith(color: palette.textMuted),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s2),
            dayEntries.when(
              loading: () => const SizedBox(height: 56),
              error: (error, stack) => AppErrorState(
                title: l10n.errorUnknown,
                body: l10n.errorPersist,
                retryLabel: l10n.actionRetry,
                onRetry: () =>
                    ref.invalidate(entriesOnDateProvider(selected.toIso())),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.s3,
                    ),
                    child: Text(
                      l10n.calendarNoEntries,
                      style: text.small.copyWith(color: palette.textMuted),
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final entry in items)
                      EntryRowTile(
                        entry: entry,
                        showDate: false,
                        onTap: () => context.push('/entry/${entry.id}'),
                        onLongPress: (position) => showEntryActions(
                          context,
                          ref,
                          entry,
                          position: position,
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.s2),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton(
                label: l10n.calendarWriteForDay,
                icon: AppIcons.add,
                variant: AppButtonVariant.ghost,
                onPressed: () => createEntry(context, ref, date: selected),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TodayChip extends StatelessWidget {
  const _TodayChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      label: label,
      child: PressableChip(
        label: label,
        onTap: onTap,
        background: palette.bgSurface,
      ),
    );
  }
}

class PressableChip extends StatelessWidget {
  const PressableChip({
    required this.label,
    required this.onTap,
    required this.background,
    super.key,
  });

  final String label;
  final VoidCallback onTap;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.all8,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: background,
          borderRadius: AppRadius.all8,
        ),
        child: Text(
          label,
          style: context.text.small.copyWith(
            color: context.palette.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class WeekdayHeader extends StatelessWidget {
  const WeekdayHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final labels = shortWeekdays(context);
    final palette = context.palette;
    return Row(
      children: [
        for (final label in labels)
          Expanded(
            child: Center(
              child: Text(
                label,
                style: context.text.caption.copyWith(color: palette.textMuted),
              ),
            ),
          ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 3,
          height: 3,
          decoration: BoxDecoration(
            color: palette.textMuted,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: context.text.caption.copyWith(color: palette.textMuted),
        ),
      ],
    );
  }
}

class _LegendBadge extends StatelessWidget {
  const _LegendBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '休',
          style: context.text.micro.copyWith(
            color: palette.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: context.text.caption.copyWith(color: palette.textMuted),
        ),
      ],
    );
  }
}

/// Month grid: no outer border, no cell lines — separation comes from spacing
/// and the state of each day, which keeps it from looking like a spreadsheet.
class CalendarGrid extends StatelessWidget {
  const CalendarGrid({
    required this.month,
    required this.selected,
    required this.today,
    required this.countsByDay,
    required this.onSelect,
    required this.onLongPress,
    super.key,
  });

  final LocalDate month;
  final LocalDate selected;
  final LocalDate today;
  final Map<int, int> countsByDay;
  final ValueChanged<LocalDate> onSelect;
  final ValueChanged<LocalDate> onLongPress;

  @override
  Widget build(BuildContext context) {
    final leading = DateTime(month.year, month.month, 1).weekday - 1;
    final totalDays = daysInMonth(month.year, month.month);
    final cells = <Widget>[
      for (var i = 0; i < leading; i++) const _EmptyCell(),
      for (var day = 1; day <= totalDays; day++)
        _CalendarCell(
          date: LocalDate(month.year, month.month, day),
          isToday: LocalDate(month.year, month.month, day).isSameDay(today),
          isSelected: LocalDate(
            month.year,
            month.month,
            day,
          ).isSameDay(selected),
          entryCount: countsByDay[day] ?? 0,
          holiday: holidayFor(LocalDate(month.year, month.month, day).toIso()),
          onTap: () => onSelect(LocalDate(month.year, month.month, day)),
          onLongPress: () =>
              onLongPress(LocalDate(month.year, month.month, day)),
        ),
    ];
    while (cells.length % 7 != 0 || cells.length < 42) {
      cells.add(const _EmptyCell());
    }
    final rows = cells.length ~/ 7;

    return Column(
      children: [
        for (var row = 0; row < rows; row++)
          Row(
            children: [
              for (var column = 0; column < 7; column++)
                Expanded(child: cells[row * 7 + column]),
            ],
          ),
      ],
    );
  }
}

class _EmptyCell extends StatelessWidget {
  const _EmptyCell();

  @override
  Widget build(BuildContext context) => const SizedBox(height: 42);
}

class _CalendarCell extends StatelessWidget {
  const _CalendarCell({
    required this.date,
    required this.isToday,
    required this.isSelected,
    required this.entryCount,
    required this.holiday,
    required this.onTap,
    required this.onLongPress,
  });

  final LocalDate date;
  final bool isToday;
  final bool isSelected;
  final int entryCount;
  final HolidayInfo? holiday;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final hasEntries = entryCount > 0;
    final label = [
      '${date.year} ${date.month} ${date.day}',
      if (holiday != null) holiday!.name,
    ].join(' ');

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: InkResponse(
        onTap: onTap,
        onLongPress: onLongPress,
        radius: 24,
        child: SizedBox(
          height: 42,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected ? palette.accent : Colors.transparent,
                      shape: BoxShape.circle,
                      border: isToday && !isSelected
                          ? Border.all(color: palette.textSecondary, width: 1)
                          : null,
                    ),
                    child: Text(
                      '${date.day}',
                      style: text.small.copyWith(
                        color: isSelected
                            ? palette.onAccent
                            : palette.textPrimary,
                        fontWeight: isSelected || isToday
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                  if (holiday != null)
                    PositionedDirectional(
                      top: -2,
                      end: -2,
                      child: Text(
                        '休',
                        style: text.micro.copyWith(
                          color: isSelected
                              ? palette.onAccent
                              : palette.textSecondary,
                          height: 1,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              SizedBox(
                height: 4,
                child: hasEntries
                    ? Center(
                        child: Container(
                          width: 3,
                          height: 3,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? palette.onAccent
                                : palette.textMuted,
                            shape: BoxShape.circle,
                          ),
                        ),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
