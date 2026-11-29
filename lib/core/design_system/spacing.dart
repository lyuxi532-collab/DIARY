/// 4pt spacing scale from PRD §7.5. Never invent an off-scale gap.
abstract final class AppSpacing {
  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 20;
  static const double s6 = 24;
  static const double s7 = 32;
  static const double s8 = 40;
  static const double s9 = 48;
  static const double s10 = 64;

  /// Horizontal page inset used by every scrolling screen.
  static const double pageInset = s4;

  /// Minimum single-tap target (PRD §7.7, accessibility floor).
  static const double minTapTarget = 44;

  /// Reading column limit on wide windows (PRD §7.5).
  static const double readingMaxWidth = 720;

  /// Editor content limit; long-form writing should not run edge to edge.
  static const double editorMaxWidth = 720;
}
