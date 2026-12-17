import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:livekit_client/livekit_client.dart';

import '../core/idle_countdown.dart';
import '../core/models.dart';
import '../core/room.dart';
import '../core/suggestions.dart';
import '../core/transcript.dart';
import 'call_controls.dart';
import 'call_view.dart';

const micBlockedMessage = 'Microphone access is off. Allow it in Settings, then try again.';

/// Errors caused by missing mic permission. WebRTC on iOS reports it in a few ways.
bool _isMicPermissionDenied(Object error) {
  final text = error.toString().toLowerCase();
  return text.contains('notallowed') ||
      text.contains('permission') ||
      text.contains('securityerror') ||
      text.contains('denied');
}

/// The avatar's camera track, or null until the avatar has joined and published.
VideoTrack? avatarVideo(Room room) {
  for (final participant in room.remoteParticipants.values) {
    for (final publication in participant.videoTrackPublications) {
      final track = publication.track;
      if (publication.source == TrackSource.camera && track != null && publication.subscribed) return track;
    }
  }
  return null;
}

/// Whether the agent's voice has arrived in a voice-only call: a microphone track from someone other
/// than the visitor and the avatar. In a voice-only call the agent itself speaks.
bool agentVoice(Room room) {
  for (final participant in room.remoteParticipants.values) {
    if (participant.identity.contains('lemonslice-avatar')) continue;
    for (final publication in participant.audioTrackPublications) {
      if (publication.source == TrackSource.microphone && publication.track != null && publication.subscribed) {
        return true;
      }
    }
  }
  return false;
}

/// The live call. It joins the room, reads it, and hands plain values to [CallView], which draws
/// them. Until the agent's video arrives the screen shows the ringing state. Removing it leaves the room.
class CallRoom extends StatefulWidget {
  const CallRoom({
    super.key,
    required this.connection,
    this.imageUrl,
    this.portraitImage,
    required this.suggestions,
    this.voiceOnly = false,
    this.aspectRatio = LemonSliceAspectRatio.twoByThree,
    required this.onAvatarReady,
    required this.onEnd,
    required this.onDisconnected,
    required this.onError,
    this.onUserTranscript,
    this.onAgentTranscript,
  });

  final RoomConnection connection;

  /// Shown until the agent's video arrives.
  final String? imageUrl;

  /// The image the call started on, so the pill for the agent's current image is hidden.
  final String? portraitImage;
  final List<Suggestion> suggestions;

  /// No avatar video. The call is live once the agent's voice arrives.
  final bool voiceOnly;

  /// Shape of the video.
  final LemonSliceAspectRatio aspectRatio;
  final VoidCallback onAvatarReady;

  /// The visitor hung up, or the call went idle.
  final VoidCallback onEnd;

  /// The room closed from the other side.
  final VoidCallback onDisconnected;
  final ValueChanged<String> onError;

  /// Moderation hooks, passed on to the transcript.
  final TranscriptCallback? onUserTranscript;
  final TranscriptCallback? onAgentTranscript;

  @override
  State<CallRoom> createState() => _CallRoomState();
}

class _CallRoomState extends State<CallRoom> {
  late final Room _room = Room(roomOptions: const RoomOptions(adaptiveStream: true, dynacast: true));
  late final EventsListener<RoomEvent> _events = _room.createListener();
  late final TranscriptController _transcript = TranscriptController(
    _room,
    sessionId: () => widget.connection.sessionId,
    // Read from the widget each time, so a rebuild with new callbacks takes effect.
    onUserTranscript: (text, sessionId) => widget.onUserTranscript?.call(text, sessionId),
    onAgentTranscript: (text, sessionId) => widget.onAgentTranscript?.call(text, sessionId),
  );
  late final IdleCountdown _idle = IdleCountdown(_room, onElapsed: () => widget.onEnd());
  late final SceneImageWatcher _scene = SceneImageWatcher(_room, widget.portraitImage);
  LocalParticipant? _local;
  bool _leaving = false;
  bool _micPending = false;
  bool _micPublished = false;
  bool _reportedLive = false;

  // The labels of the pills tapped in this call. A tapped pill is used up and does not come back.
  final _used = <String>[];

  @override
  void initState() {
    super.initState();
    // Every listener is in place before joining, so nothing the agent sends first is missed.
    for (final notifier in [_transcript, _idle, _scene]) {
      notifier.addListener(_rebuild);
    }
    _events
      ..listen((_) => _rebuild())
      ..on<RoomDisconnectedEvent>((_) {
        if (!_leaving) widget.onDisconnected();
      });
    unawaited(_join());
  }

  Future<void> _join() async {
    try {
      await _room.connect(widget.connection.serverUrl, widget.connection.token);
      if (_leaving) return;
      _local = _room.localParticipant?..addListener(_rebuild);
      _rebuild();
      await _room.localParticipant?.setMicrophoneEnabled(true);
    } catch (error) {
      // Hanging up cancels a connect or a mic publish still in flight. That is expected.
      if (_leaving) return;
      widget.onError(_isMicPermissionDenied(error) ? micBlockedMessage : error.toString());
    }
  }

  void _rebuild() {
    if (!mounted) return;
    setState(() {});
    if (_isLive() && !_reportedLive) {
      _reportedLive = true;
      widget.onAvatarReady();
    }
  }

  bool _isLive() => widget.voiceOnly ? agentVoice(_room) : avatarVideo(_room) != null;

  @override
  void dispose() {
    _leaving = true;
    _local?.removeListener(_rebuild);
    for (final notifier in [_transcript, _idle, _scene]) {
      notifier.removeListener(_rebuild);
      notifier.dispose();
    }
    _events.dispose();
    unawaited(_room.disconnect().whenComplete(_room.dispose));
    super.dispose();
  }

  Future<void> _toggleMic() async {
    final local = _room.localParticipant;
    if (local == null) return;
    setState(() => _micPending = true);
    try {
      await local.setMicrophoneEnabled(!local.isMicrophoneEnabled());
    } catch (error) {
      debugPrint('[lemonslice] could not switch the microphone: $error');
    } finally {
      if (mounted) setState(() => _micPending = false);
    }
  }

  Future<void> _select(Suggestion pill) async {
    // A tapped action pill leaves unless sticky. Scene pills stay; the one for the image the agent is on is hidden.
    final leaves = !pill.sticky && pill.image == null;
    if (leaves) setState(() => _used.add(pill.label));
    try {
      // The request first, then the line it announces. One action at a time on the agent:
      // tapped during another action, this is answered, not done.
      await requestScene(_room, pill);
      await _transcript.send(pill.message);
    } catch (_) {
      // It was not sent, so the pill comes back to be tapped again.
      if (mounted) setState(() => _used.remove(pill.label));
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final avatarTrack = widget.voiceOnly ? null : avatarVideo(_room);
    final live = _isLive();
    final micOn = _room.localParticipant?.isMicrophoneEnabled() ?? false;
    // The microphone publishes a moment after the room is joined. Until then it is not muted, just not there yet.
    if (micOn) _micPublished = true;
    final mic = micOn ? MicState.on : (_micPublished || live ? MicState.off : MicState.connecting);

    // A pill with `turns` leaves after that many visitor messages: spoken, typed, or a tapped pill.
    final visitorTurns = _transcript.messages
        .where((message) => message.role == TranscriptRole.user && message.text.trim().isNotEmpty)
        .length;
    final pills = visiblePills(
      widget.suggestions,
      visitorTurns,
      _scene.image,
    ).where((pill) => !_used.contains(pill.label)).toList();

    return CallView(
      imageUrl: widget.imageUrl,
      avatarTrack: avatarTrack,
      voiceOnly: widget.voiceOnly,
      aspectRatio: widget.aspectRatio,
      live: live,
      mic: mic,
      micDisabled: _micPending,
      messages: _transcript.messages,
      pills: pills,
      idleSeconds: _idle.seconds,
      onToggleMic: () => unawaited(_toggleMic()),
      onSend: _transcript.send,
      onSelectPill: _select,
      onHangUp: widget.onEnd,
    );
  }
}
