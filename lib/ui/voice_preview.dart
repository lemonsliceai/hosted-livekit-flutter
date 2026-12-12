import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

/// A sample that has not loaded by now is not going to: give the play button back.
const _loadTimeout = Duration(seconds: 8);

/// A sample plays before any call has set up the phone's audio, when iOS would silence it with
/// the ringer switch off. This lets it play like any other media. The call sets up its own audio
/// when it starts, so this does not carry over.
Future<void> _playInSilentMode() async {
  try {
    final session = await AudioSession.instance;
    await session.configure(
      const AudioSessionConfiguration(
        avAudioSessionCategory: AVAudioSessionCategory.playback,
        avAudioSessionCategoryOptions: AVAudioSessionCategoryOptions.mixWithOthers,
      ),
    );
  } catch (_) {
    // The sample still plays with the ringer on.
  }
}

/// One voice preview plays at a time. Pressing the playing voice again stops it.
class VoicePreview extends ChangeNotifier {
  AudioPlayer? _player;
  StreamSubscription<PlayerState>? _finished;
  Timer? _loadTimer;

  // Counts presses, so a sample that is still getting ready knows if it was overtaken.
  int _request = 0;
  String? _playingId;
  bool _disposed = false;

  String? get playingId => _playingId;

  void _setPlaying(String? id) {
    _playingId = id;
    if (!_disposed) notifyListeners();
  }

  void stop() {
    _request += 1;
    _loadTimer?.cancel();
    _loadTimer = null;
    unawaited(_finished?.cancel());
    _finished = null;
    final player = _player;
    _player = null;
    if (_playingId != null) _setPlaying(null);
    if (player != null) unawaited(player.dispose().catchError((_) {}));
  }

  void toggle(String id, String url) {
    final wasPlaying = _playingId == id;
    stop();
    if (wasPlaying) return;

    final request = _request;
    _setPlaying(id);
    unawaited(() async {
      await _playInSilentMode();
      if (_request != request) return;
      final player = AudioPlayer();
      _player = player;
      _finished = player.playerStateStream.listen((state) {
        if (state.processingState == ProcessingState.completed && _player == player) stop();
      });
      _loadTimer = Timer(_loadTimeout, () {
        if (_player == player && player.processingState != ProcessingState.ready) stop();
      });
      try {
        await player.setUrl(url);
        if (_player != player) return;
        unawaited(player.play());
      } catch (error) {
        // A preview is a nicety: a failure here never blocks choosing a voice.
        debugPrint('[lemonslice] could not play the voice preview: $error');
        if (_player == player) stop();
      }
    }());
  }

  @override
  void dispose() {
    stop();
    _disposed = true;
    super.dispose();
  }
}
