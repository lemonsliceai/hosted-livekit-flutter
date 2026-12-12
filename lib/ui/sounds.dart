import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

const _ringEvery = Duration(milliseconds: 2000);
const _volume = 0.5;

/// Long enough for the hang-up tone to finish before its player is released.
const _hangupRelease = Duration(seconds: 3);

/// Asset keys of the tones. They are declared in this package's `pubspec.yaml`, so the key carries its name.
const ringAsset = 'packages/lemonslice_call/assets/ring.m4a';
const hangupAsset = 'packages/lemonslice_call/assets/hangup.mp3';

/// The call owns the audio session. A tone player that switched the session off when it stopped
/// would silence the call and the microphone on a real phone, so these never touch it.
AudioPlayer tonePlayer() => AudioPlayer(handleAudioSessionActivation: false, handleInterruptions: false);

/// Rings while the call is connecting. Sound is a nicety: a failure here never blocks the call.
class RingTone {
  AudioPlayer? _player;
  Timer? _timer;

  void start() {
    if (_player != null) return;
    final player = tonePlayer();
    _player = player;
    unawaited(() async {
      try {
        await player.setAsset(ringAsset);
        await player.setVolume(_volume);
        if (_player != player) return;
        unawaited(player.play());
        _timer = Timer.periodic(_ringEvery, (_) {
          unawaited(player.seek(Duration.zero).then((_) => player.play()).catchError((_) {}));
        });
      } catch (error) {
        debugPrint('[lemonslice] could not play the ring tone: $error');
      }
    }());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    final player = _player;
    _player = null;
    if (player != null) unawaited(player.dispose().catchError((_) {}));
  }
}

void playHangupSound() {
  final player = tonePlayer();
  unawaited(() async {
    try {
      await player.setAsset(hangupAsset);
      await player.setVolume(_volume);
      unawaited(player.play());
    } catch (error) {
      debugPrint('[lemonslice] could not play the hang-up tone: $error');
    }
  }());
  Timer(_hangupRelease, () => unawaited(player.dispose().catchError((_) {})));
}
