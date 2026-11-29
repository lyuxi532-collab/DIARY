import 'package:flutter/material.dart';
import 'package:forui/forui.dart';

import '../../core/design_system/icons.dart';
import '../../core/design_system/spacing.dart';
import '../../core/design_system/theme.dart';

/// A Forui [FTileGroup] with the app's section label.
///
/// Form-like pages (settings, backup, profile) use Forui's grouped lists: one
/// container per section, 1px dividers between rows, and the library's own
/// press/focus behaviour. Content pages (today, reader, calendar) stay
/// hand-drawn.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({required this.label, required this.children, super.key});

  final String label;
  final List<FTile> children;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s3),
      child: FTileGroup(
        label: Text(
          label,
          // Letter-spaced overline (design.md v2.1 微组标).
          style: text.microLabel.copyWith(color: palette.textMuted),
        ),
        children: children,
      ),
    );
  }
}

/// Builds one row of a [SettingsGroup].
///
/// [details] is the right-aligned state (value) text; [hint] is the second line.
/// A tappable row always gets the chevron as its suffix, so "can I tap this?"
/// never depends on colour.
FTile settingsTile(
  BuildContext context, {
  required String label,
  String? hint,
  String? value,
  Widget? suffix,
  VoidCallback? onPress,
  IconData? prefix,
  FItemVariant variant = FItemVariant.primary,
}) {
  final text = context.text;
  final palette = context.palette;
  return FTile(
    variant: variant,
    onPress: onPress,
    prefix: prefix == null
        ? null
        : Icon(prefix, size: 20, color: palette.textSecondary),
    title: Text(
      label,
      style: text.body.copyWith(
        color: palette.textPrimary,
        fontWeight: FontWeight.w500,
      ),
    ),
    subtitle: hint == null
        ? null
        : Text(hint, style: text.caption.copyWith(color: palette.textMuted)),
    details: value == null
        ? null
        : Text(value, style: text.small.copyWith(color: palette.textMuted)),
    suffix:
        suffix ??
        (onPress == null
            ? null
            : Icon(AppIcons.next, size: 16, color: palette.textMuted)),
  );
}
