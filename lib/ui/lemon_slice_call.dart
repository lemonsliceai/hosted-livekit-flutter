import 'package:flutter/widgets.dart';

import '../core/avatar_variant.dart';
import '../core/call_controller.dart';
import '../core/models.dart';
import '../core/room.dart';
import '../core/suggestions.dart';
import '../core/transcript.dart' show TranscriptCallback;
import 'action_bar.dart';
import 'call_controls.dart';
import 'call_room.dart';
import 'call_stage.dart';
import 'sounds.dart';
import 'theme.dart';

/// The crop route sits next to the start-call route unless told otherwise.
String siblingRoute(String startCallUrl, String name) =>
    startCallUrl.replaceFirst(RegExp(r'[^/?#]+/?(?=$|[?#])'), name);

/// The whole hosted call: pick a voice and a video model, start, talk or type, hang up.
/// Give it the full screen. It lays itself out against the safe area of the space it gets.
///
/// It must sit under a `MaterialApp` (or anything that provides an `Overlay`, a `Navigator`
/// and Material localizations): the voice list is a bottom sheet and the model list is a menu.
class LemonSliceCall extends StatefulWidget {
  const LemonSliceCall({
    super.key,
    required this.startCallUrl,
    this.avatarVariantUrl,
    this.headers,
    this.agentImageUrl,
    this.suggestedVoiceId,
    this.models,
    this.aspectRatio = LemonSliceAspectRatio.twoByThree,
    this.suggestions = const [],
    this.onStarted,
    this.onEnded,
    this.onConnected,
    this.onUserTranscript,
    this.onAgentTranscript,
    this.avatarVariants = true,
    this.supportsVp9 = false,
  });

  /// Full URL of your start-call route, such as `https://example.com/api/lemonslice/start-call`.
  /// A phone has no page origin, so a relative path does not work here.
  final String startCallUrl;

  /// Full URL of your avatar-variant route. Defaults to `avatar-variant` beside [startCallUrl].
  final String? avatarVariantUrl;

  /// Headers sent to both routes, such as `Authorization`. Called for every request, so it can
  /// read a fresh token each time.
  final RequestHeaders? headers;

  /// Portrait shown before the avatar video arrives.
  final String? agentImageUrl;

  /// Fish Audio voice the server uses for Suggested. When it matches a listed voice, that row
  /// is labeled with the voice's name. The visitor's own pick is sent to the start-call route.
  final String? suggestedVoiceId;

  /// Video models offered, in menu order. The first is selected by default.
  /// Defaults to lite then standard. One entry hides the menu.
  final List<LemonSliceVideoModelOption>? models;

  /// Shape of the avatar video: 2:3, or 9:16 to fill more of a phone screen.
  final LemonSliceAspectRatio aspectRatio;

  /// Pills above the message field once the call is live. Roleplay only; empty for none.
  /// A tapped pill leaves for the rest of the call. `turns` also hides a pill after that many
  /// visitor messages, tapped or not, and `image` makes it a scene change that ends on that image.
  final List<Suggestion> suggestions;

  /// Called when a call begins: Start was pressed and the screen switches to ringing.
  final VoidCallback? onStarted;

  /// Called whenever the call ends, and when one fails to start.
  final VoidCallback? onEnded;

  /// Called once per call, when your start-call route answers, with the LemonSlice session id
  /// (null if your route did not pass `session_id` through). Use it to tie the call to your own
  /// records; the same id arrives in webhooks and the transcript hooks.
  final ValueChanged<String?>? onConnected;

  /// Moderation hooks. Each final line the visitor says or types goes to [onUserTranscript], and each
  /// final line the agent says goes to [onAgentTranscript], once, with the LemonSlice session id.
  /// Send them to your moderation service; to end a call, your server calls LemonSlice.
  final TranscriptCallback? onUserTranscript;
  final TranscriptCallback? onAgentTranscript;

  /// Crops prepare in the background through the avatar-variant route. A base model uses the
  /// portrait crop and roleplay uses the bust crop. "Preparing avatar…" shows after Start, and
  /// only when that crop is not ready yet. Set false to skip crop prep.
  final bool avatarVariants;

  /// Sent to the start-call route as `supports_vp9`. Off by default. `null` asks the device whether its
  /// WebRTC decodes VP9. iPhones decode it in software, so test on a phone first.
  final bool? supportsVp9;

  @override
  State<LemonSliceCall> createState() => _LemonSliceCallState();
}

class _LemonSliceCallState extends State<LemonSliceCall> {
  late final LemonSliceCallController _call = LemonSliceCallController(_roomRequest());
  final _ring = RingTone();
  bool _ringing = false;
  bool _started = false;

  // Empty is Suggested: no voice is sent, and the server keeps the one it configured.
  String _voiceId = '';
  bool _startRequested = false;
  bool _launched = false;
  String? _prepareError;
  LemonSliceVideoModel? _pickedModel;

  // null = lookup still running. An empty map = lookup finished with nothing cached.
  Map<String, String>? _variants;
  int _loadGeneration = 0;
  CallStatus _lastStatus = CallStatus.idle;
  RoomConnection? _lastConnection;

  bool get _variantsOn => widget.avatarVariants && widget.agentImageUrl != null;
  List<VideoModelRow> get _modelOptions => resolveVideoModels(widget.models);
  List<LemonSliceVideoModel> get _modelIds => [for (final option in _modelOptions) option.value];
  String get _avatarVariantUrl =>
      widget.avatarVariantUrl ?? siblingRoute(widget.startCallUrl, 'avatar-variant');

  // A pick that is no longer offered falls back to the first row.
  LemonSliceVideoModel get _videoModel {
    final options = _modelOptions;
    final picked = _pickedModel;
    return picked != null && options.any((option) => option.value == picked) ? picked : options.first.value;
  }

  String? get _preparedImage => _variants?[variantFor(_videoModel, widget.aspectRatio)];

  RoomRequest _roomRequest() => RoomRequest(
    startCallUrl: widget.startCallUrl,
    headers: () => resolveHeaders(widget.headers),
    supportsVp9: widget.supportsVp9,
  );

  @override
  void initState() {
    super.initState();
    // The setup mistake that otherwise fails in a confusing way. Debug builds only.
    assert(() {
      if (!RegExp(r'^https?://').hasMatch(widget.startCallUrl)) {
        debugPrint(
          '[lemonslice] startCallUrl must be a full URL starting with http. Got "${widget.startCallUrl}".',
        );
      }
      return true;
    }());
    _call.addListener(_onCall);
    _resetVariants();
  }

  @override
  void didUpdateWidget(LemonSliceCall old) {
    super.didUpdateWidget(old);
    _call.request = _roomRequest();
    final modelsChanged =
        resolveVideoModels(old.models).map((row) => row.value).join(',') != _modelIds.join(',');
    // Crops belong to one photo. Drop them when the photo changes.
    if (old.agentImageUrl != widget.agentImageUrl ||
        old.avatarVariants != widget.avatarVariants ||
        old.avatarVariantUrl != widget.avatarVariantUrl ||
        old.startCallUrl != widget.startCallUrl ||
        old.aspectRatio != widget.aspectRatio ||
        modelsChanged) {
      _prepareError = null;
      _resetVariants();
    }
  }

  @override
  void dispose() {
    _loadGeneration += 1;
    _ring.stop();
    _call.removeListener(_onCall);
    _call.dispose();
    super.dispose();
  }

  void _resetVariants() {
    final image = widget.agentImageUrl;
    _variants = _variantsOn && image != null
        ? cachedAvatarVariants(image, _modelIds, widget.aspectRatio)
        : null;
    _loadVariants();
  }

  void _loadVariants() {
    final generation = ++_loadGeneration;
    final image = widget.agentImageUrl;
    if (!_variantsOn || image == null || cachedAvatarVariants(image, _modelIds, widget.aspectRatio) != null) {
      return;
    }
    _prepareError = null;
    loadAvatarVariants(
          AvatarVariantRequest(
            avatarVariantUrl: _avatarVariantUrl,
            headers: () => resolveHeaders(widget.headers),
          ),
          image,
          _modelIds,
          widget.aspectRatio,
          (found) {
            if (generation == _loadGeneration && mounted) _setVariants(found);
          },
        )
        .then((images) {
          if (generation == _loadGeneration && mounted) _setVariants(images);
        })
        .catchError((Object error) {
          if (generation != _loadGeneration || !mounted) return;
          setState(() {
            _variants ??= {};
            _prepareError = error is Exception
                ? error.toString().replaceFirst('Exception: ', '')
                : 'Could not prepare the avatar';
          });
        });
  }

  void _setVariants(Map<String, String> variants) {
    setState(() => _variants = variants);
    _maybeLaunch();
  }

  void _onCall() {
    final connection = _call.connection;
    if (connection != _lastConnection) {
      _lastConnection = connection;
      if (connection != null) widget.onConnected?.call(connection.sessionId);
    }
    final status = _call.status;
    if (status != _lastStatus) {
      _lastStatus = status;
      if (status == CallStatus.ended || status == CallStatus.error) {
        _started = false;
        _startRequested = false;
        _launched = false;
        widget.onEnded?.call();
      }
    }
    if (mounted) setState(() {});
  }

  void _syncRing(bool calling) {
    if (calling == _ringing) return;
    _ringing = calling;
    calling ? _ring.start() : _ring.stop();
  }

  void _end() {
    setState(() {
      _started = false;
      _startRequested = false;
      _launched = false;
    });
    _call.end();
  }

  void _hangUp() {
    playHangupSound();
    _end();
  }

  void _beginCall(String? imageUrl) {
    setState(() {
      _startRequested = false;
      _started = true;
    });
    widget.onStarted?.call();
    _call.start(
      StartCallOptions(
        model: _videoModel.apiId,
        aspectRatio: _videoModel.voiceOnly ? null : widget.aspectRatio.apiId,
        voiceId: _voiceId.isEmpty ? null : _voiceId,
        agentImageUrl: imageUrl,
      ),
    );
  }

  void _start() {
    final prepared = _preparedImage;
    if (!_variantsOn || prepared != null) {
      _beginCall(prepared);
      return;
    }
    setState(() => _startRequested = true);
    if (_prepareError != null) _loadVariants();
  }

  /// Starts a call that was waiting for its crop, once the crop is in.
  void _maybeLaunch() {
    if (!_startRequested || _launched) return;
    final prepared = _preparedImage;
    if (prepared == null) return;
    _launched = true;
    _beginCall(prepared);
  }

  @override
  Widget build(BuildContext context) {
    final status = _call.status;
    final configuring = !_started || status == CallStatus.error;
    final calling = _started && (status == CallStatus.idle || status == CallStatus.connecting);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncRing(calling);
    });

    final prepared = _preparedImage;
    // Hold the original photo until the lookup answers, so a cached crop never swaps in after it.
    final imagePending = _variantsOn && _variants == null;
    final previewImage = prepared ?? (imagePending ? null : widget.agentImageUrl);
    final preparing = _startRequested && prepared == null && _prepareError == null;
    final prepareFailed = _startRequested && _prepareError != null;
    final videoModel = _videoModel;
    final connection = _call.connection;

    Widget child;
    if (connection != null) {
      child = CallRoom(
        key: ValueKey(connection.token),
        connection: connection,
        imageUrl: previewImage,
        portraitImage: widget.agentImageUrl,
        suggestions: videoModel == LemonSliceVideoModel.roleplay ? widget.suggestions : const [],
        voiceOnly: videoModel.voiceOnly,
        aspectRatio: widget.aspectRatio,
        onAvatarReady: _call.markLive,
        onEnd: _hangUp,
        onDisconnected: _end,
        onError: _call.onError,
        onUserTranscript: widget.onUserTranscript,
        onAgentTranscript: widget.onAgentTranscript,
      );
    } else {
      child = Stack(
        fit: StackFit.expand,
        children: [
          CallStage(imageUrl: previewImage, voiceOnly: videoModel.voiceOnly, aspectRatio: widget.aspectRatio),
          if (configuring)
            ActionBar(
              state: preparing
                  ? ActionState.preparing
                  : prepareFailed
                  ? ActionState.retry
                  : ActionState.start,
              voiceId: _voiceId,
              suggestedVoiceId: widget.suggestedVoiceId,
              model: videoModel,
              modelOptions: _modelOptions,
              errorMessage: (_startRequested ? _prepareError : null) ?? _call.errorMessage,
              onVoiceChanged: (voiceId) => setState(() => _voiceId = voiceId),
              onModelChanged: (model) {
                setState(() => _pickedModel = model);
                _maybeLaunch();
              },
              onStart: _start,
            )
          else if (calling) ...[
            CallControls(
              mic: MicState.connecting,
              transcriptOpen: false,
              transcriptDisabled: true,
              onToggleMic: () {},
              onToggleTranscript: () {},
              onHangUp: _hangUp,
            ),
            const CallingBar(),
          ],
        ],
      );
    }

    return ColoredBox(color: LsTheme.canvas, child: child);
  }
}
