/// 「第 N 天」— the ordinal of a writing day: how many distinct attribution
/// dates exist up to and including it (design.md §4.1). A statement of fact,
/// rendered as grey caption text — never a badge, never an icon.
class WritingDayOrdinal {
  const WritingDayOrdinal(this.value);

  final int value;

  /// Milestone days get the small ink chip (design.md §2.2): day 100 / 365.
  bool get isMilestone => value == 100 || value == 365;
}
