# Handoff: state of the Flutter port

Written at the end of the chat that made this port, for whoever picks it up next (Claude Code or a person).

## What was done

- Ported `~/dev/hosted-livekit-expo` to Flutter: `src/lemonslice/` → `lib/lemonslice/`, placeholders → `lib/placeholder/`,
  `App.tsx`/`CallScreen.tsx`/`Preview.tsx` → `lib/main.dart`/`lib/call_screen.dart`/`lib/preview.dart`. `server/` copied unchanged.
- `core/` is a line-by-line port. Each file's header says what it ports.
- Verified in a Linux container with Flutter 3.50.2: `flutter analyze` clean, `flutter test` 13/13 passing, every screen
  rendered off-screen and checked by eye.

## Never done yet

- No Xcode build, no simulator run, no phone, no real call, no sound. `pod install` has never run.
  The first `flutter run` on a Mac is the first real build.

## Where it is most likely to break first

1. **CocoaPods / iOS build.** `ios/Podfile` was written by hand from Flutter's template (`platform :ios, '15.0'`), and
   `#include?` Pods lines were added to `ios/Flutter/Debug.xcconfig` and `Release.xcconfig`. If `pod install` or the
   build complains, regenerating is fine: `flutter create --platforms=ios .` won't touch `lib/`, but re-check
   `ios/Runner/Info.plist` (mic/camera text, NSAllowsLocalNetworking, portrait only, dark), the bundle id
   `ai.lemonslice.hostedcall.flutter`, and `TARGETED_DEVICE_FAMILY = 1` afterwards.
2. **Flutter version.** `pubspec.yaml` asks for Flutter >= 3.38 / Dart >= 3.10 (livekit_client 2.15's floor). Built on 3.50.
   It uses `Column(spacing:)`, `MenuAnchor` and `CupertinoSlidingSegmentedControl`.
3. **livekit_client API**, checked against 2.15.0 source, not run:
   - text streams: `registerTextStreamHandler(topic, (TextStreamReader reader, String identity) {...})`; the reader yields
     `DataStream_Chunk`s, so `core/transcript.dart` decodes `chunk.content` itself.
   - `room.serverVersion` stands in for the web's `serverInfo.edition` check (edition isn't public in Flutter).
   - `CallRoom` builds its transcript/idle/scene listeners before `room.connect`, then enables the mic after connecting.
4. **Mic permission error text.** `_isMicPermissionDenied` in `ui/call_room.dart` matches strings
   (`permission`, `notallowed`, `denied`, `securityerror`). Confirm what flutter_webrtc really throws when the mic is refused.
5. **Audio session.** The tones use `just_audio` with `handleAudioSessionActivation: false` and
   `handleInterruptions: false`, the Flutter version of Expo's `keepAudioSessionActive`. `audioplayers` was rejected on
   purpose: it deactivates the iOS session whenever its own playback stops. Voice previews (before a call) set the session
   to playback + mixWithOthers via `audio_session`. Check on a real phone that sound works both ways after the ring stops.
6. **Gestures in `ui/message_panel.dart`.** Sheet drag, handle tap, tap-outside to hide/show controls, and the
   transcript's pull-down-at-top (done with `OverscrollNotification`) pass widget tests, but have not been felt on a device.
   The keyboard lift relies on `MediaQuery.viewInsets` animating, so nothing above the call may resize for the keyboard.

## Decisions, so they are not undone by accident

- `flutter/material.dart` and `flutter/cupertino.dart` are kept, even though Flutter 3.47 deprecated them, so the folder
  builds on 3.38. Files that import them say so at the top. `cupertino_icons` is pinned to ^1.0.9 (2.x needs 3.44 + cupertino_ui).
- No Liquid Glass: `ui/glass.dart` is a blur with a hairline edge; Increase Contrast gives a solid fill.
- `ui/CallScreen.tsx` became `ui/call_view.dart` (`CallView`) so it isn't confused with the example's `CallScreen`.
- Preview and start screen are `--dart-define`s (`LEMONSLICE_PREVIEW`, `LEMONSLICE_START`), not simulator defaults.
  The backend URL is `--dart-define=LEMONSLICE_URL=...` (default `http://localhost:3001`).

## Rules carried over

- Do not tap "Start call" to test unless the user says so: it uses LemonSlice credits. Use the preview.
- The API key stays on the server. Never in the app or a dart-define.
- Don't edit `lib/lemonslice/core/` or `backend/lemonslice/` unless the protocol changed.

## Next steps

1. `./run-ios.command` (pub get, pod install, boot simulator, flutter run; logs to run.log). Fix build errors.
2. Click through: grid → chat → video button → start screen (Voice sheet with previews, model menu).
3. `flutter run --dart-define=LEMONSLICE_PREVIEW=transcript` and try `pills`, `field`, `ringing,idle`, `voices`.
4. With the user's OK and a backend on :3001, one real call on a phone: video, sound both ways, typing, pills, hang up.
5. Note what was actually run here, in HANDOFF.md.

- Example reworked to match the web example: one **Video call** button (`lib/main.dart`) that pushes `CallScreen`, with every setting in `backend/call-config.ts` (the app loads its part from `GET /api/call-config`; the picker switch is `VOICE_PIPELINE_PICKER` in `backend/.env`). Pills gained `chatMessage` and `sticky`. `lib/placeholder/` and `lib/characters.dart` are gone, and so is `?character=` on the start-call URL.
- Synced with the web package's "Developer ergonomics" change: `voicePipeline`, `replyLanguage` and `subtitlesTranslateTo` now live in `AGENT_OVERRIDES` (no more `VOICE_PIPELINE`, `REPLY_LANGUAGE`, `TRANSLATE_TO`), `ttsModel` is gone, and a bad pipeline gets a 400 naming the choices. The handlers match `src/server/` + `src/core/voicePipelines.ts` again. `VoicePipelineSettings.translateTo` is now `subtitlesTranslateTo`. Running the example is two commands: `cd backend && npm run dev` (installs itself) and `flutter run` (does pub get and pod install).
- `server/` moved to `backend/lemonslice/`, and `lib/backend.dart` was renamed `lib/api.dart`.
- The Debug menu (`voicePipelinePicker`, `ui/voice_pipeline_debug.dart`, `VOICE_PIPELINE_PICKER`) is removed from the Flutter app. The pipeline and languages are set only in `backend/call-config.ts`.
- `lib/lemonslice/README.md` was merged into the root `README.md`, laid out like hosted-livekit-ui's. Built and launched on the iOS simulator (iPhone 17 Pro, Flutter 3.50.1); no real call yet.
- `GET /api/call-config` is gone. The call screen's settings (image, models, pills, backend URL) are in `lib/call_config.dart` (was `lib/api.dart`); the agent's stay in `backend/call-config.ts`. The app opens without the backend.
