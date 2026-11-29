import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../l10n/l10n.dart';

/// All human-facing date strings go through here so formatting follows the
/// active locale instead of hardcoded patterns.
class DateLabels {
  DateLabels(this.locale);

  factory DateLabels.of(BuildContext context) {
    return DateLabels(Localizations.localeOf(context).languageCode);
  }

  final String locale;

  String weekday(DateTime dateTime, BuildContext context) {
    final l10n = context.l10n;
    return switch (dateTime.weekday) {
      DateTime.monday => l10n.weekdayMon,
      DateTime.tuesday => l10n.weekdayTue,
      DateTime.wednesday => l10n.weekdayWed,
      DateTime.thursday => l10n.weekdayThu,
      DateTime.friday => l10n.weekdayFri,
      DateTime.saturday => l10n.weekdaySat,
      _ => l10n.weekdaySun,
    };
  }

  String monthDay(DateTime dateTime) {
    return DateFormat.MMMd(locale).format(dateTime);
  }

  String monthDayWithWeekday(DateTime dateTime, BuildContext context) {
    return '${monthDay(dateTime)} ${weekday(dateTime, context)}';
  }

  String fullDate(DateTime dateTime) {
    return DateFormat.yMMMMd(locale).format(dateTime);
  }

  /// 24-hour clock; the app never shows seconds.
  String time(DateTime dateTime) => DateFormat.Hm(locale).format(dateTime);

  String yearMonth(int year, int month) {
    return DateFormat.yMMMM(locale).format(DateTime(year, month, 1));
  }

  String minuteStamp(DateTime dateTime) {
    return '${monthDay(dateTime)} ${time(dateTime)}';
  }
}

/// Short weekday headers for the calendar grid, index 0 = Monday.
List<String> shortWeekdays(BuildContext context) {
  final l10n = context.l10n;
  return <String>[
    l10n.weekdayShortMon,
    l10n.weekdayShortTue,
    l10n.weekdayShortWed,
    l10n.weekdayShortThu,
    l10n.weekdayShortFri,
    l10n.weekdayShortSat,
    l10n.weekdayShortSun,
  ];
}

/// Human-readable byte size for the storage line in Settings.
String formatBytes(int bytes) {
  if (bytes < 1024) {
    return '$bytes B';
  }
  final kb = bytes / 1024;
  if (kb < 1024) {
    return '${kb.toStringAsFixed(0)} KB';
  }
  final mb = kb / 1024;
  if (mb < 1024) {
    return '${mb.toStringAsFixed(1)} MB';
  }
  return '${(mb / 1024).toStringAsFixed(1)} GB';
}
