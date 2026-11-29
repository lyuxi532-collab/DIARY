/// The one place the font family names live.
///
/// PRD §7.4 asks for a designed Latin face next to Noto Sans SC. We bundle
/// Roboto Flex (SIL OFL, variable: wght/wdth/opsz/GRAD/slnt) and keep Chinese on
/// the platform CJK face through [fallback]: shipping a Latin-only file as the
/// sole family would leave Chinese to an unpredictable default.
///
/// Google Sans Flex itself is a Google brand typeface and is not licensed for
/// redistribution in a third-party app, so Roboto Flex — same Flex axis model,
/// legally shippable — stands in for it.
abstract final class AppFonts {
  /// Bundled Latin + numerals.
  static const String latin = 'Roboto Flex';

  /// Per-script cascade, resolved in order by the engine.
  static const List<String> fallback = <String>[
    'Noto Sans SC',
    'Noto Sans CJK SC',
    'Source Han Sans SC',
    'PingFang SC',
    'Microsoft YaHei',
    'sans-serif',
  ];

  /// Serif content voice, Reader only (design.md v2.2). The subsetted Noto
  /// Serif SC asset lands with the reader migration; until then the platform
  /// serif face carries the style so the voice never silently goes sans.
  static const String reader = 'Noto Serif SC';

  static const List<String> readerFallback = <String>[
    'Source Han Serif SC',
    'Noto Serif CJK SC',
    'SimSun',
    'serif',
  ];
}
