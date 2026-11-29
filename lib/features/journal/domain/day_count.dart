import '../../../core/utils/local_date.dart';

/// How many entries belong to one calendar day (calendar dots).
class DayCount {
  const DayCount({required this.date, required this.count});

  final LocalDate date;
  final int count;
}
