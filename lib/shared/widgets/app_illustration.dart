import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/design_system/theme.dart';

/// The hand-drawn illustration library (design.md §5): single-line ink
/// drawings, pure monochrome — the stroke colour is always `textPrimary`,
/// injected via [ColorFilter] so one asset serves day and night.
abstract final class AppIllustrations {
  static const String notebook = 'notebook';
  static const String tea = 'tea';
  static const String cat = 'cat';
  static const String moon = 'moon';
  static const String sprout = 'sprout';
  static const String plane = 'plane';
  static const String writer = 'writer';
  static const String windowReader = 'window_reader';
}

class AppIllustration extends StatelessWidget {
  const AppIllustration({required this.name, this.size = 120, super.key});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/illustrations/$name.svg',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(
        context.palette.textPrimary,
        BlendMode.srcIn,
      ),
    );
  }
}
