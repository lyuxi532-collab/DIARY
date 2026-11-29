import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_info.dart';
import '../../core/design_system/breakpoints.dart';
import '../../core/design_system/icons.dart';
import '../../core/design_system/radius.dart';
import '../../core/design_system/spacing.dart';
import '../../core/design_system/theme.dart';
import '../../features/journal/presentation/providers/journal_providers.dart';
import '../../features/journal/presentation/widgets/writing_heatmap.dart';
import '../../l10n/l10n.dart';
import 'app_button.dart';
import 'press_feedback.dart';

Future<void> showAppDrawer(BuildContext context) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: context.palette.scrim,
    transitionDuration: AppMotion.resolve(context, AppMotion.base),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return const Align(
        alignment: AlignmentDirectional.centerStart,
        child: AppDrawerPanel(),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(parent: animation, curve: AppMotion.enter);
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(-1, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      );
    },
  );
}

class AppDrawerPanel extends ConsumerWidget {
  const AppDrawerPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final text = context.text;
    final l10n = context.l10n;
    final route = GoRouter.of(context).routerDelegate.currentConfiguration.uri.path;
    final tags = ref.watch(tagsProvider).value ?? const [];
    final availableWidth = MediaQuery.sizeOf(context).width;
    final compactHeight = MediaQuery.sizeOf(context).height < 620;

    void go(String path) {
      final router = GoRouter.of(context);
      Navigator.of(context).pop();
      router.go(path);
    }

    bool selected(String path) =>
        route == path || (path != '/today' && route.startsWith('$path/'));

    return Material(
      color: palette.bgPrimary,
      child: SizedBox(
        width: math.min(320.0, availableWidth - 40),
        height: double.infinity,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: BorderDirectional(
              end: BorderSide(color: palette.border, width: AppStroke.hairline),
            ),
          ),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageInset,
                    AppSpacing.s3,
                    AppSpacing.pageInset,
                    AppSpacing.s2,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.appName,
                              style: text.card.copyWith(
                                color: palette.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.profileLocalOnly,
                              style: text.caption.copyWith(
                                color: palette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AppIconButton(
                        icon: AppIcons.close,
                        semanticLabel: l10n.actionClose,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
                const _DrawerStats(),
                if (!compactHeight)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageInset,
                      0,
                      AppSpacing.pageInset,
                      AppSpacing.s3,
                    ),
                    child: const WritingHeatmap(),
                  ),
                Container(
                  height: AppStroke.hairline,
                  color: palette.border,
                ),
                Expanded(
                  child: ShaderMask(
                    shaderCallback: (bounds) => LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: const [
                        Colors.transparent,
                        Colors.black,
                        Colors.black,
                        Colors.transparent,
                      ],
                      stops: const [0, 0.025, 0.975, 1],
                    ).createShader(bounds),
                    blendMode: BlendMode.dstIn,
                    child: Scrollbar(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s2,
                          vertical: AppSpacing.s3,
                        ),
                        children: [
                          _DrawerGroupLabel(l10n.drawerJournal),
                          _DrawerRow(
                            icon: AppIcons.home,
                            label: l10n.navToday,
                            selected: selected('/today'),
                            onTap: () => go('/today'),
                          ),
                          _DrawerRow(
                            icon: AppIcons.calendar,
                            label: l10n.navCalendar,
                            selected: selected('/calendar'),
                            onTap: () => go('/calendar'),
                          ),
                          _DrawerRow(
                            icon: AppIcons.search,
                            label: l10n.searchHint,
                            selected: selected('/search'),
                            onTap: () => go('/search'),
                          ),
                          _DrawerGroupLabel(l10n.drawerOrganize),
                          _DrawerRow(
                            icon: AppIcons.star,
                            label: l10n.favoritesTitle,
                            selected: selected('/favorites'),
                            onTap: () => go('/favorites'),
                          ),
                          _DrawerRow(
                            icon: AppIcons.archive,
                            label: l10n.archiveTitle,
                            selected: selected('/archive'),
                            onTap: () => go('/archive'),
                          ),
                          _DrawerRow(
                            icon: AppIcons.trash,
                            label: l10n.settingsTrash,
                            selected: selected('/trash'),
                            onTap: () => go('/trash'),
                          ),
                          _DrawerGroupLabel(
                            l10n.tagsTitle,
                            actionLabel: l10n.tagsManage,
                            onAction: () => go('/tags'),
                          ),
                          for (final tag in tags)
                            _DrawerRow(
                              icon: AppIcons.tag,
                              label: '# ${tag.name}',
                              selected: selected('/tag/${tag.id}'),
                              onTap: () => go('/tag/${tag.id}'),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                Container(
                  height: AppStroke.hairline,
                  color: palette.border,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s2,
                    vertical: AppSpacing.s2,
                  ),
                  child: Column(
                    children: [
                      _DrawerRow(
                        icon: AppIcons.settings,
                        label: l10n.settingsTitle,
                        selected: selected('/settings'),
                        onTap: () => go('/settings'),
                      ),
                      _DrawerRow(
                        icon: AppIcons.info,
                        label: l10n.helpTitle,
                        selected: selected('/help'),
                        onTap: () => go('/help'),
                      ),
                      _DrawerRow(
                        icon: AppIcons.profile,
                        label: l10n.profileTitle,
                        selected: selected('/profile'),
                        onTap: () => go('/profile'),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageInset,
                    0,
                    AppSpacing.pageInset,
                    AppSpacing.s3,
                  ),
                  child: Text(
                    l10n.settingsVersion(appVersion),
                    style: text.caption.copyWith(color: palette.textMuted),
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

class _DrawerStats extends ConsumerWidget {
  const _DrawerStats();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(archiveEntriesProvider).value;
    final tags = ref.watch(tagsProvider).value ?? const [];
    final total = entries?.length ?? 0;
    final chars =
        entries?.fold<int>(0, (sum, entry) => sum + entry.characterCount) ?? 0;
    final l10n = context.l10n;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageInset,
        AppSpacing.s1,
        AppSpacing.pageInset,
        AppSpacing.s3,
      ),
      child: Row(
        children: [
          Expanded(
            child: _DrawerStat(value: '$total', label: l10n.drawerEntries),
          ),
          Expanded(
            child: _DrawerStat(value: '${tags.length}', label: l10n.tagsTitle),
          ),
          Expanded(
            child: _DrawerStat(
              value: l10n.charCount(chars),
              label: l10n.drawerCharacters,
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerStat extends StatelessWidget {
  const _DrawerStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: text.card.copyWith(color: palette.textPrimary),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: text.caption.copyWith(color: palette.textMuted),
        ),
      ],
    );
  }
}

class _DrawerGroupLabel extends StatelessWidget {
  const _DrawerGroupLabel(
    this.label, {
    this.actionLabel,
    this.onAction,
  });

  final String label;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.s2,
        AppSpacing.s4,
        AppSpacing.s2,
        AppSpacing.s1,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: context.text.caption.copyWith(
                color: context.palette.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: context.palette.textSecondary,
                minimumSize: const Size(0, AppSpacing.minTapTarget),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s2),
              ),
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}

class _DrawerRow extends StatelessWidget {
  const _DrawerRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: PressFeedback(
        scale: 0.99,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.all8,
          child: AnimatedContainer(
            duration: AppMotion.resolve(context, AppMotion.fast),
            constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s3,
              vertical: AppSpacing.s2,
            ),
            decoration: BoxDecoration(
              color: selected ? palette.bgSurface : Colors.transparent,
              borderRadius: AppRadius.all8,
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected ? palette.textPrimary : palette.textSecondary,
                ),
                const SizedBox(width: AppSpacing.s3),
                Expanded(
                  child: Text(
                    label,
                    style: text.small.copyWith(
                      color: selected ? palette.textPrimary : palette.textSecondary,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
                if (selected)
                  Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      color: palette.textPrimary,
                      shape: BoxShape.circle,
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
