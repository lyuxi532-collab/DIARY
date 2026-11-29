import 'package:flutter/material.dart';

import '../core/design_system/radius.dart';
import '../core/design_system/spacing.dart';
import '../core/design_system/theme.dart';
import 'widgets/app_button.dart';

/// Confirmation dialog for irreversible actions. Destructive copy is explicit;
/// colour is never the only signal (PRD §6.7).
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
  required String cancelLabel,
  bool destructive = false,
}) async {
  final palette = context.palette;
  final text = context.text;
  final result = await showDialog<bool>(
    context: context,
    barrierColor: palette.scrim,
    builder: (dialogContext) {
      return Dialog(
        backgroundColor: palette.bgPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.all12,
          side: BorderSide(color: palette.border, width: 1),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: text.card.copyWith(color: palette.textPrimary),
              ),
              const SizedBox(height: AppSpacing.s2),
              Text(
                body,
                style: text.small.copyWith(color: palette.textSecondary),
              ),
              const SizedBox(height: AppSpacing.s5),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  AppButton(
                    label: cancelLabel,
                    variant: AppButtonVariant.ghost,
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                  ),
                  const SizedBox(width: AppSpacing.s2),
                  AppButton(
                    label: confirmLabel,
                    variant: destructive
                        ? AppButtonVariant.destructive
                        : AppButtonVariant.primary,
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  return result ?? false;
}

/// Bottom sheet chrome shared by the menu, date pickers and backup actions.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  final palette = context.palette;
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: palette.bgPrimary,
    barrierColor: palette.scrim,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: AppRadius.r3),
    ),
    builder: (sheetContext) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.pageInset,
            vertical: AppSpacing.s4,
          ),
          child: builder(sheetContext),
        ),
      );
    },
  );
}

void showAppSnackBar(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final palette = context.palette;
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) {
    return;
  }
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: palette.textPrimary,
        behavior: SnackBarBehavior.floating,
        content: Text(
          message,
          style: context.text.small.copyWith(color: palette.bgPrimary),
        ),
        action: actionLabel == null || onAction == null
            ? null
            : SnackBarAction(
                label: actionLabel,
                textColor: palette.bgPrimary,
                onPressed: onAction,
              ),
      ),
    );
}
