import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import '../core/suggestions.dart';
import '../core/transcript.dart';
import 'composer.dart';
import 'glass.dart';
import 'screen_corners.dart';
import 'suggestion_pills.dart';
import 'theme.dart';
import 'transcript_thread.dart';

const _radius = 32.0;
const _padX = 16.0;

/// The strip at the top that holds the drag handle.
const _padTop = 20.0;
const _padBottom = 16.0;

/// The height of the row of suggestion pills.
const _row = suggestionRowHeight;
const _gap = 12.0;
const _expanded = 398.0;

/// How much taller than the bare field the panel is by the time its padding is fully back.
const _paddingReturnsOver = _padBottom + _row + _gap;

/// A swipe faster than this, in points per second, moves one stop.
const _fling = 300.0;

const _spring = SpringDescription(mass: 1, stiffness: 520, damping: 46);

/// How the panel starts.
enum PanelStart { field, pills, transcript }

/// The sheet at the bottom of a live call. It rests at up to three heights:
///
/// - the message field on its own, with the drag handle floating above it,
/// - a panel holding suggestion pills and the field, when there are pills,
/// - the same panel with the transcript.
///
/// Between the first two, the panel's padding closes in until the glass is the field itself.
/// As a panel at the bottom of the screen, its lower corners are rounder, to sit between the
/// screen's corners and the message field's.
///
/// It follows a vertical swipe that starts anywhere: on the handle, on the sheet, or on the
/// video above it. Inside the open transcript a swipe scrolls the thread. Tapping the handle
/// steps through the heights.
///
/// Tapping the video closes the keyboard if it is up. Otherwise it asks to hide the call's
/// controls through [onHiddenChange], and the next touch asks for them back. While [hidden]
/// is true the sheet fades out and takes no touches.
///
/// It fills its parent to catch touches outside the sheet, so give it the whole screen and
/// put the call controls after it. The parent lifts it with the keyboard.
class MessagePanel extends StatefulWidget {
  const MessagePanel({
    super.key,
    required this.open,
    required this.onOpenChange,
    required this.hidden,
    required this.onHiddenChange,
    this.startMinimized = false,
    this.keyboardUp = false,
    required this.maxHeight,
    required this.messages,
    required this.pills,
    required this.onSelectPill,
    required this.onSend,
    this.above,
  });

  /// True while the transcript is showing.
  final bool open;
  final ValueChanged<bool> onOpenChange;

  /// True while the call's controls are out of the way. The sheet fades out with them.
  final bool hidden;

  /// Called when a tap on the video should hide the controls, or bring them back.
  final ValueChanged<bool> onHiddenChange;

  /// Start as the bare field even when there are pills.
  final bool startMinimized;

  /// True while the keyboard is showing. The bare field then sits right above it.
  final bool keyboardUp;

  /// Room above the panel's bottom edge, so it never grows under the status bar or keyboard.
  final double maxHeight;
  final List<TranscriptMessage> messages;
  final List<Suggestion> pills;
  final ValueChanged<Suggestion> onSelectPill;
  final Future<void> Function(String text) onSend;

  /// Shown just above the sheet, and moves with it.
  final Widget? above;

  @override
  State<MessagePanel> createState() => _MessagePanelState();
}

class _MessagePanelState extends State<MessagePanel> with TickerProviderStateMixin {
  late bool _minimized = widget.startMinimized;
  late final AnimationController _height = AnimationController.unbounded(vsync: this, value: _stops[_level]);

  // 1 while the sheet rests at the bottom of the screen, 0 while it rides on the keyboard.
  late final AnimationController _docked = AnimationController(
    vsync: this,
    value: widget.keyboardUp ? 0 : 1,
    duration: const Duration(milliseconds: 250),
  );

  double _dragFrom = 0;
  double _dragDy = 0;

  bool get _hasPills => widget.pills.isNotEmpty;
  double get _field => _padTop + composerHeight;
  double get _withPills => _field + _row + _gap + _padBottom;
  double get _expandedHeight => math.max(_withPills, math.min(_expanded, widget.maxHeight));
  double get _padded => _field + _paddingReturnsOver;

  // Without pills there is no middle stop: the field goes straight to the transcript.
  List<int> get _levels => _hasPills ? const [0, 1, 2] : const [0, 2];
  int get _level => widget.open ? 2 : (_minimized || !_hasPills ? 0 : 1);
  List<double> get _stops => [_field, _withPills, _expandedHeight];

  @override
  void didUpdateWidget(MessagePanel old) {
    super.didUpdateWidget(old);
    // Closing the transcript brings the pills back, however the panel was before.
    if (widget.open && !old.open) _minimized = false;
    if (widget.keyboardUp != old.keyboardUp) {
      _docked.animateTo(widget.keyboardUp ? 0 : 1, curve: Curves.easeOutCubic);
    }
    final wasLevel = old.open ? 2 : (_minimized || old.pills.isEmpty ? 0 : 1);
    if (wasLevel != _level || old.maxHeight != widget.maxHeight || old.pills.isEmpty != widget.pills.isEmpty) {
      _settle(_level);
    }
  }

  @override
  void dispose() {
    _height.dispose();
    _docked.dispose();
    super.dispose();
  }

  void _settle(int to, [double velocity = 0]) {
    final target = _stops[to];
    if (reduceMotion(context)) {
      _height.value = target;
      return;
    }
    _height.animateWith(SpringSimulation(_spring, _height.value, target, velocity));
  }

  void _go(int to, [double velocity = 0]) {
    final level = _level;
    setState(() => _minimized = to == 0);
    if ((to == 2) != (level == 2)) widget.onOpenChange(to == 2);
    _settle(to, velocity);
  }

  /// The next stop up or down from the one the panel is resting at.
  int _step(int by) {
    final index = (_levels.indexOf(_level) + by).clamp(0, _levels.length - 1);
    return _levels[index];
  }

  /// A tap steps up, and from the transcript back down.
  void _tap() => _go(_step(_level == 2 ? -1 : 1));

  void _grab() {
    _height.stop();
    _dragFrom = _height.value;
    _dragDy = 0;
  }

  void _drag(double dy) {
    _dragDy += dy;
    final stops = _stops;
    _height.value = (_dragFrom - _dragDy).clamp(stops[0], stops[2]);
  }

  /// [velocity] is downward points per second, as Flutter reports it.
  void _release(double velocity) {
    if (velocity.abs() > _fling) {
      _go(_step(velocity < 0 ? 1 : -1), -velocity);
      return;
    }
    final stops = _stops;
    final now = _height.value;
    _go(
      _levels.reduce(
        (nearest, candidate) =>
            (stops[candidate] - now).abs() < (stops[nearest] - now).abs() ? candidate : nearest,
      ),
    );
  }

  void _outsideTap() {
    if (widget.hidden) {
      widget.onHiddenChange(false);
    } else if (MediaQuery.viewInsetsOf(context).bottom > 0) {
      FocusManager.instance.primaryFocus?.unfocus();
    } else {
      // Drop focus too, so a hardware keyboard cannot type into a field nobody can see.
      FocusManager.instance.primaryFocus?.unfocus();
      widget.onHiddenChange(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasPills = _hasPills;
    final level = _level;
    final field = _field;
    final padded = _padded;
    // The lower corners cannot run parallel to both the screen's corners outside them and the
    // message field inside them, so they split the difference. Neither is off by enough to see.
    final lowerCorner = ((screenMatchedRadius(context, edge, _radius) + composerHeight / 2 + _padBottom) / 2)
        .roundToDouble();

    final sheet = AnimatedBuilder(
      animation: Listenable.merge([_height, _docked]),
      builder: (context, _) {
        final height = _height.value;
        final docked = _docked.value;
        // From the bare field up to the padded panel. Past that, everything holds.
        final t = ((height - field) / (padded - field)).clamp(0.0, 1.0);
        double grow(double from, double to) => lerpDouble(from, to, t)!;
        final glassTop = grow(_padTop, 0);
        final radius = grow(composerHeight / 2, _radius);
        // At the bottom of the screen the lower corners are rounder, to sit well in the screen's
        // own corners. On the keyboard there is no screen corner beside them, so they match the top.
        final lowerRadius = radius + docked * grow(0, lowerCorner - _radius);
        final corners = BorderRadius.only(
          topLeft: Radius.circular(radius),
          topRight: Radius.circular(radius),
          bottomLeft: Radius.circular(lowerRadius),
          bottomRight: Radius.circular(lowerRadius),
        );
        final padX = grow(0, _padX);
        final padBottom = grow(0, _padBottom);
        // The padding under the field becomes space under the glass, so the field never moves
        // down toward the home indicator. Above the keyboard there is nothing to keep clear of,
        // so that space closes and the field sits as near the keyboard as the panel does.
        final marginBottom = edge + docked * grow(_padBottom, 0);
        // The pills are gone by halfway, before the glass has closed in around the field.
        final half = (field + padded) / 2;
        final pillsOpacity = ((height - half) / (padded - half)).clamp(0.0, 1.0);
        final pillsBlock = hasPills ? _row + _gap : 0.0;
        final threadHeight = math.max(0.0, height - _padTop - padBottom - pillsBlock - composerHeight);

        return Padding(
          padding: EdgeInsets.only(left: edge, right: edge, bottom: marginBottom),
          child: SizedBox(
            height: height,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  top: glassTop,
                  child: Glass(borderRadius: corners, hidden: widget.hidden),
                ),
                Positioned.fill(
                  child: ClipRSuperellipse(
                    borderRadius: corners,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onVerticalDragStart: (_) => _grab(),
                      onVerticalDragUpdate: (details) => _drag(details.delta.dy),
                      onVerticalDragEnd: (details) => _release(details.primaryVelocity ?? 0),
                      onVerticalDragCancel: () => _settle(_level),
                      child: AnimatedOpacity(
                        opacity: widget.hidden ? 0 : 1,
                        duration: fadeDuration,
                        child: Stack(
                          clipBehavior: Clip.hardEdge,
                          children: [
                            // Anchored to the bottom: when the panel is shorter than its rows, the top ones are clipped.
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: padBottom,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SizedBox(
                                    height: threadHeight,
                                    child: ExcludeSemantics(
                                      excluding: !widget.open,
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(horizontal: padX),
                                        child: TranscriptThread(messages: widget.messages),
                                      ),
                                    ),
                                  ),
                                  if (hasPills) ...[
                                    IgnorePointer(
                                      ignoring: level == 0,
                                      child: ExcludeSemantics(
                                        excluding: level == 0,
                                        child: Opacity(
                                          opacity: pillsOpacity,
                                          child: SuggestionPills(
                                            pills: widget.pills,
                                            inset: padX,
                                            onSelect: widget.onSelectPill,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: _gap),
                                  ],
                                  Padding(
                                    padding: EdgeInsets.symmetric(horizontal: padX),
                                    child: Composer(onSend: widget.onSend),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: _padTop + 4,
                  child: Semantics(
                    button: true,
                    label: level == 2
                        ? 'Hide transcript'
                        : level == 0 && hasPills
                        ? 'Show suggestions'
                        : 'Show transcript',
                    onTap: _tap,
                    excludeSemantics: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _tap,
                      onVerticalDragStart: (_) => _grab(),
                      onVerticalDragUpdate: (details) => _drag(details.delta.dy),
                      onVerticalDragEnd: (details) => _release(details.primaryVelocity ?? 0),
                      onVerticalDragCancel: () => _settle(_level),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: AnimatedOpacity(
                          opacity: widget.hidden ? 0 : 1,
                          duration: fadeDuration,
                          child: Container(
                            margin: const EdgeInsets.only(top: 7),
                            width: 40,
                            height: 6,
                            decoration: BoxDecoration(
                              color: LsTheme.handle,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    return Stack(
      children: [
        // Outside the sheet, over the video. A swipe moves the sheet. A tap closes the keyboard,
        // or hides the controls. While they are hidden, any touch brings them back.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: _outsideTap,
            onVerticalDragStart: widget.hidden ? null : (_) => _grab(),
            onVerticalDragUpdate: widget.hidden ? null : (details) => _drag(details.delta.dy),
            onVerticalDragEnd: (details) {
              if (widget.hidden) {
                widget.onHiddenChange(false);
              } else {
                _release(details.primaryVelocity ?? 0);
              }
            },
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: maxWidth + edge * 2),
            child: IgnorePointer(
              ignoring: widget.hidden,
              child: ExcludeSemantics(
                excluding: widget.hidden,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.above != null)
                      AnimatedOpacity(
                        opacity: widget.hidden ? 0 : 1,
                        duration: fadeDuration,
                        child: widget.above,
                      ),
                    sheet,
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
