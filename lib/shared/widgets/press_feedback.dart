import 'package:flutter/widgets.dart';

import '../../core/design_system/breakpoints.dart';

/// Instant press feedback, the way a physical control responds.
///
/// The visual state follows the pointer *down* (not the tap completion), the
/// scale is deliberately tiny, and the duration collapses under reduced motion.
/// It wraps a child that already owns its own tap handling, so behaviour and
/// semantics stay exactly where they were.
class PressFeedback extends StatefulWidget {
  const PressFeedback({
    required this.child,
    this.scale = 0.985,
    this.pressedOpacity = 0.72,
    super.key,
  });

  final Widget child;
  final double scale;
  final double pressedOpacity;

  @override
  State<PressFeedback> createState() => _PressFeedbackState();
}

class _PressFeedbackState extends State<PressFeedback> {
  bool _pressed = false;
  Offset? _downPosition;

  void _setPressed(bool value) {
    if (_pressed == value) {
      return;
    }
    setState(() => _pressed = value);
  }

  /// The press belongs to the pointer, but a scroll is not a press: once the
  /// finger travels past the hysteresis the highlight drops, so rows never dim
  /// while the list is being dragged.
  void _onPointerMove(PointerMoveEvent event) {
    final origin = _downPosition;
    if (!_pressed || origin == null) {
      return;
    }
    if ((event.position - origin).distance > 8) {
      _setPressed(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.resolve(context, AppMotion.fast);
    return Listener(
      onPointerDown: (event) {
        _downPosition = event.position;
        _setPressed(true);
      },
      onPointerMove: _onPointerMove,
      onPointerUp: (_) {
        _downPosition = null;
        _setPressed(false);
      },
      onPointerCancel: (_) {
        _downPosition = null;
        _setPressed(false);
      },
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1,
        duration: duration,
        curve: AppMotion.enter,
        child: AnimatedOpacity(
          opacity: _pressed ? widget.pressedOpacity : 1,
          duration: duration,
          curve: AppMotion.enter,
          child: widget.child,
        ),
      ),
    );
  }
}
