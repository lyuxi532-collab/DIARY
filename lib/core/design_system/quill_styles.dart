import 'package:flutter_quill/flutter_quill.dart';

import 'spacing.dart';
import 'theme.dart';

import 'package:flutter/widgets.dart';

/// Quill's block styles derived from the same tokens as the rest of the app, so
/// the editor never falls back to Quill's own grey Material theme.
///
/// [reader] switches to the serif content voice (design.md §3): the reading
/// state is the only place the app wears serif — editing stays sans, input is
/// work, reading is content.
DefaultStyles buildQuillStyles(BuildContext context, {bool reader = false}) {
  final palette = context.palette;
  final type = context.text;
  final body = reader ? type.readerBody : type.body;
  final baseSize = body.fontSize ?? 16;

  DefaultTextBlockStyle block(
    TextStyle style, {
    double vertical = AppSpacing.s2,
  }) {
    return DefaultTextBlockStyle(
      style,
      HorizontalSpacing.zero,
      VerticalSpacing(vertical, vertical),
      VerticalSpacing.zero,
      null,
    );
  }

  TextStyle heading(double factor, {double vertical = AppSpacing.s4}) {
    return body.copyWith(
      fontSize: baseSize * factor,
      height: 1.45,
      fontWeight: FontWeight.w600,
      color: palette.textPrimary,
    );
  }

  return DefaultStyles(
    paragraph: block(body.copyWith(color: palette.textPrimary)),
    h1: reader
        ? block(heading(1.5), vertical: AppSpacing.s4)
        : block(
            type.page.copyWith(color: palette.textPrimary),
            vertical: AppSpacing.s4,
          ),
    h2: reader
        ? block(heading(1.28), vertical: AppSpacing.s4)
        : block(
            type.section.copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w600,
            ),
            vertical: AppSpacing.s4,
          ),
    h3: reader
        ? block(heading(1.12), vertical: AppSpacing.s3)
        : block(
            type.card.copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w600,
            ),
            vertical: AppSpacing.s3,
          ),
    quote: block(
      reader
          ? body.copyWith(
              color: palette.textSecondary,
              fontStyle: FontStyle.italic,
            )
          : type.bodyLarge.copyWith(
              color: palette.textSecondary,
              fontStyle: FontStyle.italic,
            ),
      vertical: AppSpacing.s2,
    ),
    placeHolder: block(body.copyWith(color: palette.textFaint)),
    bold: body.copyWith(fontWeight: FontWeight.w700),
    italic: body.copyWith(fontStyle: FontStyle.italic),
    underline: body.copyWith(decoration: TextDecoration.underline),
  );
}
