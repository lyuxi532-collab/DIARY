import 'package:flutter/widgets.dart';

/// Radii from PRD §7.5: only 4 / 8 / 12, plus pill for small controls.
abstract final class AppRadius {
  static const Radius r1 = Radius.circular(4);
  static const Radius r2 = Radius.circular(8);
  static const Radius r3 = Radius.circular(12);

  static const BorderRadius all4 = BorderRadius.all(r1);
  static const BorderRadius all8 = BorderRadius.all(r2);
  static const BorderRadius all12 = BorderRadius.all(r3);

  /// Pills are reserved for the floating navigation and avatars.
  static const BorderRadius pill = BorderRadius.all(Radius.circular(999));
}

/// Line weights from PRD §7.5. Hierarchy comes from weight, not colour.
abstract final class AppStroke {
  static const double hairline = 1;
  static const double emphasis = 2;
}
