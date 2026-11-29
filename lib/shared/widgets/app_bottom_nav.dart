import 'package:flutter/material.dart';

import '../../core/design_system/radius.dart';
import '../../core/design_system/theme.dart';
import '../../core/design_system/icons.dart';
import 'press_feedback.dart';

class AppTabItem {
  const AppTabItem({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

/// The bottom bar (design.md §4.5): solid `bgSurface`, 1px top hairline, no
/// glass. It hides on sustained scroll-down; the create FAB lives outside it
/// so the urge to write is never hidden.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    required this.items,
    required this.currentIndex,
    required this.onSelect,
    super.key,
  });

  final List<AppTabItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.bgSurface,
        border: Border(
          top: BorderSide(color: palette.border, width: AppStroke.hairline),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SizedBox(
          height: 56,
          child: Row(
            children: [
              Expanded(
                child: _NavItem(
                  item: items[0],
                  selected: currentIndex == 0,
                  onTap: () => onSelect(0),
                ),
              ),
              // The middle slot stays empty: the FAB hovers over it.
              const SizedBox(width: 64),
              Expanded(
                child: _NavItem(
                  item: items[1],
                  selected: currentIndex == 1,
                  onTap: () => onSelect(1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Independent floating create button (design.md §4.5): never hides with the
/// bar — 「任何时刻都能写」.
class AppCreateFab extends StatelessWidget {
  const AppCreateFab({required this.onCreate, required this.label, super.key});

  final VoidCallback onCreate;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: palette.accent,
        shape: const CircleBorder(),
        elevation: 0,
        child: PressFeedback(
          scale: 0.94,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onCreate,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Icon(AppIcons.add, color: palette.onAccent, size: 22),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final AppTabItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: PressFeedback(
        scale: 0.97,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  item.icon,
                  size: 20,
                  color: selected ? palette.accent : palette.textSecondary,
                ),
                const SizedBox(height: 2),
                Text(
                  item.label,
                  style: text.caption.copyWith(
                    color: selected
                        ? palette.textPrimary
                        : palette.textSecondary,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
