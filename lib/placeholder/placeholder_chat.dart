// ─────────────────────────────────────────────────────────────────────────────
// PLACEHOLDER. Not part of the LemonSlice call. Do not copy this into your app.
// Everything in this folder stands in for the app around the call.
// The real part is `call_screen.dart` and `lemonslice/`.
// ─────────────────────────────────────────────────────────────────────────────

// ignore_for_file: deprecated_member_use
import 'package:flutter/cupertino.dart';

import '../characters.dart';
import 'gray.dart';

/// The same for everyone. Nothing here is sent or stored.
const _thread = [
  (mine: false, text: 'Hi! Are you free right now?'),
  (mine: true, text: "Yeah, what's up?"),
  (mine: false, text: 'I have something to show you. Video call me?'),
  (mine: true, text: 'Calling in a sec.'),
];

const _text = TextStyle(color: Gray.text, fontSize: 16, height: 22 / 16, decoration: TextDecoration.none);

/// A text conversation with one character, kept plain: a few canned lines and a message field
/// that does nothing. The one thing that works is the video button, which opens the call.
/// It is the only thing drawn in white.
class PlaceholderChat extends StatelessWidget {
  const PlaceholderChat({super.key, required this.character, required this.onBack, required this.onCall});

  final Character character;
  final VoidCallback onBack;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    return ColoredBox(
      color: Gray.background,
      child: Padding(
        padding: EdgeInsets.only(
          top: insets.top,
          bottom: insets.bottom > 16 ? insets.bottom : 16,
          left: 16,
          right: 16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 44,
              child: Row(
                children: [
                  _HeaderButton(
                    label: 'Back',
                    onTap: onBack,
                    child: const Icon(CupertinoIcons.chevron_left, size: 20, color: Gray.muted),
                  ),
                  Expanded(
                    child: Text(character.name, textAlign: TextAlign.center, maxLines: 1, style: _text),
                  ),
                  _HeaderButton(
                    label: 'Video call ${character.name}',
                    onTap: onCall,
                    child: const Icon(CupertinoIcons.video_camera_solid, size: 28, color: Gray.real),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Column(
                  spacing: 8,
                  children: [
                    for (final message in _thread)
                      Align(
                        alignment: message.mine ? Alignment.centerRight : Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: 0.8,
                          alignment: message.mine ? Alignment.centerRight : Alignment.centerLeft,
                          child: Align(
                            alignment: message.mine ? Alignment.centerRight : Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: message.mine ? Gray.surfaceRaised : Gray.surface,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(message.text, style: _text),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            // For looks only.
            ExcludeSemantics(
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(color: Gray.surface, borderRadius: BorderRadius.circular(12)),
                child: Text('Message', style: _text.copyWith(color: Gray.muted)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({required this.label, required this.onTap, required this.child});

  final String label;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox.square(dimension: 44, child: Center(child: child)),
      ),
    );
  }
}
