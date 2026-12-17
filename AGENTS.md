# For coding agents

This repo is a Flutter package and an example that uses it.

- The repo root is the package, `lemonslice_call`: a full-screen video call with a LemonSlice avatar, for iOS. Code in `lib/`, tones and font in `assets/`, tests in `test/`. Apps install it with a git dependency.
- `server/` is the route handlers the call needs, in TypeScript. Apps copy this folder into their backend.
- `example/` is a demo app (`example/lib/`, `example/ios/`) and its backend (`example/backend/`). It uses the package through `path: ..` and mounts the handlers from `server/`. It is never installed into another app.

## Which job are you doing?

**Adding the call to another app.** Follow [`README.md`](README.md), steps 2 to 5. Use `example/lib/call_screen.dart`, `example/ios/Runner/Info.plist` and `example/ios/Podfile` as the working reference. `example/lib/main.dart` is only a button that opens it: do not copy it.

Two parts are the ones most often left undone: a LemonSlice API key set on the backend, and suggestion pills on the call screen.

**Changing the call itself.** Work in `lib/ui/`, and look at the result in the example's preview. Read "Making it look the way you want" in the README first.

## Rules

- **A real call costs money.** Tapping "Start call" uses LemonSlice credits. Do not start calls to test unless the user said you may. To look at the in-call screen, use the preview (`--dart-define=LEMONSLICE_PREVIEW=...`) described in [`README.md`](README.md).
- **The API key stays on the server.** It lives in `example/backend/.env`, which git ignores. Never put a LemonSlice key in the app, in a `--dart-define`, or in git.
- **The example's settings go in `example/backend/call-config.ts`.** Routes are mounted in `example/backend/main.ts`.
- **Model names.** The menu shows FaceTime, FaceTime Lite, Roleplay and Voice only. In code and config these are `standard`, `lite`, `roleplay` and `voice`.
- **Agent errors arrive in the LiveKit room**, as `{"type": "error", "code", "message"}` on the data topic `agent/events`. The package does not show or log them, so a client of your own has to listen. See "Errors from the agent" in the README.
- **Fish Live 3 needs a `replyLanguage`**: `en`, `zh`, `ja`, `es`, `pt`, `fr`, `de` or `ko`. It has no `"auto"`.
- **Fish Realtime 1 Mini does not work on Roleplay.** The call is refused.
- **Speed, volume and other voice settings** go next to the voice's model in `voicePipeline`. See "Voice settings" in the README. The agent refuses unknown or bad ones.
- **Voice and personality are set on the server too.** The app sends a portrait, and a voice only when the visitor picks one other than Suggested.
- **Do not edit `lib/core/` or `server/`** unless the LemonSlice protocol changed. They are the interface to LemonSlice, and updates from LemonSlice replace them.
- **Keep `handleAudioSessionActivation: false` on the tone players.** See "Making it look the way you want".
- **Keep the package self-contained.** Nothing in `lib/` imports from `example/`. Every package, asset and font it needs goes in the root `pubspec.yaml`; assets load as `packages/lemonslice_call/assets/...`. Apps import `package:lemonslice_call/lemonslice.dart` only; the example's `main.dart` and `preview.dart` and the tests also use internal files.
- **The package's public surface is `lib/lemonslice.dart`.** Apps that installed it break if a name there changes. Say so in `CHANGELOG.md` when one does.
- **Keep the example plain, with one config.** It is a **Video call** button, `call_screen.dart`, and `example/backend/call-config.ts` for every setting. The app loads its part from `GET /api/call-config`. Put a new setting in `call-config.ts` (and that route), never in a second file.
- **Keep the docs true.** If you change behavior, props or setup steps, update `README.md` in the same change, and add a line to `CHANGELOG.md`.

## Commands

```sh
(cd example/backend && cp -n .env.example .env)   # once, then fill in LEMONSLICE_API_KEY
(cd example/backend && npm run dev)   # the backend, on port 4001 (installs itself)
(cd example && flutter run)           # simulator or a connected phone (runs pub get and pod install)
flutter analyze && flutter test                           # the package
(cd example && flutter analyze && flutter test)           # the example, and that the package's assets load
dart format lib test example/lib example/test
```

Run `flutter analyze` and `flutter test` in both places before saying a task is done. The tests cover `core/` and the screens with made-up data; nothing tests a live call. Say plainly what you ran and what you only read.

## Conventions in this code

- Formatted with `dart format` (page width 112, set in `analysis_options.yaml`).
- One text style (`lsText` in `ui/theme.dart`). Colors only from `LsTheme`. The one exception is narrated actions, which use bundled Inter Italic: Flutter on iOS draws the system italic at the wrong optical size. Do not use `FontStyle.italic` with the system font.
- Motion uses Flutter's own `AnimationController`, springs and gesture detectors. No animation packages.
- `flutter/material.dart` and `flutter/cupertino.dart` are still imported, so the package builds on Flutter 3.38. Flutter 3.47 deprecated them in favor of `material_ui` and `cupertino_ui`; the files that import them say so at the top.
- Every public widget has a comment saying what it is for. Comments explain why, not what.
- Log with the `[lemonslice]` prefix.
