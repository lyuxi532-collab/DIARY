import 'package:flutter/material.dart';

import '../../core/design_system/theme.dart';

/// The motif: a folded-corner page, pressed into the paper like a blind
/// emboss (design.md §4.6). 120px, 4% ink by day / 6% by night. It appears
/// below empty-state illustrations, at the end of settings, and on the
/// backup-complete page — never tiled across a surface.
class MotifWatermark extends StatelessWidget {
  const MotifWatermark({this.size = 120, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Opacity(
      opacity: palette.isDark ? 0.06 : 0.04,
      child: CustomPaint(
        size: Size.square(size),
        painter: _FoldedPagePainter(palette.textPrimary),
      ),
    );
  }
}

class _FoldedPagePainter extends CustomPainter {
  const _FoldedPagePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final fold = w * 0.22;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeJoin = StrokeJoin.round
      ..color = color;

    final page = Path()
      ..moveTo(w * 0.18, h * 0.08)
      ..lineTo(w * 0.82 - fold, h * 0.08)
      ..lineTo(w * 0.82, h * 0.08 + fold)
      ..lineTo(w * 0.82, h * 0.92)
      ..lineTo(w * 0.18, h * 0.92)
      ..close();
    canvas.drawPath(page, paint);

    final corner = Path()
      ..moveTo(w * 0.82 - fold, h * 0.08)
      ..lineTo(w * 0.82 - fold, h * 0.08 + fold)
      ..lineTo(w * 0.82, h * 0.08 + fold);
    canvas.drawPath(corner, paint);
  }

  @override
  bool shouldRepaint(_FoldedPagePainter oldDelegate) =>
      oldDelegate.color != color;
}
