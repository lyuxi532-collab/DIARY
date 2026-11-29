/// 法定节假日（仅「休」的日期，不含调休上班日）。
///
/// 来源：国务院办公厅历年节假日安排。2027 年为按农历推算的预计日期，
/// 官方公布后需更新；数据是纯静态表，不依赖网络。
library;

enum HolidayKind { rest }

class HolidayInfo {
  const HolidayInfo(this.name, {this.kind = HolidayKind.rest});

  final String name;
  final HolidayKind kind;
}

const Map<String, HolidayInfo> statutoryHolidays = <String, HolidayInfo>{
  // ---------------- 2025 ----------------
  '2025-01-01': HolidayInfo('元旦'),
  '2025-01-28': HolidayInfo('除夕'),
  '2025-01-29': HolidayInfo('春节'),
  '2025-01-30': HolidayInfo('春节'),
  '2025-01-31': HolidayInfo('春节'),
  '2025-02-01': HolidayInfo('春节'),
  '2025-02-02': HolidayInfo('春节'),
  '2025-02-03': HolidayInfo('春节'),
  '2025-02-04': HolidayInfo('春节'),
  '2025-04-04': HolidayInfo('清明'),
  '2025-04-05': HolidayInfo('清明'),
  '2025-04-06': HolidayInfo('清明'),
  '2025-05-01': HolidayInfo('劳动节'),
  '2025-05-02': HolidayInfo('劳动节'),
  '2025-05-03': HolidayInfo('劳动节'),
  '2025-05-04': HolidayInfo('劳动节'),
  '2025-05-05': HolidayInfo('劳动节'),
  '2025-05-31': HolidayInfo('端午'),
  '2025-06-01': HolidayInfo('端午'),
  '2025-06-02': HolidayInfo('端午'),
  '2025-10-01': HolidayInfo('国庆'),
  '2025-10-02': HolidayInfo('国庆'),
  '2025-10-03': HolidayInfo('国庆'),
  '2025-10-04': HolidayInfo('国庆'),
  '2025-10-05': HolidayInfo('国庆'),
  '2025-10-06': HolidayInfo('中秋'),
  '2025-10-07': HolidayInfo('国庆'),
  '2025-10-08': HolidayInfo('国庆'),

  // ---------------- 2026 ----------------
  '2026-01-01': HolidayInfo('元旦'),
  '2026-01-02': HolidayInfo('元旦'),
  '2026-01-03': HolidayInfo('元旦'),
  '2026-02-15': HolidayInfo('春节'),
  '2026-02-16': HolidayInfo('除夕'),
  '2026-02-17': HolidayInfo('春节'),
  '2026-02-18': HolidayInfo('春节'),
  '2026-02-19': HolidayInfo('春节'),
  '2026-02-20': HolidayInfo('春节'),
  '2026-02-21': HolidayInfo('春节'),
  '2026-04-04': HolidayInfo('清明'),
  '2026-04-05': HolidayInfo('清明'),
  '2026-04-06': HolidayInfo('清明'),
  '2026-05-01': HolidayInfo('劳动节'),
  '2026-05-02': HolidayInfo('劳动节'),
  '2026-05-03': HolidayInfo('劳动节'),
  '2026-05-04': HolidayInfo('劳动节'),
  '2026-05-05': HolidayInfo('劳动节'),
  '2026-06-19': HolidayInfo('端午'),
  '2026-06-20': HolidayInfo('端午'),
  '2026-06-21': HolidayInfo('端午'),
  '2026-09-25': HolidayInfo('中秋'),
  '2026-09-26': HolidayInfo('中秋'),
  '2026-09-27': HolidayInfo('中秋'),
  '2026-10-01': HolidayInfo('国庆'),
  '2026-10-02': HolidayInfo('国庆'),
  '2026-10-03': HolidayInfo('国庆'),
  '2026-10-04': HolidayInfo('国庆'),
  '2026-10-05': HolidayInfo('国庆'),
  '2026-10-06': HolidayInfo('国庆'),
  '2026-10-07': HolidayInfo('国庆'),

  // ---------------- 2027（预计，待官方公布后核对） ----------------
  '2027-01-01': HolidayInfo('元旦'),
  '2027-01-02': HolidayInfo('元旦'),
  '2027-01-03': HolidayInfo('元旦'),
  '2027-02-05': HolidayInfo('春节'),
  '2027-02-06': HolidayInfo('春节'),
  '2027-02-07': HolidayInfo('春节'),
  '2027-02-08': HolidayInfo('春节'),
  '2027-02-09': HolidayInfo('春节'),
  '2027-02-10': HolidayInfo('春节'),
  '2027-02-11': HolidayInfo('春节'),
  '2027-04-03': HolidayInfo('清明'),
  '2027-04-04': HolidayInfo('清明'),
  '2027-04-05': HolidayInfo('清明'),
  '2027-05-01': HolidayInfo('劳动节'),
  '2027-05-02': HolidayInfo('劳动节'),
  '2027-05-03': HolidayInfo('劳动节'),
  '2027-05-04': HolidayInfo('劳动节'),
  '2027-05-05': HolidayInfo('劳动节'),
  '2027-06-09': HolidayInfo('端午'),
  '2027-09-15': HolidayInfo('中秋'),
  '2027-10-01': HolidayInfo('国庆'),
  '2027-10-02': HolidayInfo('国庆'),
  '2027-10-03': HolidayInfo('国庆'),
  '2027-10-04': HolidayInfo('国庆'),
  '2027-10-05': HolidayInfo('国庆'),
  '2027-10-06': HolidayInfo('国庆'),
  '2027-10-07': HolidayInfo('国庆'),
};

HolidayInfo? holidayFor(String isoDate) => statutoryHolidays[isoDate];
