import 'package:flutter/material.dart';

import '../../core/design_system/breakpoints.dart';
import '../../core/design_system/radius.dart';
import '../../core/design_system/spacing.dart';
import '../../core/design_system/theme.dart';

/// The label is the placeholder until focus or content needs the room. Its
/// raised state stays visible after blur so a saved value never loses its name.
class LabelTextField extends StatefulWidget {
  const LabelTextField({
    required this.controller,
    required this.focusNode,
    required this.label,
    this.onChanged,
    this.onSubmitted,
    this.textInputAction,
    this.autofocus = false,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String label;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;
  final bool autofocus;

  @override
  State<LabelTextField> createState() => _LabelTextFieldState();
}

class _LabelTextFieldState extends State<LabelTextField> {
  bool _focused = false;
  String _text = '';

  @override
  void initState() {
    super.initState();
    _text = widget.controller.text;
    widget.focusNode.addListener(_refresh);
    widget.controller.addListener(_refresh);
  }

  @override
  void didUpdateWidget(LabelTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_refresh);
      widget.focusNode.addListener(_refresh);
      _focused = widget.focusNode.hasFocus;
    }
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_refresh);
      widget.controller.addListener(_refresh);
      _text = widget.controller.text;
    }
  }

  void _refresh() {
    final focused = widget.focusNode.hasFocus;
    final value = widget.controller.text;
    if (_focused == focused && _text == value) {
      return;
    }
    setState(() {
      _focused = focused;
      _text = value;
    });
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_refresh);
    widget.controller.removeListener(_refresh);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final type = context.text;
    final raised = _focused || _text.isNotEmpty;
    final duration = AppMotion.resolve(context, AppMotion.fast);

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s2),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: duration,
            curve: AppMotion.enter,
            height: 48,
            decoration: BoxDecoration(
              color: palette.bgSurface,
              borderRadius: AppRadius.all8,
              border: Border.all(
                color: _focused ? palette.accent : palette.border,
                width: AppStroke.hairline,
              ),
            ),
            child: TextField(
              controller: widget.controller,
              focusNode: widget.focusNode,
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
              textInputAction: widget.textInputAction,
              autofocus: widget.autofocus,
              style: type.body.copyWith(color: palette.textPrimary),
              decoration: const InputDecoration(
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: EdgeInsets.fromLTRB(
                  AppSpacing.s3,
                  12,
                  AppSpacing.s3,
                  4,
                ),
              ),
            ),
          ),
          AnimatedPositioned(
            duration: duration,
            curve: AppMotion.enter,
            top: raised ? -7 : 13,
            left: AppSpacing.s3,
            right: AppSpacing.s3,
            child: IgnorePointer(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: raised ? palette.bgPrimary : Colors.transparent,
                  ),
                  child: AnimatedDefaultTextStyle(
                    duration: duration,
                    curve: AppMotion.enter,
                    style: (raised ? type.caption : type.body).copyWith(
                      color: raised ? palette.textSecondary : palette.textFaint,
                    ),
                    child: Text(widget.label),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
