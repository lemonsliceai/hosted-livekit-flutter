// ─────────────────────────────────────────────────────────────────────────────
// THE REAL PART. This is the screen to copy into your app.
// It is the only screen in the example that uses `lib/lemonslice/`.
// ─────────────────────────────────────────────────────────────────────────────

// ignore_for_file: deprecated_member_use
import 'package:flutter/cupertino.dart';

import 'call_config.dart';
import 'lemonslice/lemonslice.dart';

/// The call. `LemonSliceCall` gets the whole screen, and the app adds only a way back out.
/// Everything it shows is set in `call_config.dart`.
///
/// The close button shows before a call and after one. During a call it steps aside, because
/// the call's own controls sit in that corner and hanging up is how the visitor leaves.
class CallScreen extends StatefulWidget {
  const CallScreen({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  bool _inCall = false;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return ColoredBox(
      color: const Color(0xFF0A0A0A),
      child: Stack(
        fit: StackFit.expand,
        children: [
          LemonSliceCall(
            startCallUrl: startCallUrl,
            // In your app, send the user's session to your backend. The example backend checks nothing.
            // headers: () async => {'Authorization': 'Bearer ${await getToken()}'},
            agentImageUrl: agentImageUrl,
            models: models,
            suggestions: suggestions,
            voicePipelinePicker: voicePipelinePicker,
            voicePipelinePickerStart: const VoicePipelineSettings(
              pipeline: voicePipeline,
              translateTo: translateTo,
              replyLanguage: replyLanguage,
            ),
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
