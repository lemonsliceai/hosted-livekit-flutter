import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter/semantics.dart';

import '../core/transcript.dart';
import 'theme.dart';
import 'transcript_thread.dart';

/// How long a line rests after its last change before it floats away.
const _hold = Duration(milliseconds: 3000);
const _enter = Duration(milliseconds: 450);
const _exit = Duration(milliseconds: 600);
const _rise = 64.0;
const _failedText = "Couldn't send. Try again.";

class _Line {
  const _Line(this.id, this.text, {required this.failed});

  final String id;
  final String text;
  final bool failed;
}

TranscriptMessage? _latestVisitorLine(List<TranscriptMessage> messages) {
  for (var index = messages.length - 1; index >= 0; index -= 1) {
    final message = messages[index];
    if (message.role == TranscriptRole.user &&
        message.kind != TranscriptKind.event &&
        message.text.trim().isNotEmpty) {
      return message;
    }
  }
  return null;
}

String? _stamp(List<TranscriptMessage> messages) {
  final latest = _latestVisitorLine(messages);
  return latest == null ? null : '${latest.id}\n${latest.text}';
}

/// What the visitor just said, typed or tapped, shown above the message panel while the
/// transcript is closed. A line pops in, rests, then floats up and away. Speech updates in
/// place as it is recognized. It doubles as the receipt that a message was sent.
class FloatingLines extends StatefulWidget {
  const FloatingLines({super.key, required this.messages, required this.enabled, required this.failures});

  final List<TranscriptMessage> messages;

  /// False while the transcript is open: the thread already shows every line.
  final bool enabled;

  /// Count of messages that could not be sent. Each increase shows a notice, even with the transcript open.
  final int failures;

  @override
  State<FloatingLines> createState() => _FloatingLinesState();
}

class _FloatingLinesState extends State<FloatingLines> {
  // The line on screen, or null once it has floated away. A new line replaces it, and the
  // switcher floats the old one off as the new one pops in.
  _Line? _line;
  Timer? _hideTimer;

  // Lines from before this mounted, or from while the transcript was open, are never replayed.
  // Set in initState: a lazy `late` initializer would first run after the first update and swallow it.
  String? _seen;
  int _seenFailures = 0;

  @override
  void initState() {
    super.initState();
    _seen = _stamp(widget.messages);
    _seenFailures = widget.failures;
  }

  @override
  void didUpdateWidget(FloatingLines old) {
    super.didUpdateWidget(old);
    final stamp = _stamp(widget.messages);
    if (stamp != _seen) {
      _seen = stamp;
      final latest = _latestVisitorLine(widget.messages);
      if (latest != null && widget.enabled) _show(_Line(latest.id, latest.text, failed: false));
    }
    if (!widget.enabled && old.enabled && _line?.failed == false) {
      _hide();
    }
    if (widget.failures != _seenFailures) {
      _seenFailures = widget.failures;
      _show(_Line('failed-${widget.failures}', _failedText, failed: true));
      SemanticsService.sendAnnouncement(View.of(context), _failedText, Directionality.of(context));
    }
  }

  void _show(_Line line) {
    // Speech updates in place: the same id keeps its key, so the switcher does not animate it.
    setState(() => _line = line);
    _hideTimer?.cancel();
    _hideTimer = Timer(_hold, _hide);
  }

  void _hide() {
    _hideTimer?.cancel();
    if (mounted) setState(() => _line = null);
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = reduceMotion(context);
    final line = _line;
    final current = line == null ? null : ValueKey(line.id);
    // A zero-height row above the panel. Lines hang off its top edge, so they follow the panel as it moves.
    return ExcludeSemantics(
      child: IgnorePointer(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: edge + 16),
          child: SizedBox(
            height: 0,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 10,
                  child: AnimatedSwitcher(
                    duration: _enter,
                    reverseDuration: _exit,
                    switchInCurve: Curves.easeOutBack,
                    switchOutCurve: Curves.easeInQuad,
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.bottomRight,
                      clipBehavior: Clip.none,
                      children: [...previous, ?current],
                    ),
                    transitionBuilder: (child, animation) => AnimatedBuilder(
                      animation: animation,
                      child: child,
                      builder: (context, child) {
                        final t = animation.value;
                        final entering = child?.key == current;
                        // With Reduce Motion on, lines fade in place. Otherwise a new line rises and
                        // grows into place, and the old one floats up and shrinks a little as it fades.
                        final dy = still ? 0.0 : (entering ? (1 - t) * 20 : -(1 - t) * _rise);
                        final scale = still ? 1.0 : (entering ? 0.85 + 0.15 * t : 1 - 0.06 * (1 - t));
                        return Opacity(
                          opacity: t.clamp(0.0, 1.0),
                          child: Transform.translate(
                            offset: Offset(0, dy),
                            child: Transform.scale(
                              scale: scale,
                              alignment: Alignment.bottomRight,
                              child: child,
                            ),
                          ),
                        );
                      },
                    ),
                    child: line == null
                        ? const SizedBox.shrink()
                        : Align(
                            key: current,
                            alignment: Alignment.bottomRight,
                            child: OutgoingBubble(
                              text: line.text,
                              failed: line.failed,
                              maxLines: 4,
                              shadow: true,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
