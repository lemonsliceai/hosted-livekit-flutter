import 'package:flutter/widgets.dart';

import '../core/transcript.dart';
import 'theme.dart';

const _fadeHeight = 20.0;

/// The conversation so far. The agent's lines are plain text, the visitor's are bubbles, and events sit
/// centered between them.
///
/// A stock reversed `ListView` with the platform's own scrolling: it is anchored to the newest
/// line, so new lines appear at the bottom without any code to keep up with them.
class TranscriptThread extends StatelessWidget {
  const TranscriptThread({super.key, required this.messages, this.controller});

  final List<TranscriptMessage> messages;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final turns = groupTurns(messages).where((turn) => turn.text.trim().isNotEmpty).toList().reversed.toList();
    return ShaderMask(
      // Lines dissolve as they scroll off the top.
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const [Color(0x00000000), Color(0xFF000000)],
        stops: [0, rect.height <= 0 ? 0 : (_fadeHeight / rect.height).clamp(0, 1)],
      ).createShader(rect),
      // Short conversations start at the top; long ones are anchored to the newest line.
      child: Align(
        alignment: Alignment.topCenter,
        child: ListView.separated(
          controller: controller,
          reverse: true,
          shrinkWrap: true,
          padding: const EdgeInsets.only(top: _fadeHeight, bottom: 12),
          itemCount: turns.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) => _Turn(key: ValueKey(turns[index].id), turn: turns[index]),
        ),
      ),
    );
  }
}

class _Turn extends StatelessWidget {
  const _Turn({super.key, required this.turn});

  final TranscriptMessage turn;

  @override
  Widget build(BuildContext context) {
    if (turn.kind == TranscriptKind.event) {
      return _ActionLine(turn.text);
    }
    if (turn.role == TranscriptRole.user) {
      return Align(
        alignment: Alignment.centerRight,
        child: OutgoingBubble(text: turn.text),
      );
    }
    return Text(turn.text, style: lsText);
  }
}

/// The visitor's line, as a bubble. Shared with the floating lines.
class OutgoingBubble extends StatelessWidget {
  const OutgoingBubble({
    super.key,
    required this.text,
    this.failed = false,
    this.maxLines,
    this.shadow = false,
  });

  final String text;
  final bool failed;
  final int? maxLines;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite ? constraints.maxWidth * 0.85 : double.infinity;
        return ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: failed ? LsTheme.surfaceSolid : LsTheme.bubbleOut,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomLeft: Radius.circular(18),
                bottomRight: Radius.circular(4),
              ),
              boxShadow: shadow
                  ? const [BoxShadow(color: Color(0x40000000), blurRadius: 20, offset: Offset(0, 4))]
                  : null,
            ),
            child: Text(
              text,
              maxLines: maxLines,
              overflow: maxLines == null ? null : TextOverflow.ellipsis,
              style: lsText.copyWith(color: failed ? LsTheme.error : LsTheme.bubbleOutFg),
            ),
          ),
        );
      },
    );
  }
}

/// A narrated action, such as "Ember does a victory dance.": muted, centered, in Inter Italic.
///
/// Inter, not the system font: Flutter on iOS draws SF's italic at its Display optical size, whose
/// thin, loose letters look broken at 16pt. Inter Italic is bundled in `assets/fonts/`.
class _ActionLine extends StatelessWidget {
  const _ActionLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: lsText.copyWith(
        color: LsTheme.fgMuted,
        fontFamily: 'LsInterItalic',
        package: 'lemonslice_call',
        fontStyle: FontStyle.italic,
      ),
    );
  }
}
