// Flutter 3.47 moved Material and Cupertino into their own packages. These imports still work and
// keep the folder building on Flutter 3.38 and later.
// ignore_for_file: deprecated_member_use

import 'package:flutter/cupertino.dart';

import 'glass.dart';
import 'theme.dart';

enum MicState { connecting, on, off }

/// Hang up, mute and transcript, stacked in the top corner over the video.
/// A control that is switched on turns white, the way call controls do across iOS.
/// A muted microphone keeps the resting fill and shows a red slashed icon.
class CallControls extends StatelessWidget {
  const CallControls({
    super.key,
    required this.mic,
    this.micDisabled = false,
    required this.transcriptOpen,
    this.transcriptDisabled = false,
    this.hidden = false,
    required this.onToggleMic,
    required this.onToggleTranscript,
    required this.onHangUp,
  });

  /// `connecting` until the microphone is published, then whether it is live.
  final MicState mic;

  /// True while a switch is in flight.
  final bool micDisabled;
  final bool transcriptOpen;

  /// True before the call is live, when there is nothing to open.
  final bool transcriptDisabled;

  /// Fades the controls out of the way. They cannot be pressed while hidden.
  final bool hidden;
  final VoidCallback onToggleMic;
  final VoidCallback onToggleTranscript;
  final VoidCallback onHangUp;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Positioned(
      top: top > edge ? top : edge,
      left: edge,
      child: ExcludeSemantics(
        excluding: hidden,
        child: Glass(
          borderRadius: BorderRadius.circular(27),
          padding: const EdgeInsets.all(5),
          hidden: hidden,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              RoundButton(
                icon: CupertinoIcons.phone_down_fill,
                label: 'Hang up',
                background: LsTheme.hangup,
                onPressed: onHangUp,
              ),
              RoundButton(
                icon: mic == MicState.off ? CupertinoIcons.mic_slash_fill : CupertinoIcons.mic_fill,
                label: mic == MicState.off ? 'Unmute' : 'Mute',
                on: mic == MicState.on,
                disabled: micDisabled || mic == MicState.connecting,
                tint: mic == MicState.off ? LsTheme.micOff : null,
                onPressed: onToggleMic,
              ),
              RoundButton(
                icon: CupertinoIcons.text_bubble_fill,
                label: transcriptOpen ? 'Hide transcript' : 'Show transcript',
                on: transcriptOpen,
                disabled: transcriptDisabled,
                onPressed: onToggleTranscript,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A 44 point round control.
class RoundButton extends StatelessWidget {
  const RoundButton({
    super.key,
    required this.icon,
    required this.label,
    this.on = false,
    this.disabled = false,
    this.background,
    this.tint,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool on;
  final bool disabled;
  final Color? background;
  final Color? tint;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      selected: on,
      enabled: !disabled,
      excludeSemantics: true,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: Size.zero,
        onPressed: disabled ? null : onPressed,
        pressedOpacity: 0.7,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: background ?? (on ? LsTheme.controlOn : LsTheme.control),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 22, color: tint ?? (on ? LsTheme.controlOnFg : LsTheme.fg)),
        ),
      ),
    );
  }
}
