import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design_system/icons.dart';
import '../../../core/design_system/spacing.dart';
import '../../../core/design_system/theme.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/app_bar_large_title.dart';
import '../../../shared/widgets/app_button.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = <(String, String)>[
      (l10n.helpWritingTitle, l10n.helpWritingBody),
      (l10n.helpShortcutsTitle, l10n.helpShortcutsBody),
      (l10n.helpImagesTitle, l10n.helpImagesBody),
      (l10n.helpBackupTitle, l10n.helpBackupBody),
    ];
    return Scaffold(
      appBar: AppBar(
        leading: AppIconButton(
          icon: AppIcons.previous,
          semanticLabel: l10n.actionBack,
          onPressed: () => context.pop(),
        ),
        leadingWidth: 48,
        toolbarHeight: 48,
        bottom: AppBarLargeTitle.preferred(l10n.helpTitle),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageInset,
            AppSpacing.s2,
            AppSpacing.pageInset,
            AppSpacing.s6,
          ),
          children: [
            for (final item in items) ...[
              Text(
                item.$1,
                style: context.text.section.copyWith(
                  color: context.palette.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.s2),
              Text(
                item.$2,
                style: context.text.body.copyWith(
                  color: context.palette.textSecondary,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: AppSpacing.s5),
            ],
          ],
        ),
      ),
    );
  }
}
