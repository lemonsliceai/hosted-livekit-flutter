// Avoid editing. Part of the interface to LemonSlice: updates from LemonSlice replace this file.

import 'dart:async';
import 'dart:convert';

import 'package:flutter_webrtc/flutter_webrtc.dart' show getRtpReceiverCapabilities;
import 'package:http/http.dart' as http;

import 'voice_pipelines.dart';

/// What the start-call route hands back.
class RoomConnection {
  const RoomConnection({required this.token, required this.serverUrl, this.sessionId});

  /// LiveKit token.
  final String token;

  /// LiveKit server URL.
  final String serverUrl;

  /// LemonSlice session ID.
  final String? sessionId;
}

/// Per-call choices sent to the start-call route.
class StartCallOptions {
  const StartCallOptions({
    this.voiceId,
    this.model,
    this.aspectRatio,
    this.agentImageUrl,
    this.voicePipeline,
    this.subtitlesTranslateTo,
    this.replyLanguage,
  });

  /// Fish Audio voice ID. Omit it to use the voice configured on your server.
  final String? voiceId;

  /// LemonSlice avatar model id for this call: `cwm-1-lite`, `cwm-1`, `cwm-2` or `none`.
  final String? model;

  /// Shape of the avatar video: `2x3` or `9x16`.
  final String? aspectRatio;

  /// Edited image to use instead of the server's configured image.
  final String? agentImageUrl;

  /// Voice pipeline picked in the call setup. Omit for the room's pipeline.
  final VoicePipeline? voicePipeline;

  /// Subtitle language picked in the call setup (BCP 47), or "off". Omit for the room's.
  final String? subtitlesTranslateTo;

  /// Reply language picked in the call setup (BCP 47), or "auto". Omit for the room's.
  final String? replyLanguage;
}

/// Headers for your backend, such as `Authorization`. Called for every request,
/// so it can read a fresh token each time.
typedef RequestHeaders = FutureOr<Map<String, String>> Function();

/// Where and how to reach your backend.
class RoomRequest {
  const RoomRequest({required this.startCallUrl, this.headers, this.supportsVp9 = false});

  /// Absolute URL of the route on your backend that wraps `createRoomHandler`,
  /// for example `https://api.example.com/api/lemonslice/start-call`.
  final String startCallUrl;

  /// Sent with every request to your backend. A phone has no cookies, so auth goes here.
  final RequestHeaders? headers;

  /// Sent to the room as `supports_vp9`. Off by default. `null` asks the device whether it
  /// decodes VP9.
  final bool? supportsVp9;
}

/// Whether this device's WebRTC can decode VP9: the phone's version of livekit-client's `supportsVP9()`.
/// Decoding is not the same as decoding well: iPhones decode VP9 in software.
Future<bool> deviceDecodesVp9() async {
  try {
    final capabilities = await getRtpReceiverCapabilities('video');
    return capabilities.codecs?.any((codec) => codec.mimeType.toLowerCase() == 'video/vp9') ?? false;
  } catch (_) {
    return false;
  }
}

Future<Map<String, String>> resolveHeaders(RequestHeaders? headers) async {
  if (headers == null) return const {};
  return await headers();
}

/// A request that was cancelled before it finished. Never reported as an error.
class RequestCancelled implements Exception {
  const RequestCancelled();
}

/// Lets a caller give up on a request in flight, like an AbortController.
class CancelToken {
  final _clients = <http.Client>[];
  bool _cancelled = false;

  bool get isCancelled => _cancelled;

  http.Client client() {
    final client = http.Client();
    if (_cancelled) {
      client.close();
    } else {
      _clients.add(client);
    }
    return client;
  }

  void cancel() {
    _cancelled = true;
    for (final client in _clients) {
      client.close();
    }
    _clients.clear();
  }
}

/// Send an API request to your backend for user auth, DB queries, and sending the LemonSlice request.
Future<RoomConnection> createRoom(RoomRequest request, StartCallOptions options, {CancelToken? cancel}) async {
  final token = cancel ?? CancelToken();
  final client = token.client();
  try {
    final body = <String, Object>{
      'supports_vp9': request.supportsVp9 ?? await deviceDecodesVp9(),
      if (options.voiceId != null && options.voiceId!.isNotEmpty) 'voice_id': options.voiceId!,
      if (options.model != null && options.model!.isNotEmpty) 'model': options.model!,
      if (options.aspectRatio != null) 'aspect_ratio': options.aspectRatio!,
      if (options.agentImageUrl != null && options.agentImageUrl!.isNotEmpty)
        'agent_image_url': options.agentImageUrl!,
      if (options.voicePipeline != null) 'voice_pipeline': options.voicePipeline!.toJson(),
      if (options.subtitlesTranslateTo != null && options.subtitlesTranslateTo!.isNotEmpty)
        'subtitles_translate_to': options.subtitlesTranslateTo!,
      if (options.replyLanguage != null && options.replyLanguage!.isNotEmpty)
        'reply_language': options.replyLanguage!,
    };
    final http.Response response;
    try {
      response = await client.post(
        Uri.parse(request.startCallUrl),
        headers: {...await resolveHeaders(request.headers), 'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );
    } on http.ClientException {
      if (token.isCancelled) throw const RequestCancelled();
      rethrow;
    }
    if (token.isCancelled) throw const RequestCancelled();

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = response.body;
      throw Exception('Room request failed (${response.statusCode})${detail.isNotEmpty ? ': $detail' : ''}');
    }

    final data = jsonDecode(response.body);
    final roomToken = data is Map ? data['token'] : null;
    final roomUrl = data is Map ? data['room_url'] : null;
    final sessionId = data is Map ? data['session_id'] : null;
    if (roomToken is! String || roomToken.isEmpty || roomUrl is! String || roomUrl.isEmpty) {
      throw Exception('Room response is missing token or room_url');
    }
    return RoomConnection(
      token: roomToken,
      serverUrl: roomUrl,
      sessionId: sessionId is String ? sessionId : null,
    );
  } finally {
    client.close();
  }
}
