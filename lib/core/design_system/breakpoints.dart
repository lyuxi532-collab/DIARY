import 'package:flutter/material.dart' show Curves;
import 'package:flutter/widgets.dart';

/// Breakpoints from PRD §7.6. These are constraint thresholds, never device
/// checks — a 900px window is the same window on every platform.
abstract final class AppBreakpoints {
  static const double compact = 600;
  static const double medium = 840;
  static const double expanded = 1024;

  static bool isCompact(double width) => width < compact;
  static bool isMedium(double width) => width >= compact && width < expanded;
  static bool isExpanded(double width) => width >= expanded;
}

/// Motion tokens. Durations collapse to zero when the platform asks for
/// reduced motion, so the end state is always the same.
abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 120);
  static const Duration base = Duration(milliseconds: 180);
  static const Duration slow = Duration(milliseconds: 240);

  /// One easing curve for everything, so raw `Curves.*` never leaks into
  /// widgets and no two parts of the app ease differently.
  static const Curve enter = Curves.easeOutCubic;

  /// Returns [duration], or [Duration.zero] when animations are disabled.
  static Duration resolve(BuildContext context, Duration duration) {
    final disabled = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return disabled ? Duration.zero : duration;
  }
}
