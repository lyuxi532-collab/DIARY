import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/design_system/breakpoints.dart';
import '../../core/design_system/icons.dart';
import '../../core/design_system/radius.dart';
import '../../core/design_system/spacing.dart';
import '../../core/design_system/theme.dart';
import 'press_feedback.dart';

/// The width is the animated state; the search mark stays in the same place
/// while the field opens, so the control does not feel like a new control.
class AppExpandableSearch extends StatefulWidget {
  const AppExpandableSearch({
    required this.controller,
    required this.focusNode,
    required this.hintText,
    required this.onChanged,
    required this.onSubmitted,
    this.initiallyExpanded = false,
    this.clearLabel,
    this.searchLabel,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hintText;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final bool initiallyExpanded;
  final String? clearLabel;
  final String? searchLabel;

  @override
  State<AppExpandableSearch> createState() => _AppExpandableSearchState();
}

class _AppExpandableSearchState extends State<AppExpandableSearch> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded || widget.controller.text.isNotEmpty;
  }

  void _open() {
    setState(() => _expanded = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.focusNode.requestFocus();
    });
  }

  void _clearAndClose() {
    widget.controller.clear();
    widget.onChanged('');
    widget.focusNode.unfocus();
    setState(() => _expanded = false);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final duration = AppMotion.resolve(context, AppMotion.base);
    final clearLabel =
        widget.clearLabel ??
        MaterialLocalizations.of(context).deleteButtonTooltip;
    final searchLabel =
        widget.searchLabel ??
        MaterialLocalizations.of(context).searchFieldLabel;

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): _clearAndClose,
      },
      child: LayoutBuilder(
        builder: (context, constraints) => AnimatedContainer(
          duration: duration,
          curve: AppMotion.enter,
          width: _expanded ? constraints.maxWidth : AppSpacing.minTapTarget,
          height: AppSpacing.minTapTarget,
          child: _expanded
              ? TextField(
                  controller: widget.controller,
                  focusNode: widget.focusNode,
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                  textInputAction: TextInputAction.search,
                  style: text.body,
                  decoration: InputDecoration(
                    hintText: widget.hintText,
                    filled: true,
                    fillColor: palette.bgSurface,
                    prefixIcon: Icon(
                      AppIcons.search,
                      size: 20,
                      color: palette.textSecondary,
                    ),
                    suffixIcon: widget.controller.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: clearLabel,
                            onPressed: _clearAndClose,
                            icon: Icon(
                              AppIcons.close,
                              size: 20,
                              color: palette.textSecondary,
                            ),
                          ),
                    border: OutlineInputBorder(
                      borderRadius: AppRadius.pill,
                      borderSide: BorderSide(color: palette.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: AppRadius.pill,
                      borderSide: BorderSide(color: palette.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: AppRadius.pill,
                      borderSide: BorderSide(color: palette.accent),
                    ),
                  ),
                )
              : Semantics(
                  button: true,
                  label: searchLabel,
                  child: PressFeedback(
                    scale: 0.94,
                    child: Material(
                      color: palette.bgSurface,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _open,
                        child: SizedBox(
                          width: AppSpacing.minTapTarget,
                          height: AppSpacing.minTapTarget,
                          child: Icon(
                            AppIcons.search,
                            color: palette.textPrimary,
                            size: 21,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
