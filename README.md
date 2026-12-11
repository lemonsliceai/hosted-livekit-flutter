# LemonSlice hosted call for Flutter (iOS)

A full-screen video call with a LemonSlice avatar, for Flutter apps. The visitor picks a voice and a video model, starts the call, talks or types, and hangs up.

This repo is two things: **code you copy** into your own app and backend, and **a runnable example** that uses it. It is the Flutter version of the web example in `hosted-livekit-ui`.

- **To add the call to your own app,** read [`lib/lemonslice/README.md`](lib/lemonslice/README.md). It has the step-by-step setup, the props, and fixes for common problems.
- **To run this example,** see "Run the example" below.
- **Coding agents** should start with [`AGENTS.md`](AGENTS.md).

## How a call works

```
Flutter app ──1──▶ your backend ──2──▶ LemonSlice
     ▲                  │
     └────────3─────────┘
Flutter app ════4════ LemonSlice avatar  (live video and audio)
```

1. The visitor taps **Start call**. The app sends a request to your backend's start-call route. The app never holds the LemonSlice API key.
2. Your backend adds the API key and asks LemonSlice to create a call room. This is the code in `server/`.
3. Your backend passes the room's address and access token back to the app.
4. The app joins the room directly. The avatar joins too, and from here they talk to each other; your backend is no longer involved.

## What to copy

Copy these into your own project. They are the product.

| Path | Goes into | What it is |
| --- | --- | --- |
| `lib/lemonslice/` | Your Flutter app | The call itself. Self-contained: it imports nothing from the rest of this repo. |
| `lib/call_screen.dart` | Your Flutter app | A starting point for your call screen: `LemonSliceCall` full screen, plus a close button. Adapt it. |
| `ios/Runner/Info.plist` entries | Your app's `Info.plist` | The microphone and camera permission text, and local-network access for a development backend. |
| `ios/Podfile` | Your app's `Podfile` | Needs `platform :ios, '15.0'`. |
| `pubspec.yaml` dependencies | Your app's `pubspec.yaml` | `livekit_client`, `http`, `just_audio`, `audio_session`. |
| `server/` | Your backend | The two routes the call needs (start a call, crop the portrait). TypeScript with no dependencies. Your backend passes in the API key (from its own environment) and her personality prompt and voice. "Part 1: the backend" in `lib/lemonslice/README.md` shows the code. |

`lib/lemonslice/README.md` walks through each of these.

## What only runs the example

Do not copy these. Your own app and backend replace them.

| Path | What it is |
| --- | --- |
| `backend/` | A small Node server that runs `server/` on port 4001, so the example works without a backend of your own. It plays the part of your backend in the diagram above. |
| `backend/.env` | The LemonSlice API key, plus optional settings (which agent joins, the Debug menu). Git ignores it. Copy it from `backend/.env.example`. |
| `backend/call-config.ts` | The example's only settings file, like `call-config.ts` in the web example: her image, personality prompt, voice, voice pipeline, languages, the video model menu, and the suggestion pills. |
| `lib/main.dart` | The example app's home screen: one **Video call** button that opens the call screen. |
| `lib/backend.dart` | App code (not part of `backend/`). It holds the backend's address and fetches the app's settings from it at launch. |
| `lib/preview.dart` | The in-call screen with made-up data, for working on the UI without a call. |
| `test/widget_test.dart` | Tests. No network, no call. |

**How the example app gets its settings.** In the web example, the page and the backend both import `call-config.ts`. A Flutter app cannot import a TypeScript file, so at launch it asks the example backend for its part, at `GET /api/call-config`. That part is her image, the video model menu, the suggestion pills, and the Debug menu's settings (on or off, and its starting pipeline and languages). Her prompt and voice never leave the backend.

In your own app there is no `/api/call-config`: pass her image and pills to `LemonSliceCall` from wherever your app keeps its characters.

## Run the example

You need Flutter 3.38 or later, Xcode with CocoaPods, and Node 20 or later.

1. Start the backend. Put your LemonSlice API key in `backend/.env` first (copy `backend/.env.example`). It serves the two routes on port 4001.

   ```sh
   cd backend
   cp .env.example .env   # then set LEMONSLICE_API_KEY
   npm install
   npm run dev
   ```

   Leave it running.

2. In another terminal, install and run the app. `flutter run` uses the booted iOS simulator; if none is running, start one first with `open -a Simulator`.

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

A **Debug** pill appears in the top corner of the start screen. It opens a menu for cascaded (STT, LLM, TTS) or realtime (speech to speech), each model, the reply language and the transcript translation. It starts on `VOICE_PIPELINE`, `REPLY_LANGUAGE` and `TRANSLATE_TO` in `backend/call-config.ts`. The same switch tells the backend to use what the menu picks; without it, the backend ignores the pick.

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

## Parity with `hosted-livekit-expo`

| | |
| --- | --- |
| **Ahead of the Expo app** | The voice pipeline settings and voice only, as in the web package: `voicePipelinePicker` (a Debug menu for cascaded or realtime, each model, the reply language and the transcript translation) and `LemonSliceVideoModel.voice`. `server/` matches the web package's `src/server/`, so it is newer than the Expo repo's. |
| **The same** | The backend: one backend serves the web, Expo and Flutter calls. What the app sends to it. The video models and their names. The voices, their descriptions, filter and samples, and `suggestedVoiceId`. Suggestion pills, including scene pills. The portrait crop for the chosen model. The transcript, typed messages, the idle warning, the ring and hang-up tones, and the moderation hooks. The layout, sizes, colors and gestures of every screen. |
| **Different on purpose** | Surfaces are a blur with a hairline edge, not Liquid Glass. The voice sheet and model menu are Flutter widgets, not SwiftUI. Icons are `CupertinoIcons`, not SF Symbols. The full list is under "Different from the Expo app" in [`lib/lemonslice/README.md`](lib/lemonslice/README.md). |
| **Not here yet** | The warning the web shows on the start screen when a portrait has no face. |
