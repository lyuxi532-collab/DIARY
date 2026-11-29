import 'package:flutter/material.dart';

import '../../core/design_system/radius.dart';
import '../../core/design_system/spacing.dart';
import '../../core/design_system/theme.dart';
import '../../core/design_system/icons.dart';
import '../../l10n/l10n.dart';
import 'app_button.dart';
import 'app_drawer.dart';
import 'press_feedback.dart';

/// "页痕 | PageLog" wordmark from the design; the brand line of every tab.
class AppWordmark extends StatelessWidget {
  const AppWordmark({this.compact = false, super.key});

  /// Drops the Latin half on narrow windows so the brand still fits between the
  /// leading menu and the trailing icon row.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text('扉页', style: text.section),
        if (!compact) ...[
          Container(
            width: AppStroke.hairline,
            height: AppSpacing.s4,
            margin: const EdgeInsets.symmetric(horizontal: AppSpacing.s2),
            color: palette.border,
          ),
          Text(
            'PageLog',
            style: text.small.copyWith(
              color: palette.textSecondary,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ],
    );
  }
}

/// Top bar of the three tab screens.
///
/// Leading: the drawer. Centre: the brand, absolutely centred so the number of
/// trailing icons cannot shift it. Trailing: icon-only actions (search,
/// settings, profile) — no labels, each with its own semantic name.
class AppPageHeader extends StatelessWidget {
  const AppPageHeader({this.onSearch, this.onMenu, super.key});

  final VoidCallback? onSearch;
  final VoidCallback? onMenu;

  void _openMenu(BuildContext context) {
    if (onMenu != null) {
      onMenu!();
      return;
    }
    showAppDrawer(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s1, bottom: AppSpacing.s3),
      child: SizedBox(
        height: AppSpacing.minTapTarget,
        child: Stack(
          children: [
            PositionedDirectional(
              start: 0,
              top: 0,
              child: AppIconButton(
                icon: AppIcons.menu,
                semanticLabel: l10n.openMenu,
                size: 24,
                onPressed: () => _openMenu(context),
              ),
            ),
            // Full lockup (页痕 | PageLog) on every width: with one trailing
            // action it still fits a 360dp phone.
            const Center(child: AppWordmark()),
            PositionedDirectional(
              end: 0,
              top: 0,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (onSearch != null)
                    AppIconButton(
                      icon: AppIcons.search,
                      semanticLabel: l10n.searchHint,
                      onPressed: onSearch,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Thin rule used to separate blocks; never a card.
class AppRule extends StatelessWidget {
  const AppRule({this.padding = EdgeInsets.zero, super.key});

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Container(
        height: AppStroke.hairline,
        color: context.palette.border,
      ),
    );
  }
}

/// Small caps-ish group label ("外观", "数据管理").
class AppSectionLabel extends StatelessWidget {
  const AppSectionLabel(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s6, bottom: AppSpacing.s2),
      child: Text(
        label,
        style: context.text.caption.copyWith(
          color: context.palette.textMuted,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// A single settings row: label (+ optional hint) on the start, value on the end.
class AppSettingsRow extends StatelessWidget {
  const AppSettingsRow({
    required this.label,
    this.value,
    this.hint,
    this.onTap,
    this.trailing,
    super.key,
  });

  final String label;
  final String? value;
  final String? hint;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: text.body.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (hint != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      hint!,
                      style: text.caption.copyWith(color: palette.textMuted),
                    ),
                  ),
              ],
            ),
          ),
          if (value != null)
            Text(value!, style: text.small.copyWith(color: palette.textMuted)),
          if (trailing != null) trailing!,
          if (onTap != null && trailing == null)
            Padding(
              padding: const EdgeInsets.only(left: AppSpacing.s1),
              child: Icon(AppIcons.next, size: 16, color: palette.textMuted),
            ),
        ],
      ),
    );

    if (onTap == null) {
      return row;
    }
    return PressFeedback(
      scale: 0.995,
      child: InkWell(onTap: onTap, borderRadius: AppRadius.all4, child: row),
    );
  }
}
