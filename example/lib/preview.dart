import 'package:flutter/widgets.dart';
import 'package:lemonslice_call/core/models.dart';
import 'package:lemonslice_call/core/suggestions.dart';
import 'package:lemonslice_call/core/transcript.dart';
import 'package:lemonslice_call/ui/call_controls.dart';
import 'package:lemonslice_call/ui/call_view.dart';
import 'package:lemonslice_call/ui/message_panel.dart';
import 'package:lemonslice_call/ui/pickers.dart';

const _imageUrl =
    'https://6ammc3n5zzf5ljnz.public.blob.vercel-storage.com/inf2-image-uploads/image-GWtrBABzAKQUQW1END8bNe8ohJwkvQ.png';

const _pills = [
  Suggestion('Hug your pet cat.'),
  Suggestion('Show me a dance move.'),
  Suggestion('Give me a rose please.'),
];

const _conversation = [
  TranscriptMessage(
    id: '1',
    role: TranscriptRole.agent,
    text: "Hi! I'm June. Pull up a chair, the bread's almost out of the oven.",
    isFinal: true,
    kind: TranscriptKind.transcription,
  ),
  TranscriptMessage(
    id: '2',
    role: TranscriptRole.user,
    text: 'Do a victory dance.',
    isFinal: true,
    kind: TranscriptKind.chat,
  ),
  TranscriptMessage(
    id: '3',
    role: TranscriptRole.agent,
    text: 'Ooh, come see! This is the one I do every time a loaf comes out perfect.',
    isFinal: true,
    kind: TranscriptKind.transcription,
  ),
  TranscriptMessage(
    id: '4',
    role: TranscriptRole.agent,
    text: 'June does a victory dance.',
    isFinal: true,
    kind: TranscriptKind.event,
  ),
];

/// The in-call screen with made-up data: no backend, no call, no credits. For working on the UI.
///
/// Turn it on with a dart define, in a debug run:
///
///   flutter run --dart-define=LEMONSLICE_PREVIEW=transcript
///
/// The value is a comma-separated list. One of `field`, `pills`, `transcript` picks how the
/// panel starts. Add `nopills`, `muted`, `ringing`, `idle` or `empty` to see those states.
/// `voices` opens the voice list instead, and `voices:<id>` names that voice as the suggested one.
/// `9x16` shows the taller video shape. `voiceonly` shows a voice-only call: the agent's image in a circle.
class Preview extends StatefulWidget {
  const Preview({super.key, required this.options});

  final String options;

  @override
  State<Preview> createState() => _PreviewState();
}

class _PreviewState extends State<Preview> {
  late final List<String> _flags = widget.options.split(',').map((flag) => flag.trim()).toList();
  late List<TranscriptMessage> _messages = _flags.contains('empty') ? [] : [..._conversation];
  late bool _muted = _flags.contains('muted');
  String _voiceId = '';

  @override
  void initState() {
    super.initState();
    final voices = _flags.where((flag) => flag == 'voices' || flag.startsWith('voices:')).firstOrNull;
    if (voices != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        showVoiceSheet(
          context,
          value: _voiceId,
          suggestedVoiceId: voices.contains(':') ? voices.split(':')[1] : null,
          onChanged: (id) => setState(() => _voiceId = id),
        );
      });
    }
  }

  Future<void> _say(String text) async {
    setState(() {
      _messages = [
        ..._messages,
        TranscriptMessage(
          id: '${_messages.length + 1}',
          role: TranscriptRole.user,
          text: text,
          isFinal: true,
          kind: TranscriptKind.chat,
        ),
      ];
    });
  }

  @override
  Widget build(BuildContext context) {
    final start =
        PanelStart.values.where((value) => _flags.contains(value.name)).firstOrNull ?? PanelStart.pills;
    return ColoredBox(
      color: const Color(0xFF0A0A0A),
      child: CallView(
        imageUrl: _imageUrl,
        avatarTrack: null,
        voiceOnly: _flags.contains('voiceonly'),
        aspectRatio: _flags.contains('9x16')
            ? LemonSliceAspectRatio.nineBySixteen
            : LemonSliceAspectRatio.twoByThree,
        live: !_flags.contains('ringing'),
        mic: _muted ? MicState.off : MicState.on,
        messages: _messages,
        pills: _flags.contains('nopills') ? const [] : _pills,
        idleSeconds: _flags.contains('idle') ? 12 : null,
        startPanel: start,
        onToggleMic: () => setState(() => _muted = !_muted),
        onSend: _say,
        onSelectPill: (pill) => _say(pill.label),
        onHangUp: () {},
      ),
    );
  }
}
