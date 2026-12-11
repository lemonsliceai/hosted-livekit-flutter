# LemonSlice hosted call for Flutter (iOS)

A full-screen video call with a LemonSlice avatar, for Flutter apps. The visitor picks a voice and a video model, starts the call, talks or types, and hangs up.

This repo is one working reference: a Flutter app and its backend. Run it, then copy what you need into your own app. It is the Flutter version of `hosted-livekit-ui`.

- **To add the call to your own app,** read [`lib/lemonslice/README.md`](lib/lemonslice/README.md). It has the step-by-step setup, the props, and fixes for common problems.
- **To run it,** see "Run it" below.
- **Coding agents** should start with [`AGENTS.md`](AGENTS.md).

## How a call works

```
Flutter app ──1──▶ your backend ──2──▶ LemonSlice
     ▲                  │
     └────────3─────────┘
Flutter app ════4════ LemonSlice avatar  (live video and audio)
```

1. The visitor taps **Start call**. The app sends a request to your backend's start-call route. The app never holds the LemonSlice API key.
2. Your backend adds the API key and asks LemonSlice to create a call room. This is the code in `backend/lemonslice/`.
3. Your backend passes the room's address and access token back to the app.
4. The app joins the room directly. The avatar joins too, and from here they talk to each other; your backend is no longer involved.

## Layout

```
lib/                      the Flutter app
  lemonslice/             the call (self-contained; imports nothing else from lib/)
  call_screen.dart        LemonSliceCall full screen, plus a close button
  api.dart                calls the backend: its URL, and loading settings from it
  main.dart               home screen: one Video call button
  preview.dart            the in-call screen with made-up data, no call
ios/                      Info.plist (mic/camera text, local network), Podfile (iOS 15)
backend/                  the backend, on port 4001
  lemonslice/             the handlers: start a call, crop the portrait
  main.ts                 a small Node server that mounts them
  call-config.ts          every setting: image, prompt, voice, models, pills, AGENT_OVERRIDES
  .env                    LEMONSLICE_API_KEY (git ignores it; copy .env.example)
test/                     tests; no network, no call
```

**How the app gets its settings.** In the web repo, the page and the backend both import `call-config.ts`. A Flutter app cannot import a TypeScript file, so at launch it asks the backend for its part, at `GET /api/call-config`. That part is the agent's image, the video model menu and the suggestion pills. The prompt, voice, voice pipeline and languages never leave the backend.

In your own app there is no `/api/call-config`: pass the agent's image and pills to `LemonSliceCall` from wherever your app keeps its characters.

## Run it

You need Flutter 3.38 or later, Xcode with CocoaPods, and Node 20 or later.

1. Start the backend. Put your LemonSlice API key in `backend/.env` first (copy `backend/.env.example`). It serves the two routes on port 4001, and installs what it needs the first time.

   ```sh
   cd backend && npm run dev
   ```

   Leave it running.

2. In another terminal, run the app. `flutter run` fetches the Dart packages and runs `pod install` itself. It uses the booted iOS simulator; if none is running, start one first with `open -a Simulator`.

   ```sh
   flutter run
   ```

3. Tap **Video call**, then **Start call**. A real call uses LemonSlice credits. To change anything about the agent, edit `backend/call-config.ts`, restart the backend, and relaunch the app (or press `R` in `flutter run`).

### On a real phone

The simulator reaches your Mac at `localhost`. A phone does not, so tell the app where the backend is:

```sh
flutter run --dart-define=LEMONSLICE_URL=http://<your Mac's network address>:4001
```

To install on the phone, open `ios/Runner.xcworkspace` in Xcode (not the `.xcodeproj`), pick your team under Signing & Capabilities, then `flutter run` with the phone connected. Test sound on a real phone: the simulator hides audio problems.

The bundle id is `ai.lemonslice.hostedcall.flutter`, so it installs beside the Expo example instead of over it.

### Change the voice pipeline or languages

Edit `voicePipeline`, `replyLanguage` and `subtitlesTranslateTo` in `AGENT_OVERRIDES` in `backend/call-config.ts`, then restart the backend. The app has no menu for them; the web repo's Debug menu is left out on purpose.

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
| `ringing` | Before the agent's video arrives. |
| `idle` | The idle warning. |
| `empty` | No messages. |
| `voices` or `voices:<id>` | Opens the voice sheet, optionally with that voice as Suggested. |
| `voiceonly` | A voice-only call: the agent's image in a circle. |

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
| **Ahead of the Expo app** | Voice only (`LemonSliceVideoModel.voice`), and the voice pipeline and language settings on the backend, as in the web package. `backend/lemonslice/` matches the web package's `src/server/`, so it is newer than the Expo repo's. |
| **The same** | The backend: one backend serves the web, Expo and Flutter calls. What the app sends to it. The video models and their names. The voices, their descriptions, filter and samples, and `suggestedVoiceId`. Suggestion pills, including scene pills. The portrait crop for the chosen model. The transcript, typed messages, the idle warning, the ring and hang-up tones, and the moderation hooks. The layout, sizes, colors and gestures of every screen. |
| **Different on purpose** | No Debug menu for the voice pipeline: it is set only in `backend/call-config.ts`. Surfaces are a blur with a hairline edge, not Liquid Glass. The voice sheet and model menu are Flutter widgets, not SwiftUI. Icons are `CupertinoIcons`, not SF Symbols. The full list is under "Different from the Expo app" in [`lib/lemonslice/README.md`](lib/lemonslice/README.md). |
| **Not here yet** | The warning the web shows on the start screen when a portrait has no face. |
