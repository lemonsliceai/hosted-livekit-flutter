import 'dart:ui';

import 'package:flutter/widgets.dart';

import 'theme.dart';

/// The one surface every floating control sits on: a dark system-style blur with a hairline edge.
///
/// Flutter draws its own pixels, so it cannot show iOS 26's Liquid Glass. This is the look the Expo
/// app falls back to on earlier iOS. With the phone's high-contrast setting on it is a solid fill.
///
/// Corners are continuous (a superellipse), the curve iOS uses for its screen corners and
/// sheets, so a surface inset from the screen edge runs parallel to the screen's corner.
///
/// [hidden] fades the whole surface out, contents included, and it takes no touches while hidden.
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.borderRadius,
    this.child,
    this.tint,
    this.hidden = false,
    this.padding,
  });

  final BorderRadius borderRadius;
  final Widget? child;

  /// Color washed into the glass.
  final Color? tint;
  final bool hidden;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final solid = MediaQuery.highContrastOf(context);
    Widget surface = DecoratedBox(
      decoration: ShapeDecoration(
        color: tint ?? (solid ? LsTheme.surfaceSolid : LsTheme.surface),
        shape: RoundedSuperellipseBorder(
          borderRadius: borderRadius,
          side: const BorderSide(color: LsTheme.hairline, width: 0.5),
        ),
      ),
      child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
    );
    if (!solid) {
      surface = BackdropFilter(filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24), child: surface);
    }
    return IgnorePointer(
      ignoring: hidden,
      child: AnimatedOpacity(
        opacity: hidden ? 0 : 1,
        duration: fadeDuration,
        child: ClipRSuperellipse(borderRadius: borderRadius, child: surface),
      ),
    );
  }
}
