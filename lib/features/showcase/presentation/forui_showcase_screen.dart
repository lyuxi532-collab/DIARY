import 'package:flutter/material.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design_system/spacing.dart';
import '../../../core/design_system/theme.dart';
import '../../../core/design_system/radius.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/app_bar_large_title.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../core/design_system/icons.dart' as icons;

/// A live bench for the Forui components, so the visual language can be judged
/// in the app itself instead of from documentation.
class ForuiShowcaseScreen extends StatelessWidget {
  const ForuiShowcaseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final text = context.text;

    return Scaffold(
      appBar: AppBar(
        leading: AppIconButton(
          icon: icons.AppIcons.back,
          semanticLabel: l10n.actionBack,
          onPressed: () => context.pop(),
        ),
        leadingWidth: 48,
        toolbarHeight: 48,
        bottom: AppBarLargeTitle.preferred('组件库 · Forui'),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageInset,
            0,
            AppSpacing.pageInset,
            AppSpacing.s8,
          ),
          children: [
            Text(
              'Forui 0.28 的按钮、卡片与输入控件，使用本应用的灰阶主题。',
              style: text.small.copyWith(color: palette.textSecondary),
            ),
            const SizedBox(height: AppSpacing.s5),
            Text(
              '按钮 · 变体',
              style: text.caption.copyWith(
                color: palette.textSecondary,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: AppSpacing.s3),
            Wrap(
              spacing: AppSpacing.s2,
              runSpacing: AppSpacing.s2,
              children: [
                FButton(onPress: () {}, child: const Text('Primary')),
                FButton(
                  variant: FButtonVariant.secondary,
                  onPress: () {},
                  child: const Text('Secondary'),
                ),
                FButton(
                  variant: FButtonVariant.outline,
                  onPress: () {},
                  child: const Text('Outline'),
                ),
                FButton(
                  variant: FButtonVariant.ghost,
                  onPress: () {},
                  child: const Text('Ghost'),
                ),
                FButton(
                  variant: FButtonVariant.destructive,
                  onPress: () {},
                  child: const Text('Destructive'),
                ),
                FButton(onPress: null, child: const Text('Disabled')),
              ],
            ),
            const SizedBox(height: AppSpacing.s6),
            Text(
              '按钮 · 尺寸',
              style: text.caption.copyWith(
                color: palette.textSecondary,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: AppSpacing.s3),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.s2,
              runSpacing: AppSpacing.s2,
              children: [
                FButton(
                  size: FButtonSizeVariant.sm,
                  onPress: () {},
                  child: const Text('Small'),
                ),
                FButton(
                  size: FButtonSizeVariant.md,
                  onPress: () {},
                  child: const Text('Medium'),
                ),
                FButton(
                  size: FButtonSizeVariant.lg,
                  onPress: () {},
                  child: const Text('Large'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s6),
            Text(
              '卡片 / 分隔线 / 标签',
              style: text.caption.copyWith(
                color: palette.textSecondary,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: AppSpacing.s3),
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: palette.border),
                borderRadius: AppRadius.all8,
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Forui 分隔线与按钮放进自定义容器',
                      style: text.small.copyWith(color: palette.textPrimary),
                    ),
                    const SizedBox(height: AppSpacing.s3),
                    const FDivider(),
                    const SizedBox(height: AppSpacing.s3),
                    FButton(
                      variant: FButtonVariant.outline,
                      size: FButtonSizeVariant.sm,
                      onPress: () {},
                      child: const Text('Card action'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s6),
            Text(
              '与本应用自绘控件的对比',
              style: text.caption.copyWith(
                color: palette.textSecondary,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: AppSpacing.s3),
            Wrap(
              spacing: AppSpacing.s2,
              runSpacing: AppSpacing.s2,
              children: [
                AppButton(
                  label: 'App 主按钮',
                  variant: AppButtonVariant.primary,
                  onPressed: () {},
                ),
                AppButton(
                  label: 'App 次按钮',
                  variant: AppButtonVariant.secondary,
                  onPressed: () {},
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s6),
            Text(
              '下一步迁移顺序：对话框 → 底部弹层 → 设置行（FTileGroup）→ 搜索输入框。',
              style: text.caption.copyWith(color: palette.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
