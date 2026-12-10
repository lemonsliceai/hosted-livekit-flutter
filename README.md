# LemonSlice hosted call for Flutter (iOS)

The hosted LemonSlice call from `hosted-livekit-expo`, rebuilt in Flutter. Pick a voice and a video model, start the call, talk or type, hang up.

This repo is a small example app around two folders. `lib/lemonslice/` is the call: copy it into your app and adapt it. `server/` is the two backend routes the call needs: copy it into your backend. The example shows where the call sits in an app: a list of characters, a chat with one of them, and a video button that opens the call.

- **To add the call to your own app,** read [`lib/lemonslice/README.md`](lib/lemonslice/README.md). It has the steps for the backend and for the app, the props, and what to do when something fails.
- **To run this example,** read on.
- **Coding agents** should start with [`AGENTS.md`](AGENTS.md).

## Parity with `hosted-livekit-expo`

| | |
| --- | --- |
| **The same** | The backend: `server/` is the Expo repo's `server/`, unchanged, so one backend serves the web, Expo and Flutter calls. What the app sends to it. The video models and their names. The voices, their descriptions, filter and samples, and `suggestedVoiceId`. Suggestion pills, including scene pills. The portrait crop for the chosen model. The transcript, typed messages, the idle warning, the ring and hang-up tones, and the moderation hooks. The layout, sizes, colors and gestures of every screen. |
| **Different on purpose** | Surfaces are a blur with a hairline edge, not Liquid Glass. The voice sheet and model menu are Flutter widgets, not SwiftUI. Icons are `CupertinoIcons`, not SF Symbols. The full list is under "Different from the Expo app" in [`lib/lemonslice/README.md`](lib/lemonslice/README.md). |
| **Not here yet** | The warning the web shows on the start screen when a portrait has no face. |

## What is real and what is a placeholder

**The real part** is the call. Copy it and adapt it.

| Path | What it is |
| --- | --- |
| `lib/lemonslice/` | The call. Self-contained: it imports nothing from the rest of the repo. |
| `server/` | The backend handlers for the two routes the call needs. Three TypeScript files with no dependencies. They go in your backend, not the app. |
| `lib/call_screen.dart` | The call screen. This is the one to copy: `LemonSliceCall` full screen, plus a close button. |
| `ios/Runner/Info.plist` | The microphone and camera text, and local-network access for a development backend. |
| `ios/Podfile` | `platform :ios, '15.0'`. |

**The placeholders** stand in for the app around the call. Do not copy them: your app has its own screens. Each lives in `lib/placeholder/`, has a name starting with `Placeholder`, and is drawn plainly in a few grays. The one white control on them is the video button, which opens the call.

| Path | What it is |
| --- | --- |
| `lib/placeholder/placeholder_characters.dart` | A grid of portraits. Picking one is real: the call is with that character. |
| `lib/placeholder/placeholder_chat.dart` | A plain chat with a few canned lines. Only its video button works: it opens the call. |
| `lib/placeholder/placeholder_slide.dart` | Slides a screen in and out. It stands in for a navigator. |
| `lib/placeholder/gray.dart` | The grays the placeholders are drawn in. |

**The rest** is the example's own wiring and data.

| Path | What it is |
| --- | --- |
| `lib/main.dart` | Puts the three screens together. |
| `lib/characters.dart` | Example characters: name, portrait and suggestion pills. Replace with yours. |
| `lib/call_config.dart` | The backend address and the model list. |
| `lib/preview.dart` | The in-call screen with made-up data, for working on the UI without a call. |
| `test/widget_test.dart` | Unit tests for `core/` and widget tests for the screens. No network, no call. |

## Run the example

You need Flutter 3.38 or later, Xcode with CocoaPods, and a backend.

1. Start a backend that serves the two LemonSlice routes on port 3001. The example server in `hosted-livekit-ui` does this, and it is the same one the Expo example uses. To make your own, follow "Part 1: the backend" in [`lib/lemonslice/README.md`](lib/lemonslice/README.md).

2. Install and run. This opens the iOS simulator if one is booted (`open -a Simulator`).

   ```sh
   flutter pub get
   cd ios && pod install && cd ..
   flutter run
   ```

3. Pick a character, tap the video button in the chat, then tap "Start call". A real call uses LemonSlice credits.

### On a real phone

The simulator reaches your Mac at `localhost`. A phone does not, so tell the app where the backend is:

```sh
flutter run --dart-define=LEMONSLICE_URL=http://<your Mac's network address>:3001
```

To install on the phone, open `ios/Runner.xcworkspace` in Xcode (not the `.xcodeproj`), pick your team under Signing & Capabilities, then `flutter run` with the phone connected. Test sound on a real phone: the simulator hides audio problems.

The bundle id is `ai.lemonslice.hostedcall.flutter`, so it installs beside the Expo example instead of over it.

### One voice and personality per character

The backend sets the personality and the voice. The example sends the character's id on the start-call URL, as `?character=ember`, so the backend can choose. A backend that ignores it gives every character the same voice and personality. See the same section in the Expo repo's README for the server code; it is unchanged.

### Open the example on a later screen

Debug runs only:

```sh
flutter run --dart-define=LEMONSLICE_START=call:damian
```

The value is `chat` or `call`, optionally with a character id.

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
