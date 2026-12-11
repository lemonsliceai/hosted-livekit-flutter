// Flutter 3.47 moved Material and Cupertino into their own packages. These imports still work and
// keep the folder building on Flutter 3.38 and later.
// ignore_for_file: deprecated_member_use

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

/// How tall the message field is. It is a capsule, so its corner radius is half of this.
const double composerHeight = 52;

/// The message field. Return on the keyboard sends, and so does the arrow.
class Composer extends StatefulWidget {
  const Composer({super.key, required this.onSend});

  /// Throws when the message could not be sent. The text then stays, to be sent again.
  final Future<void> Function(String text) onSend;

  @override
  State<Composer> createState() => _ComposerState();
}

class _ComposerState extends State<Composer> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final next = _controller.text.trim();
    if (next.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await widget.onSend(next);
      _controller.clear();
    } catch (error) {
      debugPrint('[lemonslice] could not send the message: $error');
    } finally {
      if (mounted) setState(() => _sending = false);
      // Keep the keyboard up so the next line can be typed straight away.
      if (mounted) _focus.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final empty = _controller.text.trim().isEmpty;
    return Container(
      height: composerHeight,
      decoration: BoxDecoration(
        color: LsTheme.pill,
        borderRadius: BorderRadius.circular(composerHeight / 2),
        border: Border.all(color: LsTheme.pillBorder),
      ),
      padding: const EdgeInsets.only(right: 7),
      child: Row(
        children: [
          Expanded(
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: controlScaler(context)),
              child: CupertinoTextField(
                controller: _controller,
                focusNode: _focus,
                placeholder: 'Message',
                placeholderStyle: lsText.copyWith(color: LsTheme.placeholder, height: 1.2),
                style: lsText.copyWith(height: 1.2),
                padding: const EdgeInsets.only(left: 19, right: 12),
                decoration: null,
                cursorColor: LsTheme.fg,
                keyboardAppearance: Brightness.dark,
                textInputAction: TextInputAction.send,
                maxLength: 2000,
                maxLengthEnforcement: MaxLengthEnforcement.enforced,
                onSubmitted: (_) => _submit(),
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'Send message',
            enabled: !empty && !_sending,
            excludeSemantics: true,
            child: CupertinoButton(
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              onPressed: empty || _sending ? null : _submit,
              pressedOpacity: 0.7,
              child: Container(
                width: 48,
                height: 36,
                decoration: BoxDecoration(color: LsTheme.primary, borderRadius: BorderRadius.circular(18)),
                child: const Center(child: _SendArrow()),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The send arrow, drawn as strokes so it can be as heavy as the Expo app's semibold SF Symbol.
/// The Cupertino icon font has one thin weight, and a glyph should never be thickened by hand.
class _SendArrow extends StatelessWidget {
  const _SendArrow();

  @override
  Widget build(BuildContext context) =>
      const CustomPaint(size: Size.square(16), painter: _ArrowPainter(LsTheme.primaryFg));
}

class _ArrowPainter extends CustomPainter {
  const _ArrowPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 2.25;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final mid = size.width / 2;
    const inset = stroke / 2;
    final arm = size.width * 0.4;
    canvas.drawLine(Offset(mid, size.height - inset), Offset(mid, inset), paint);
    canvas.drawPath(
      Path()
        ..moveTo(mid - arm, inset + arm)
        ..lineTo(mid, inset)
        ..lineTo(mid + arm, inset + arm),
      paint,
    );
  }

  @override
  bool shouldRepaint(_ArrowPainter old) => old.color != color;
}
