// ─────────────────────────────────────────────────────────────────────────────
// PLACEHOLDER. Not part of the LemonSlice call. Do not copy this into your app.
// Everything in this folder stands in for the app around the call.
// The real part is `call_screen.dart` and `lemonslice/`.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

enum SlideFrom { right, bottom }

/// A screen that slides in over the one below and back out again: from the right like a
/// pushed screen, or from the bottom like a full-screen cover. It stands in for a navigator,
/// so the example's screens can be driven from three plain values. In your app, use your own
/// navigation instead.
class PlaceholderSlide extends StatefulWidget {
  const PlaceholderSlide({super.key, required this.open, required this.from, required this.child});

  final bool open;
  final SlideFrom from;
  final Widget child;

  @override
  State<PlaceholderSlide> createState() => _PlaceholderSlideState();
}

class _PlaceholderSlideState extends State<PlaceholderSlide> with SingleTickerProviderStateMixin {
  // The spring iOS uses to push and pop screens.
  static const _spring = SpringDescription(mass: 3, stiffness: 1000, damping: 500);

  late final AnimationController _progress = AnimationController.unbounded(
    vsync: this,
    value: widget.open ? 1 : 0,
  );
  late bool _mounted = widget.open;

  @override
  void didUpdateWidget(PlaceholderSlide old) {
    super.didUpdateWidget(old);
    if (widget.open == old.open) return;
    if (widget.open) setState(() => _mounted = true);
    _progress
        .animateWith(
          SpringSimulation(
            _spring,
            _progress.value,
            widget.open ? 1 : 0,
            0,
            tolerance: const Tolerance(distance: 0.01, velocity: 0.01),
          ),
        )
        .whenCompleteOrCancel(() {
          if (mounted && !widget.open) setState(() => _mounted = false);
        });
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_mounted) return const SizedBox.shrink();
    final size = MediaQuery.sizeOf(context);
    return AnimatedBuilder(
      animation: _progress,
      builder: (context, child) {
        final away = 1 - _progress.value.clamp(0.0, 1.0);
        final offset = widget.from == SlideFrom.right
            ? Offset(away * size.width, 0)
            : Offset(0, away * size.height);
        return Transform.translate(offset: offset, child: child);
      },
      // VoiceOver reads this screen only, not the ones under it.
      child: BlockSemantics(child: widget.child),
    );
  }
}
