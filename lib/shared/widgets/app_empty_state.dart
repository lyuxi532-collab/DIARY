import 'package:flutter/material.dart';

import '../../core/design_system/spacing.dart';
import '../../core/design_system/theme.dart';
import 'app_button.dart';
import 'app_illustration.dart';
import 'motif_watermark.dart';

/// Empty states carry one hand-drawn illustration when the moment has an
/// emotional register (design.md §5) — otherwise they stay typographic.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    required this.title,
    this.body,
    this.actionLabel,
    this.onAction,
    this.icon,
    this.illustration,
    this.watermark = false,
    this.compact = false,
    super.key,
  });

  final String title;

  /// Optional: only when the title alone cannot say what happened.
  final String? body;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Optional leading glyph; empty states are otherwise pure typography.
  final IconData? icon;

  /// Optional hand-drawn illustration asset name ([AppIllustrations]).
  final String? illustration;

  /// Presses the folded-page motif under the illustration (§4.6).
  final bool watermark;

  /// Compact reads as a hint inside a page, not as a full-page statement.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 0 : AppSpacing.s5,
        vertical: compact ? AppSpacing.s5 : AppSpacing.s8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (illustration != null) ...[
            Center(
              child: AppIllustration(name: illustration!, size: 120),
            ),
            if (watermark) ...[
              const SizedBox(height: AppSpacing.s4),
              const Center(child: MotifWatermark()),
            ],
            const SizedBox(height: AppSpacing.s5),
          ] else if (icon != null) ...[
            Icon(icon, size: compact ? 24 : 32, color: palette.textMuted),
            const SizedBox(height: AppSpacing.s3),
          ],
          Text(
            title,
            style: compact
                ? text.small.copyWith(
                    color: palette.textSecondary,
                    fontWeight: FontWeight.w500,
                  )
                : text.card.copyWith(color: palette.textPrimary),
          ),
          if (body != null && body!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s2),
            Text(
              body!,
              style: compact
                  ? text.caption.copyWith(color: palette.textMuted)
                  : text.small.copyWith(color: palette.textSecondary),
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.s4),
            AppButton(
              label: actionLabel!,
              onPressed: onAction,
              variant: AppButtonVariant.secondary,
            ),
          ],
        ],
      ),
    );
  }
}

/// Error surface that always offers the retry path (house rule: no dead ends).
class AppErrorState extends StatelessWidget {
  const AppErrorState({
    required this.title,
    required this.body,
    required this.retryLabel,
    required this.onRetry,
    super.key,
  });

  final String title;
  final String body;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return AppEmptyState(
      title: title,
      body: body,
      actionLabel: retryLabel,
      onAction: onRetry,
    );
  }
}
