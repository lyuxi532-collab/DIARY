import 'package:forui/forui.dart';

import 'theme.dart';

/// Bridges the app's monochrome tokens to Forui.
///
/// Forui ships a neutral greyscale theme, which is very close to this app's
/// palette. We start from that and keep Forui's own component styles, so the
/// library's spacing/state behaviour arrives intact instead of being
/// half-overridden. Widgets that need the app's exact ink/border still read
/// [AppPalette] directly.
FThemeData buildForuiTheme(AppPalette palette) {
  return palette.isDark
      ? FTheme.neutral.dark.touch
      : FTheme.neutral.light.touch;
}
