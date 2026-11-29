import 'package:flutter/material.dart';

import '../../core/design_system/spacing.dart';
import '../../core/design_system/theme.dart';

/// Large page title placed in an `AppBar.bottom`, so it shares the content's
/// 20px inset instead of starting at the leading-width offset.
///
/// This is the smallest change that fixes the "title does not line up with the
/// body" problem: the bar keeps only the back affordance, and the title moves
/// onto its own line — Apple's large-title grammar without rebuilding scaffolds.
class AppBarLargeTitle extends StatelessWidget {
  const AppBarLargeTitle(this.title, {super.key});

  final String title;

  static const double height = 52;

  static PreferredSize preferred(String title) {
    return PreferredSize(
      preferredSize: const Size.fromHeight(height),
      child: AppBarLargeTitle(title),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    return SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.pageInset,
          0,
          AppSpacing.pageInset,
          AppSpacing.s3,
        ),
        child: Align(
          alignment: AlignmentDirectional.bottomStart,
          child: Text(
            title,
            style: text.page.copyWith(color: context.palette.textPrimary),
          ),
        ),
      ),
    );
  }
}
