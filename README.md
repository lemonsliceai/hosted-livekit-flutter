# LemonSlice hosted call for Flutter (iOS)

The hosted LemonSlice call from `hosted-livekit-expo`, rebuilt in Flutter. Pick a voice and a video model, start the call, talk or type, hang up.

This repo is a small example app around two folders. `lib/lemonslice/` is the call: copy it into your app and adapt it. `server/` is the two backend routes the call needs: copy it into your backend. The example is laid out like the web example in `hosted-livekit-ui`: one **Video call** button that opens the call, and one `call-config.ts` for everything, in `backend/`, which runs `server/` so the example works on its own.

- **To add the call to your own app,** read [`lib/lemonslice/README.md`](lib/lemonslice/README.md). It has the steps for the backend and for the app, the props, and what to do when something fails.
- **To run this example,** read on.
- **Coding agents** should start with [`AGENTS.md`](AGENTS.md).

## Parity with `hosted-livekit-expo`

| | |
| --- | --- |
| **Ahead of the Expo app** | The voice pipeline settings and voice only, from the web package's `bryce/voice` branch: `voicePipelinePicker` (a Debug menu for cascaded or realtime, each model, the reply language and the transcript translation) and `LemonSliceVideoModel.voice`. `server/` is that branch's `src/server/`, plus `voicePipelines.ts`, so it is newer than the Expo repo's. |
| **The same** | The backend: one backend serves the web, Expo and Flutter calls. What the app sends to it. The video models and their names. The voices, their descriptions, filter and samples, and `suggestedVoiceId`. Suggestion pills, including scene pills. The portrait crop for the chosen model. The transcript, typed messages, the idle warning, the ring and hang-up tones, and the moderation hooks. The layout, sizes, colors and gestures of every screen. |
| **Different on purpose** | Surfaces are a blur with a hairline edge, not Liquid Glass. The voice sheet and model menu are Flutter widgets, not SwiftUI. Icons are `CupertinoIcons`, not SF Symbols. The full list is under "Different from the Expo app" in [`lib/lemonslice/README.md`](lib/lemonslice/README.md). |
| **Not here yet** | The warning the web shows on the start screen when a portrait has no face. |

## What is in the repo

Laid out like the web example in `hosted-livekit-ui`: one **Video call** button that opens the call, and one config file.

| Path | What it is |
| --- | --- |
| `lib/lemonslice/` | The call. Self-contained: it imports nothing from the rest of the repo. Copy it into your app. |
| `server/` | The backend handlers for the two routes the call needs. TypeScript with no dependencies. They go in your backend, not the app. |
| `backend/` | The example backend: `server/` served by a small Node server on port 4001. `.env` holds the API key. Your own backend replaces it. |
| `backend/call-config.ts` | The one config, as in the web example: her image, prompt, voice, agent overrides, voice pipeline, languages, video models and suggestion pills. The backend uses all of it, and serves the app's part at `GET /api/call-config`. |
| `lib/backend.dart` | The app's link to the backend: its address (`LEMONSLICE_URL`), and `loadCallConfig()`, which fetches the app's part of `backend/call-config.ts` at launch. Not a config file. |
| `lib/call_screen.dart` | The call screen. This is the one to copy: `LemonSliceCall` full screen, plus a close button. |
| `lib/main.dart` | The **Video call** button. It pushes the call screen as a full-screen page. |
| `lib/preview.dart` | The in-call screen with made-up data, for working on the UI without a call. |
| `ios/Runner/Info.plist` | The microphone and camera text, and local-network access for a development backend. |
| `ios/Podfile` | `platform :ios, '15.0'`. |
| `test/widget_test.dart` | Unit tests for `core/` and widget tests for the screens. No network, no call. |

In the web example the page and the API route import the same `call-config.ts`. A Flutter app cannot import TypeScript, so it fetches its part from the backend instead. In your own app, her image and pills come from wherever your characters live; only `LemonSliceCall`'s props matter.

## Run the example

You need Flutter 3.38 or later, Xcode with CocoaPods, and Node 20 or later.

1. Start the backend. Put your LemonSlice API key in `backend/.env` first (copy `backend/.env.example`). It serves the two routes on port 4001.

   ```sh
   cd backend
   cp .env.example .env   # then set LEMONSLICE_API_KEY
   npm install
   npm run dev
   ```

   Leave it running. Any backend serving `server/` works instead, such as the web example in `hosted-livekit-ui`: pass its address with `--dart-define=LEMONSLICE_URL=...`.

2. In another terminal, install and run the app. This opens the iOS simulator if one is booted (`open -a Simulator`).

   ```sh
   flutter pub get
   cd ios && pod install && cd ..
   flutter run
   ```

3. Tap **Video call**, then **Start call**. A real call uses LemonSlice credits. To change anything about her, edit `backend/call-config.ts`, restart the backend, and relaunch the app (or press `R` in `flutter run`).

### On a real phone

The simulator reaches your Mac at `localhost`. A phone does not, so tell the app where the backend is:

```sh
flutter run --dart-define=LEMONSLICE_URL=http://<your Mac's network address>:4001
```

To install on the phone, open `ios/Runner.xcworkspace` in Xcode (not the `.xcodeproj`), pick your team under Signing & Capabilities, then `flutter run` with the phone connected. Test sound on a real phone: the simulator hides audio problems.

The bundle id is `ai.lemonslice.hostedcall.flutter`, so it installs beside the Expo example instead of over it.

### Pick the voice pipeline (debug)

Set `VOICE_PIPELINE_PICKER=1` in `backend/.env` and restart the backend: one switch, as `NEXT_PUBLIC_VOICE_PIPELINE_PICKER` is in the web example.

A **Debug** pill appears in the top corner of the start screen. It opens a menu for cascaded (STT, LLM, TTS) or realtime (speech to speech), each model, the reply language and the transcript translation. It starts on `VOICE_PIPELINE`, `REPLY_LANGUAGE` and `TRANSLATE_TO` in `backend/call-config.ts`, and the same switch sets `allowVoicePipelinePick: true` on `createRoomHandler`, so the backend uses the pick.

### Open on the call screen

Debug runs only:

```sh
flutter run --dart-define=LEMONSLICE_START=call
```

### Work on the UI without a call

`lib/preview.dart` shows the in-call screen with a canned conversation: no backend, no call, no credits.

```sh
flutter run --dart-define=LEMONSLICE_PREVIEW=transcript
```

The value is a comma-separated list:

| Value | What it does |
| --- | --- |
| `field`, `pills` or `transcript` | How the sheet starts. Pick one. |
| `nopills` | No suggestion pills. |
| `muted` | Microphone off. |
| `ringing` | Before her video arrives. |
| `idle` | The idle warning. |
| `empty` | No messages. |
| `voices` or `voices:<id>` | Opens the voice sheet, optionally with that voice as Suggested. |
| `voiceonly` | A voice-only call: her image in a circle. |
| `pipeline` or `pipeline:realtime` | Opens the Debug menu, on the cascaded or realtime pipeline. |

Run without the define to get the real app back.

## Checks

```sh
flutter analyze
flutter test
```

The tests never reach the network. What has and has not been tried is at the end of [`lib/lemonslice/README.md`](lib/lemonslice/README.md).

## Notes

- **iPhone only.** `TARGETED_DEVICE_FAMILY` is 1. The layout allows for an iPad's width but has not been run on one.
- **Dark only, portrait only.**
- **iOS only for now.** There is no `android/` folder. Nothing in `lib/` is iOS-only, but the Android side (permissions, audio) has not been set up.
