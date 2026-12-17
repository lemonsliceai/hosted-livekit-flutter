import 'package:flutter/widgets.dart';
import 'package:livekit_client/livekit_client.dart';

import '../core/models.dart';
import '../core/suggestions.dart';
import '../core/transcript.dart';
import 'action_bar.dart';
import 'call_controls.dart';
import 'call_stage.dart';
import 'floating_lines.dart';
import 'glass.dart';
import 'message_panel.dart';
import 'theme.dart';

/// The call as it looks: the agent's video, the controls, and the message panel. It takes plain
/// values and knows nothing about the room, so it can be shown with made-up data.
/// `CallRoom` feeds it from a live call.
class CallView extends StatefulWidget {
  const CallView({
    super.key,
    this.imageUrl,
    required this.avatarTrack,
    this.voiceOnly = false,
    this.aspectRatio = LemonSliceAspectRatio.twoByThree,
    required this.live,
    required this.mic,
    this.micDisabled = false,
    required this.messages,
    required this.pills,
    required this.idleSeconds,
    this.startPanel = PanelStart.pills,
    required this.onToggleMic,
    required this.onSend,
    required this.onSelectPill,
    required this.onHangUp,
  });

  /// Shown until the agent's video arrives.
  final String? imageUrl;
  final VideoTrack? avatarTrack;

  /// No avatar video: the agent's image in a circle.
  final bool voiceOnly;

  /// Shape of the video.
  final LemonSliceAspectRatio aspectRatio;

  /// False while the call rings. The message panel appears once it is true.
  final bool live;
  final MicState mic;
  final bool micDisabled;
  final List<TranscriptMessage> messages;
  final List<Suggestion> pills;

  /// Seconds until an idle call ends, or null while there is no warning.
  final int? idleSeconds;
  final PanelStart startPanel;
  final VoidCallback onToggleMic;

  /// Throws when the message could not be sent.
  final Future<void> Function(String text) onSend;

  /// Throws when the pill could not be sent.
  final Future<void> Function(Suggestion pill) onSelectPill;
  final VoidCallback onHangUp;

  @override
  State<CallView> createState() => _CallViewState();
}

class _CallViewState extends State<CallView> {
  late bool _transcriptOpen = widget.startPanel == PanelStart.transcript;
  int _sendFailures = 0;

  // A tap on the video clears the controls and the message panel away. The next tap brings them back.
  bool _hidden = false;

  // A failed send shows a notice. The composer keeps the text so it can be sent again.
  Future<void> _send(String text) async {
    try {
      await widget.onSend(text);
    } catch (_) {
      if (mounted) setState(() => _sendFailures += 1);
      rethrow;
    }
  }

  Future<void> _select(Suggestion pill) async {
    try {
      await widget.onSelectPill(pill);
    } catch (error) {
      debugPrint('[lemonslice] could not send the message: $error');
      if (mounted) setState(() => _sendFailures += 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    final top = insets.top > edge ? insets.top : edge;
    // The panel rides on top of the keyboard, and the agent moves up by half as much, so it stays
    // centered in the space the keyboard leaves. Flutter moves the inset with the keyboard frame by frame.
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;

    return LayoutBuilder(
      builder: (context, constraints) {
        final roomHeight = constraints.maxHeight;
        return Stack(
          fit: StackFit.expand,
          children: [
            Transform.translate(
              offset: Offset(0, -keyboard / 2),
              child: CallStage(
                imageUrl: widget.imageUrl,
                avatarTrack: widget.avatarTrack,
                voiceOnly: widget.voiceOnly,
                aspectRatio: widget.aspectRatio,
              ),
            ),
            if (widget.live)
              Transform.translate(
                offset: Offset(0, -keyboard),
                child: MessagePanel(
                  open: _transcriptOpen,
                  onOpenChange: (open) => setState(() => _transcriptOpen = open),
                  hidden: _hidden,
                  onHiddenChange: (hidden) => setState(() => _hidden = hidden),
                  startMinimized: widget.startPanel == PanelStart.field,
                  keyboardUp: keyboard > 0,
                  maxHeight: roomHeight - keyboard - top - edge * 2,
                  messages: widget.messages,
                  pills: widget.pills,
                  onSelectPill: (pill) => _select(pill),
                  onSend: _send,
                  above: FloatingLines(
                    messages: widget.messages,
                    enabled: !_transcriptOpen,
                    failures: _sendFailures,
                  ),
                ),
              )
            else
              const CallingBar(),

            // After the panel, which catches touches across the whole screen.
            CallControls(
              mic: widget.mic,
              micDisabled: widget.micDisabled,
              transcriptOpen: _transcriptOpen,
              transcriptDisabled: !widget.live,
              hidden: _hidden,
              onToggleMic: widget.onToggleMic,
              onToggleTranscript: () => setState(() => _transcriptOpen = !_transcriptOpen),
              onHangUp: widget.onHangUp,
            ),

            if (widget.idleSeconds != null)
              Positioned(
                top: top,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Center(
                    child: Glass(
                      borderRadius: BorderRadius.circular(22),
                      child: SizedBox(
                        height: 44,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Center(
                            widthFactor: 1,
                            child: Semantics(
                              liveRegion: true,
                              child: Text(
                                'Still there? Ending in ${widget.idleSeconds}s',
                                textScaler: controlScaler(context),
                                style: lsText.copyWith(
                                  fontWeight: FontWeight.w500,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
