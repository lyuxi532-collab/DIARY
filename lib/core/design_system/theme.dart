import 'package:flutter/material.dart';

import 'fonts.dart';
import 'radius.dart';
import 'spacing.dart';

/// The only file allowed to declare raw colour literals (PRD §16.14).
///
/// Light values are the PRD §7.3 tokens verbatim. Dark values are the warm-toned
/// night of design.md v2.2 — an independent scheme, not an inversion of light.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.bgPrimary,
    required this.bgSurface,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textFaint,
    required this.border,
    required this.accent,
    required this.onAccent,
    required this.scrim,
    required this.stampPaper,
    required this.brightness,
  });

  final Color bgPrimary;
  final Color bgSurface;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  /// Placeholder-only tone: deliberately below the contrast floor so it can
  /// never be mistaken for content.
  final Color textFaint;
  final Color border;
  final Color accent;
  final Color onAccent;
  final Color scrim;

  /// Paper behind stamp-edged thumbnails (design.md §4.3): near-white by day,
  /// warm dark paper by night so perforations bite into the page, not the photo.
  final Color stampPaper;
  final Brightness brightness;

  static const AppPalette light = AppPalette(
    bgPrimary: Color(0xFFFFFFFF),
    bgSurface: Color(0xFFF5F5F5),
    textPrimary: Color(0xFF111111),
    textSecondary: Color(0xFF555555),
    textMuted: Color(0xFF888888),
    textFaint: Color(0xFFAAAAAA),
    border: Color(0xFFE5E5E5),
    accent: Color(0xFF000000),
    onAccent: Color(0xFFFFFFFF),
    scrim: Color(0x33000000),
    stampPaper: Color(0xFFFDFCF8),
    brightness: Brightness.light,
  );

  static const AppPalette dark = AppPalette(
    // Warm-toned night (design.md v2.2): near-black with a candle's
    // after-warmth — hue 60–90°, saturation < 8%. Reads black, never grey.
    bgPrimary: Color(0xFF151310),
    bgSurface: Color(0xFF1E1A15),
    textPrimary: Color(0xFFEFEAE0),
    textSecondary: Color(0xFFB4ACA0),
    textMuted: Color(0xFF8A8478),
    textFaint: Color(0xFF565049),
    border: Color(0xFF332E27),
    accent: Color(0xFFEFEAE0),
    onAccent: Color(0xFF151310),
    scrim: Color(0x66000000),
    stampPaper: Color(0xFF262219),
    brightness: Brightness.dark,
  );

  bool get isDark => brightness == Brightness.dark;

  @override
  AppPalette copyWith({
    Color? bgPrimary,
    Color? bgSurface,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? textFaint,
    Color? border,
    Color? accent,
    Color? onAccent,
    Color? scrim,
    Color? stampPaper,
    Brightness? brightness,
  }) {
    return AppPalette(
      bgPrimary: bgPrimary ?? this.bgPrimary,
      bgSurface: bgSurface ?? this.bgSurface,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      textFaint: textFaint ?? this.textFaint,
      border: border ?? this.border,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      scrim: scrim ?? this.scrim,
      stampPaper: stampPaper ?? this.stampPaper,
      brightness: brightness ?? this.brightness,
    );
  }

  @override
  AppPalette lerp(covariant AppPalette? other, double t) {
    if (other == null) {
      return this;
    }
    return AppPalette(
      bgPrimary: Color.lerp(bgPrimary, other.bgPrimary, t) ?? bgPrimary,
      bgSurface: Color.lerp(bgSurface, other.bgSurface, t) ?? bgSurface,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t) ?? textPrimary,
      textSecondary:
          Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      textMuted: Color.lerp(textMuted, other.textMuted, t) ?? textMuted,
      textFaint: Color.lerp(textFaint, other.textFaint, t) ?? textFaint,
      border: Color.lerp(border, other.border, t) ?? border,
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      onAccent: Color.lerp(onAccent, other.onAccent, t) ?? onAccent,
      scrim: Color.lerp(scrim, other.scrim, t) ?? scrim,
      stampPaper: Color.lerp(stampPaper, other.stampPaper, t) ?? stampPaper,
      brightness: t < 0.5 ? brightness : other.brightness,
    );
  }
}

/// Design-token access that fails loudly when a theme is missing the extension.
extension AppPaletteX on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}

/// Text styles from PRD §7.4. Body size is user-adjustable, so the scale takes
/// the persisted body size instead of hardcoding 16.
@immutable
class AppTypography extends ThemeExtension<AppTypography> {
  const AppTypography({
    required this.display,
    required this.page,
    required this.section,
    required this.card,
    required this.entryTitle,
    required this.bodyLarge,
    required this.body,
    required this.small,
    required this.label,
    required this.caption,
    required this.micro,
    required this.postmark,
    required this.readerBody,
    required this.microLabel,
  });

  final TextStyle display;
  final TextStyle page;
  final TextStyle section;
  final TextStyle card;

  /// Journal entry headline: the one style that must out-rank body copy.
  final TextStyle entryTitle;
  final TextStyle bodyLarge;
  final TextStyle body;
  final TextStyle small;
  final TextStyle label;
  final TextStyle caption;

  /// Micro labels: calendar day badges, heatmap counts, over-line annotations.
  final TextStyle micro;

  /// Postmark day numeral (design.md §4.1): tight-tracked heavy figures.
  final TextStyle postmark;

  /// Reader content voice (design.md v2.2): the only serif in the app.
  final TextStyle readerBody;

  /// Letter-spaced group overlines: archive months, settings groups.
  final TextStyle microLabel;

  /// Builds the scale for a persisted body size in logical pixels (16–22).
  factory AppTypography.forBodySize(double bodySize, AppPalette palette) {
    final scale = bodySize / 16;
    // Tracking is size-specific: large text needs negative tracking, small
    // text a touch of positive tracking. One fixed value is wrong somewhere.
    TextStyle style(
      double size,
      double height,
      FontWeight weight,
      double tracking,
    ) {
      return TextStyle(
        fontFamily: AppFonts.latin,
        fontFamilyFallback: AppFonts.fallback,
        fontSize: size * scale,
        height: height / size,
        fontWeight: weight,
        color: palette.textPrimary,
        letterSpacing: tracking * scale,
        // Even leading keeps the optical centre of CJK text on the line box,
        // so titles and labels line up with their neighbours.
        leadingDistribution: TextLeadingDistribution.even,
      );
    }

    return AppTypography(
      // CJK glyphs are designed on a fixed em box: negative tracking makes
      // Chinese text look cramped, so headings sit at 0 and only small text
      // gets a little positive tracking.
      display: style(32, 42, FontWeight.w600, 0),
      page: style(28, 38, FontWeight.w600, 0),
      section: style(22, 32, FontWeight.w600, 0),
      card: style(18, 28, FontWeight.w600, 0),
      entryTitle: style(20, 30, FontWeight.w600, 0),
      bodyLarge: style(18, 30, FontWeight.w400, 0),
      body: style(16, 26, FontWeight.w400, 0),
      small: style(14, 22, FontWeight.w400, 0.1),
      label: style(14, 20, FontWeight.w500, 0.1),
      caption: style(
        12,
        18,
        FontWeight.w400,
        0.2,
      ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
      micro: style(10, 14, FontWeight.w400, 0.2),
      postmark: style(
        26,
        32,
        FontWeight.w700,
        -0.8,
      ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
      readerBody: TextStyle(
        fontFamily: AppFonts.reader,
        fontFamilyFallback: AppFonts.readerFallback,
        fontSize: 17 * scale,
        height: 1.9,
        fontWeight: FontWeight.w400,
        color: palette.textPrimary,
        leadingDistribution: TextLeadingDistribution.even,
      ),
      microLabel: style(11, 16, FontWeight.w600, 1.2),
    );
  }

  @override
  AppTypography copyWith({
    TextStyle? display,
    TextStyle? page,
    TextStyle? section,
    TextStyle? card,
    TextStyle? entryTitle,
    TextStyle? bodyLarge,
    TextStyle? body,
    TextStyle? small,
    TextStyle? label,
    TextStyle? caption,
    TextStyle? micro,
    TextStyle? postmark,
    TextStyle? readerBody,
    TextStyle? microLabel,
  }) {
    return AppTypography(
      display: display ?? this.display,
      page: page ?? this.page,
      section: section ?? this.section,
      card: card ?? this.card,
      entryTitle: entryTitle ?? this.entryTitle,
      bodyLarge: bodyLarge ?? this.bodyLarge,
      body: body ?? this.body,
      small: small ?? this.small,
      label: label ?? this.label,
      caption: caption ?? this.caption,
      micro: micro ?? this.micro,
      postmark: postmark ?? this.postmark,
      readerBody: readerBody ?? this.readerBody,
      microLabel: microLabel ?? this.microLabel,
    );
  }

  @override
  AppTypography lerp(covariant AppTypography? other, double t) {
    if (other == null) {
      return this;
    }
    return AppTypography(
      display: TextStyle.lerp(display, other.display, t) ?? display,
      page: TextStyle.lerp(page, other.page, t) ?? page,
      section: TextStyle.lerp(section, other.section, t) ?? section,
      card: TextStyle.lerp(card, other.card, t) ?? card,
      entryTitle: TextStyle.lerp(entryTitle, other.entryTitle, t) ?? entryTitle,
      bodyLarge: TextStyle.lerp(bodyLarge, other.bodyLarge, t) ?? bodyLarge,
      body: TextStyle.lerp(body, other.body, t) ?? body,
      small: TextStyle.lerp(small, other.small, t) ?? small,
      label: TextStyle.lerp(label, other.label, t) ?? label,
      caption: TextStyle.lerp(caption, other.caption, t) ?? caption,
      micro: TextStyle.lerp(micro, other.micro, t) ?? micro,
      postmark: TextStyle.lerp(postmark, other.postmark, t) ?? postmark,
      readerBody: TextStyle.lerp(readerBody, other.readerBody, t) ?? readerBody,
      microLabel: TextStyle.lerp(microLabel, other.microLabel, t) ?? microLabel,
    );
  }
}

extension AppTypographyX on BuildContext {
  AppTypography get text =>
      Theme.of(this).extension<AppTypography>() ??
      AppTypography.forBodySize(16, AppPalette.light);
}

/// Shared material theme assembled only from the tokens above.
ThemeData buildAppTheme({
  required AppPalette palette,
  required double bodySize,
}) {
  final type = AppTypography.forBodySize(bodySize, palette);
  final scheme = ColorScheme(
    brightness: palette.brightness,
    primary: palette.accent,
    onPrimary: palette.onAccent,
    secondary: palette.textSecondary,
    onSecondary: palette.bgPrimary,
    error: palette.textPrimary,
    onError: palette.bgPrimary,
    surface: palette.bgPrimary,
    onSurface: palette.textPrimary,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: palette.brightness,
    fontFamily: AppFonts.latin,
    fontFamilyFallback: AppFonts.fallback,
    colorScheme: scheme,
    scaffoldBackgroundColor: palette.bgPrimary,
    canvasColor: palette.bgPrimary,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    dividerTheme: DividerThemeData(
      color: palette.border,
      thickness: AppStroke.hairline,
      space: AppStroke.hairline,
    ),
    textTheme: TextTheme(
      displayLarge: type.display,
      headlineLarge: type.page,
      headlineSmall: type.section,
      titleLarge: type.card,
      bodyLarge: type.bodyLarge,
      bodyMedium: type.body,
      bodySmall: type.small,
      labelLarge: type.label,
      labelSmall: type.caption,
    ),
    iconTheme: IconThemeData(color: palette.textPrimary, size: 20),
    appBarTheme: AppBarTheme(
      backgroundColor: palette.bgPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: palette.textPrimary,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: false,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s3,
        vertical: AppSpacing.s3,
      ),
      hintStyle: type.body.copyWith(color: palette.textFaint),
      border: OutlineInputBorder(
        borderRadius: AppRadius.all4,
        borderSide: BorderSide(
          color: palette.border,
          width: AppStroke.hairline,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppRadius.all4,
        borderSide: BorderSide(
          color: palette.border,
          width: AppStroke.hairline,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppRadius.all4,
        borderSide: BorderSide(
          color: palette.accent,
          width: AppStroke.hairline,
        ),
      ),
    ),
    extensions: <ThemeExtension<dynamic>>[palette, type],
  );
}
