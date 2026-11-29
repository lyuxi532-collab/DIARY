import 'package:flutter/material.dart';
import 'package:forui/forui.dart';

import '../../core/design_system/spacing.dart';
import '../../core/design_system/theme.dart';
import 'press_feedback.dart';

enum AppButtonVariant { primary, secondary, destructive, ghost }

/// App-level button API backed by Forui's [FButton].
///
/// Call sites keep using this widget, so the whole app moved onto Forui's
/// button (states, focus ring, press feedback, sizes) with one change. Colour
/// still comes from our monochrome palette: the destructive variant maps to
/// Forui's outline rather than its coloured style, because this app never uses
/// colour as a warning signal.
class AppButton extends StatelessWidget {
  const AppButton({
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.secondary,
    this.icon,
    this.trailingIcon,
    this.expanded = false,
    this.busy = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool expanded;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final enabled = onPressed != null && !busy;

    final foruiVariant = switch (variant) {
      AppButtonVariant.primary => FButtonVariant.primary,
      AppButtonVariant.secondary => FButtonVariant.outline,
      AppButtonVariant.destructive => FButtonVariant.outline,
      AppButtonVariant.ghost => FButtonVariant.ghost,
    };
    final foreground = variant == AppButtonVariant.primary
        ? palette.onAccent
        : palette.textPrimary;
    final color = enabled ? foreground : palette.textMuted;

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Opacity(
        opacity: enabled ? 1 : 0.6,
        child: FButton(
          variant: foruiVariant,
          size: FButtonSizeVariant.md,
          mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
          onPress: enabled ? onPressed : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s1),
            child: Row(
              mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (busy)
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.5,
                      color: color,
                    ),
                  )
                else if (icon != null)
                  Icon(icon, size: 20, color: color),
                if (busy || icon != null) const SizedBox(width: AppSpacing.s2),
                Flexible(
                  child: Text(
                    label,
                    style: text.label.copyWith(
                      color: color,
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: AppSpacing.s2),
                  Icon(trailingIcon, size: 20, color: color),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Square icon button with a 44pt target and a semantic label.
///
/// Kept as a hand-drawn control: Forui has no icon-only button equivalent that
/// preserves the exact 44pt target and the quiet pressed state this app uses.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.selected = false,
    this.size = 22,
    super.key,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final bool selected;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Tooltip(
      message: semanticLabel,
      child: Semantics(
        button: true,
        selected: selected,
        label: semanticLabel,
        child: PressFeedback(
          scale: 0.92,
          child: InkResponse(
            onTap: onPressed,
            radius: AppSpacing.minTapTarget / 2,
            containedInkWell: true,
            highlightShape: BoxShape.circle,
            child: SizedBox(
              width: AppSpacing.minTapTarget,
              height: AppSpacing.minTapTarget,
              child: Icon(
                icon,
                size: size,
                color: onPressed == null
                    ? palette.textMuted
                    : selected
                    ? palette.accent
                    : palette.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
