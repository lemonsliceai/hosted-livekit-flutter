// Avoid editing. Mirrors core/suggestions.ts in the Expo and web packages.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:livekit_client/livekit_client.dart';

/// Worker → app. A scene clip that is done names the image the agent is on now.
const _agentEventsTopic = 'agent/events';

/// The JPEG of a scene the agent just landed on. The data message only names this stream.
const _sceneImageTopic = 'ls.scene-image';

/// App → worker: a scene pill was tapped. Sent just before the pill's text goes as a typed line.
const _sceneRequestTopic = 'ls.scene-request';

/// A pill over the call. Tapping one sends its label (or `chatMessage`) as the visitor's line; if
/// another action is already in flight, the agent answers it but does not perform it.
@immutable
class Suggestion {
  const Suggestion(this.label, {this.chatMessage, this.turns, this.sticky = false, this.image, this.prompt});

  /// The web package's `{ label, chatMessage?, turns?, sticky?, image?, roleplayPrompt? }`.
  /// Null if it has no label.
  static Suggestion? fromJson(Object? json) {
    if (json is! Map) return null;
    final label = json['label'];
    if (label is! String || label.trim().isEmpty) return null;
    String? text(Object? value) => value is String && value.trim().isNotEmpty ? value : null;
    final turns = json['turns'];
    return Suggestion(
      label,
      chatMessage: text(json['chatMessage']),
      turns: turns is num ? turns.toInt() : null,
      sticky: json['sticky'] == true,
      image: text(json['image']),
      prompt: text(json['roleplayPrompt']) ?? text(json['prompt']),
    );
  }

  /// Shown on the pill. Sent as the visitor's line unless `chatMessage` is set.
  final String label;

  /// Sent in place of the label.
  final String? chatMessage;

  /// Keeps an action pill after a tap, so it can be tapped again. By default it leaves.
  final bool sticky;

  /// The line a tap sends.
  String get message => chatMessage?.trim().isNotEmpty == true ? chatMessage!.trim() : label.trim();

  /// Hide after this many visitor messages (spoken, typed, or a tapped pill). Null keeps it for the call.
  final int? turns;

  /// Scene change: the clip ends on this public https image, which then stays as the reference.
  final String? image;

  /// Scene pills only. Replaces the default scene clip prompt; the agent appends its scene rules.
  final String? prompt;
}

/// Pills still worth showing. A pill with `turns` leaves after that many visitor messages,
/// and the pill for the image the agent is already on is hidden.
List<Suggestion> visiblePills(List<Suggestion> suggestions, int visitorTurns, String? sceneImage) => suggestions
    .where((pill) => pill.label.trim().isNotEmpty)
    .where(
      (pill) =>
          (pill.turns == null || visitorTurns < pill.turns!) &&
          (pill.image == null || pill.image != sceneImage),
    )
    .toList();

/// Tell the agent a scene pill was tapped. Send the pill's message as a typed line right after:
/// both ride the same reliable channel, so the request lands first.
Future<void> requestScene(Room room, Suggestion pill) async {
  final image = pill.image;
  if (image == null) return;
  final request = {
    'type': 'scene',
    'text': pill.message,
    'image': image,
    if (pill.prompt != null) 'prompt': pill.prompt,
  };
  await room.localParticipant?.publishData(
    utf8.encode(jsonEncode(request)),
    reliable: true,
    topic: _sceneRequestTopic,
  );
}

/// The image the agent is on: the call's first one, then each finished scene clip's end frame.
///
/// Only used to hide the pill for the scene the agent is already in. A frame that arrives as a byte
/// stream is named `stream:<id>`, which never matches a pill, the same as the web's blob URL.
class SceneImageWatcher extends ChangeNotifier {
  SceneImageWatcher(this._room, this._image) {
    _room.registerByteStreamHandler(_sceneImageTopic, (reader, _) async {
      final id = reader.info?.id;
      if (id == null) return;
      await reader.readAll();
      if (_disposed) return;
      _frames.add(id);
      if (_wanted == id) _set('stream:$id');
    });
    _listener = _room.createListener()..on<DataReceivedEvent>(_onData);
  }

  final Room _room;
  late final EventsListener<RoomEvent> _listener;
  final _frames = <String>{};
  String? _wanted;
  String? _image;
  bool _disposed = false;

  String? get image => _image;

  void _set(String? image) {
    if (_image == image) return;
    _image = image;
    notifyListeners();
  }

  void _onData(DataReceivedEvent event) {
    if (event.topic != _agentEventsTopic) return;
    Object? data;
    try {
      data = jsonDecode(utf8.decode(event.data));
    } catch (_) {
      return;
    }
    if (data is! Map || data['type'] != 'scene' || data['status'] != 'done') return;
    final image = data['image'];
    final stream = data['image_stream'];
    if (image is String) {
      _set(image);
    } else if (stream is String) {
      if (_frames.contains(stream)) {
        _set('stream:$stream');
      } else {
        _wanted = stream;
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _room.unregisterByteStreamHandler(_sceneImageTopic);
    _listener.dispose();
    super.dispose();
  }
}
