/// A calendar day without time-of-day or timezone ambiguity.
///
/// `local_date` in the database is exactly this string: `YYYY-MM-DD`. Keeping it
/// as a value object stops accidental mixing of UTC timestamps and local days.
class LocalDate implements Comparable<LocalDate> {
  const LocalDate(this.year, this.month, this.day);

  factory LocalDate.fromDateTime(DateTime dateTime) {
    final local = dateTime.isUtc ? dateTime.toLocal() : dateTime;
    return LocalDate(local.year, local.month, local.day);
  }

  factory LocalDate.parse(String value) {
    final parts = value.split('-');
    if (parts.length != 3) {
      throw FormatException('Not an ISO local date: $value');
    }
    return LocalDate(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  /// Parses a stored value, falling back to the epoch day on corrupt data
  /// instead of throwing inside a list builder.
  factory LocalDate.parseOrEpoch(String value) {
    try {
      return LocalDate.parse(value);
    } on FormatException {
      return const LocalDate(1970, 1, 1);
    }
  }

  final int year;
  final int month;
  final int day;

  String toIso() {
    final m = month.toString().padLeft(2, '0');
    final d = day.toString().padLeft(2, '0');
    return '$year-$m-$d';
  }

  DateTime toDateTime() => DateTime(year, month, day);

  LocalDate addDays(int days) =>
      LocalDate.fromDateTime(toDateTime().add(Duration(days: days)));

  LocalDate firstDayOfMonth() => LocalDate(year, month, 1);

  bool isSameDay(LocalDate other) =>
      year == other.year && month == other.month && day == other.day;

  @override
  int compareTo(LocalDate other) {
    if (year != other.year) {
      return year.compareTo(other.year);
    }
    if (month != other.month) {
      return month.compareTo(other.month);
    }
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) =>
      other is LocalDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => toIso();
}

/// First day of a month, n months away from [anchor].
LocalDate monthStart(LocalDate anchor, int monthDelta) {
  final total = anchor.year * 12 + (anchor.month - 1) + monthDelta;
  final year = total ~/ 12;
  final month = total % 12 + 1;
  return LocalDate(year, month, 1);
}

int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

/// Monday-first weekday index (1 = Monday … 7 = Sunday), matching the design's
/// calendar header order 一 二 三 四 五 六 日.
int mondayFirstWeekday(DateTime dateTime) => dateTime.weekday;
