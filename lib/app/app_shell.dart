import 'package:flutter/material.dart';

import '../core/design_system/icons.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/today/presentation/today_screen.dart';
import '../l10n/l10n.dart';

import 'package:go_router/go_router.dart';

import '../shared/widgets/app_bottom_nav.dart';

/// Shell for the tabs plus the create action.
///
/// The bar hides after >24px of accumulated scroll-down and returns on any
/// scroll-up (design.md §4.5, 180ms easeOut; instant when the system asks for
/// reduced motion). The FAB is an independent layer and never hides.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  static const double _hideThreshold = 24;

  bool _navHidden = false;
  double _accumulatedDown = 0;

  bool _handleScroll(ScrollNotification notification) {
    if (notification is ScrollUpdateNotification) {
      final delta = notification.scrollDelta ?? 0;
      if (delta > 0) {
        _accumulatedDown += delta;
        if (!_navHidden && _accumulatedDown > _hideThreshold) {
          setState(() => _navHidden = true);
        }
      } else if (delta < 0) {
        _accumulatedDown = 0;
        if (_navHidden) {
          setState(() => _navHidden = false);
        }
      }
    } else if (notification is ScrollEndNotification) {
      _accumulatedDown = 0;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final navigationShell = widget.navigationShell;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 180);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      // The navigation lives inside the body stack instead of
      // `bottomNavigationBar`, so the drawer and its scrim cover it too.
      body: Stack(
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: _handleScroll,
            child: navigationShell,
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              ignoring: _navHidden,
              child: AnimatedSlide(
                offset: Offset(0, _navHidden ? 1.2 : 0),
                duration: duration,
                curve: Curves.easeOut,
                child: AnimatedOpacity(
                  opacity: _navHidden ? 0 : 1,
                  duration: duration,
                  curve: Curves.easeOut,
                  child: AppBottomNav(
                    items: <AppTabItem>[
                      AppTabItem(icon: AppIcons.home, label: l10n.navToday),
                      AppTabItem(
                        icon: AppIcons.calendar,
                        label: l10n.navCalendar,
                      ),
                    ],
                    currentIndex: navigationShell.currentIndex,
                    onSelect: (index) => navigationShell.goBranch(
                      index,
                      initialLocation: index == navigationShell.currentIndex,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: bottomInset + 32,
            child: Center(
              child: AppCreateFab(
                onCreate: () => createEntry(context, ref),
                label: l10n.todayNewEntry,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
