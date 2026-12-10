// ─────────────────────────────────────────────────────────────────────────────
// THE REAL PART. This is the screen to copy into your app.
// It is the only screen in the example that uses `lib/lemonslice/`.
// Everything in `placeholder/` stands in for the app around it.
// ─────────────────────────────────────────────────────────────────────────────

// ignore_for_file: deprecated_member_use
import 'package:flutter/cupertino.dart';

import 'call_config.dart';
import 'characters.dart';
import 'lemonslice/lemonslice.dart';

/// The call with one character. `LemonSliceCall` gets the whole screen, and the app adds
/// only a way back out.
///
/// The close button shows before a call and after one. During a call it steps aside, because
/// the call's own controls sit in that corner and hanging up is how the visitor leaves.
class CallScreen extends StatefulWidget {
  const CallScreen({super.key, required this.character, required this.onClose});

  final Character character;
  final VoidCallback onClose;

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  bool _inCall = false;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final character = widget.character;
    return ColoredBox(
      color: const Color(0xFF0A0A0A),
      child: Stack(
        fit: StackFit.expand,
        children: [
          LemonSliceCall(
            // A new character is a new call screen, not the old one with a different face.
            key: ValueKey(character.id),
            startCallUrl: startCallUrl(character),
            // In your app, send the user's session to your backend. The example backend checks nothing.
            // headers: () async => {'Authorization': 'Bearer ${await getToken()}'},
            agentImageUrl: character.imageUrl,
            // If your backend's voice for this character is one of the listed voices, name it here
            // and the Suggested row shows its name.
            // suggestedVoiceId: character.voiceId,
            models: models,
            suggestions: character.suggestions,
            onStarted: () => setState(() => _inCall = true),
            // Also runs when a call fails to start. The start screen then shows why, so stay on it.
            onEnded: () => setState(() => _inCall = false),
          ),
          if (!_inCall)
            Positioned(
              top: top > 12 ? top : 12,
              left: 12,
              child: Semantics(
                button: true,
                label: 'Close',
                excludeSemantics: true,
                child: CupertinoButton(
                  onPressed: widget.onClose,
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  pressedOpacity: 0.6,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xE6262626)),
                    child: const Icon(CupertinoIcons.xmark, size: 17, color: Color(0xFFFFFFFF)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
