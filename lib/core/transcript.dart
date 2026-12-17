// Avoid editing. Part of the interface to LemonSlice: updates from LemonSlice replace this file.
// Keep one thing when they do: the moderation hooks are callbacks passed in (see `runTranscriptHook`),
// because an app cannot edit a package it installs.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:livekit_client/livekit_client.dart';

/// Text-stream topic LiveKit agents read.
const _chatTopic = 'lk.chat';

/// Data-channel topic kept by `useChat` for older clients.
const _legacyChatTopic = 'lk-chat-topic';
const _transcriptionTopic = 'lk.transcription';

/// Worker → app: a prompted clip's caption. Other statuses on this topic are ignored.
const _actionTopic = 'agent/events';

enum TranscriptRole { agent, user }

enum TranscriptKind { chat, transcription, event }

@immutable
class TranscriptMessage {
  const TranscriptMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.isFinal,
    required this.kind,
  });

  final String id;
  final TranscriptRole role;
  final String text;

  /// False while a transcription segment is still interim.
  final bool isFinal;
  final TranscriptKind kind;

  TranscriptMessage withText(String text) =>
      TranscriptMessage(id: id, role: role, text: text, isFinal: isFinal, kind: kind);
}

int _localId = 0;

/// Ids for messages that arrive without one. Only has to be unique within this app session.
String _nextLocalId() {
  _localId += 1;
  return 'local-${DateTime.now().millisecondsSinceEpoch}-$_localId';
}

String messageText(String raw) {
  final trimmed = raw.trim();
  if (!trimmed.startsWith('{')) return trimmed;
  try {
    final parsed = jsonDecode(trimmed);
    final text = parsed is Map ? parsed['text'] : null;
    if (text is String && text.trim().isNotEmpty) return text.trim();
  } catch (_) {
    // The chunk is plain text that happens to start with a brace.
  }
  return trimmed;
}

/// Same rule as livekit-client's `compareVersions`: numeric, dot by dot.
int _compareVersions(String a, String b) {
  final left = a.split('.').map((part) => int.tryParse(part) ?? 0).toList();
  final right = b.split('.').map((part) => int.tryParse(part) ?? 0).toList();
  for (var index = 0; index < left.length || index < right.length; index += 1) {
    final x = index < left.length ? left[index] : 0;
    final y = index < right.length ? right[index] : 0;
    if (x != y) return x > y ? 1 : -1;
  }
  return 0;
}

/// Flutter's SDK only exposes the server version, not whether it is LiveKit Cloud. Cloud reports a
/// current version, so the version alone gives the right answer there.
bool _serverSupportsDataStreams(Room room) {
  final version = room.serverVersion;
  return version != null && version.isNotEmpty && _compareVersions(version, '1.8.2') > 0;
}

/// Whether a closed transcription stream is a final line.
bool isFinalTranscription(Map<String, String> attributes) {
  final value = attributes['lk.transcription_final'];
  return value == null || value == 'true';
}

TranscriptRole _roleFor(Room room, String? identity) =>
    identity != null && identity.isNotEmpty && identity == room.localParticipant?.identity
    ? TranscriptRole.user
    : TranscriptRole.agent;

List<TranscriptMessage> upsert(List<TranscriptMessage> messages, TranscriptMessage next) {
  final index = messages.indexWhere((message) => message.id == next.id);
  if (index == -1) return [...messages, next];
  if (messages[index].isFinal && !next.isFinal) return messages;
  final copy = [...messages];
  copy[index] = next;
  return copy;
}

/// A moderation hook: one final line of the conversation, and the LemonSlice session it belongs to.
/// It may be async; nothing waits for it.
typedef TranscriptCallback = FutureOr<void> Function(String transcript, String? sessionId);

/// Calls a moderation hook. The hook is the app's code: if it throws, now or later in a Future, the error
/// is logged and the transcript keeps working.
void runTranscriptHook(TranscriptCallback? hook, String text, String? sessionId) {
  if (hook == null) return;
  void report(Object error) => debugPrint('[lemonslice] a transcript hook threw: $error');
  try {
    final result = hook(text, sessionId);
    if (result is Future<void>) unawaited(result.catchError(report));
  } catch (error) {
    report(error);
  }
}

/// Speech arrives on `lk.transcription` as text deltas, so each chunk updates the message before
/// the segment closes. Typed messages go out the same way LiveKit's `useChat` sends them: a text
/// stream on `lk.chat`, then the legacy `lk-chat-topic` packet. The message id is the text-stream id.
///
/// Keep this alive for the whole call even when no transcript is shown: it also sends typed
/// messages, counts visitor turns, and feeds the moderation hooks.
class TranscriptController extends ChangeNotifier {
  TranscriptController(
    this._room, {
    required String? Function() sessionId,
    this.onUserTranscript,
    this.onAgentTranscript,
  }) : _sessionId = sessionId {
    _scopedSessionId = _sessionId();
    _room.registerTextStreamHandler(_transcriptionTopic, _onTranscription);
    _room.registerTextStreamHandler(_chatTopic, _onChat);
    _listener = _room.createListener()..on<DataReceivedEvent>(_onData);
  }

  final Room _room;
  final String? Function() _sessionId;

  /// Moderation hooks. Each final spoken or typed line reaches one of them once.
  final TranscriptCallback? onUserTranscript;
  final TranscriptCallback? onAgentTranscript;
  late final EventsListener<RoomEvent> _listener;
  var _processed = <String>{};
  String? _scopedSessionId;
  bool _cancelled = false;
  List<TranscriptMessage> _messages = const [];

  List<TranscriptMessage> get messages => _messages;

  Set<String> _transcriptsFor(String? activeSessionId) {
    if (_scopedSessionId != activeSessionId) {
      _processed = <String>{};
      _scopedSessionId = activeSessionId;
    }
    return _processed;
  }

  void _commit(TranscriptMessage message) {
    if (_cancelled || message.text.isEmpty) return;
    final next = upsert(_messages, message);
    if (!identical(next, _messages)) {
      _messages = next;
      notifyListeners();
    }
    final sessionId = _sessionId();
    final processed = _transcriptsFor(sessionId);
    if (!message.isFinal || message.kind == TranscriptKind.event || processed.contains(message.id)) return;
    processed.add(message.id);
    final hook = message.role == TranscriptRole.user ? onUserTranscript : onAgentTranscript;
    runTranscriptHook(hook, message.text, sessionId);
  }

  // Hanging up cuts off any line still streaming. That is expected, not an error.
  void _reportStreamError(Object error) {
    if (_cancelled || _room.connectionState == ConnectionState.disconnected) return;
    debugPrint('[lemonslice] could not read a transcript stream: $error');
  }

  void _onTranscription(TextStreamReader reader, String identity) {
    if (identity.contains('lemonslice-avatar')) return;
    final info = reader.info;
    final attributes = info?.attributes ?? const <String, String>{};
    final segmentId = attributes['lk.segment_id'];
    final id = segmentId != null && segmentId.isNotEmpty ? segmentId : (info?.id ?? _nextLocalId());
    final role = _roleFor(_room, identity);

    unawaited(() async {
      final bytes = <int>[];
      try {
        await for (final chunk in reader) {
          if (_cancelled) return;
          bytes.addAll(chunk.content);
          final text = messageText(utf8.decode(bytes, allowMalformed: true));
          if (text.isEmpty) continue;
          _commit(
            TranscriptMessage(
              id: id,
              role: role,
              text: text,
              isFinal: false,
              kind: TranscriptKind.transcription,
            ),
          );
        }
      } catch (error) {
        _reportStreamError(error);
      }
      if (_cancelled) return;
      final text = messageText(utf8.decode(bytes, allowMalformed: true));
      if (text.isEmpty) return;
      _commit(
        TranscriptMessage(
          id: id,
          role: role,
          text: text,
          isFinal: isFinalTranscription(reader.info?.attributes ?? attributes),
          kind: TranscriptKind.transcription,
        ),
      );
    }());
  }

  void _onChat(TextStreamReader reader, String identity) {
    unawaited(() async {
      String raw;
      try {
        raw = await reader.readAll();
      } catch (error) {
        _reportStreamError(error);
        raw = '';
      }
      final text = messageText(raw);
      if (_cancelled || text.isEmpty) return;
      _commit(
        TranscriptMessage(
          id: reader.info?.id ?? _nextLocalId(),
          role: _roleFor(_room, identity),
          text: text,
          isFinal: true,
          kind: TranscriptKind.chat,
        ),
      );
    }());
  }

  void _onData(DataReceivedEvent event) {
    if (event.topic == _legacyChatTopic) {
      Object? parsed;
      try {
        parsed = jsonDecode(utf8.decode(event.data));
      } catch (_) {
        return;
      }
      if (parsed is! Map || parsed['ignoreLegacy'] == true || parsed['message'] is! String) return;
      final text = (parsed['message'] as String).trim();
      if (text.isEmpty) return;
      final id = parsed['id'];
      _commit(
        TranscriptMessage(
          id: id is String && id.isNotEmpty ? id : _nextLocalId(),
          role: _roleFor(_room, event.participant?.identity ?? event.participantIdentity),
          text: text,
          isFinal: true,
          kind: TranscriptKind.chat,
        ),
      );
    } else if (event.topic == _actionTopic) {
      Object? data;
      try {
        data = jsonDecode(utf8.decode(event.data));
      } catch (_) {
        return;
      }
      if (data is! Map || data['type'] != 'action' || data['status'] != 'caption') return;
      final value = data['event'];
      final text = value is String ? value.trim() : '';
      if (text.isEmpty) return;
      // What the agent did, between the lead-in and the follow-up.
      _commit(
        TranscriptMessage(
          id: _nextLocalId(),
          role: TranscriptRole.agent,
          text: text,
          isFinal: true,
          kind: TranscriptKind.event,
        ),
      );
    }
  }

  /// Sends a typed line. Throws when it could not be sent.
  Future<void> send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final local = _room.localParticipant;
    if (local == null) throw StateError('Not connected');
    final sentSessionId = _sessionId();
    final info = await local.sendText(trimmed, options: SendTextOptions(topic: _chatTopic));
    if (_cancelled) return;
    _messages = upsert(
      _messages,
      TranscriptMessage(
        id: info.id,
        role: TranscriptRole.user,
        text: trimmed,
        isFinal: true,
        kind: TranscriptKind.chat,
      ),
    );
    notifyListeners();
    final processed = _transcriptsFor(_sessionId());
    if (!processed.contains(info.id)) {
      processed.add(info.id);
      runTranscriptHook(onUserTranscript, trimmed, sentSessionId);
    }
    final legacy = {
      'id': info.id,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'message': trimmed,
      'ignoreLegacy': _serverSupportsDataStreams(_room),
    };
    try {
      await local.publishData(utf8.encode(jsonEncode(legacy)), reliable: true, topic: _legacyChatTopic);
    } catch (error) {
      debugPrint('[lemonslice] could not send message in legacy chat format: $error');
    }
  }

  @override
  void dispose() {
    _cancelled = true;
    _listener.dispose();
    _room.unregisterTextStreamHandler(_transcriptionTopic);
    _room.unregisterTextStreamHandler(_chatTopic);
    super.dispose();
  }
}

/// Consecutive speech segments from the same speaker read as one turn.
List<TranscriptMessage> groupTurns(List<TranscriptMessage> messages) {
  final groups = <TranscriptMessage>[];
  for (final message in messages) {
    final last = groups.isEmpty ? null : groups.last;
    if (last != null &&
        last.kind == TranscriptKind.transcription &&
        message.kind == TranscriptKind.transcription &&
        last.role == message.role) {
      groups[groups.length - 1] = last.withText(
        '${last.text} ${message.text}'.replaceAll(RegExp(r'\s+'), ' ').trim(),
      );
    } else {
      groups.add(message);
    }
  }
  return groups;
}
