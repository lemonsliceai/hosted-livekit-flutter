# For coding agents

This repo is one working reference: a Flutter (iOS) app and its backend.

- `packages/lemonslice_call/` is the call: a full-screen video call with a LemonSlice avatar, as a Flutter package.
- `lib/` is the example app. It uses the package through a `path:` dependency.
- `backend/` is the backend. It holds the LemonSlice API key and serves the routes the call needs. The handlers are
  in `backend/lemonslice/`; `backend/main.ts` mounts them; `backend/call-config.ts` is every setting.

## Which job are you doing?

**Adding the call to another app.** Follow [`README.md`](README.md), steps 2 to 5. Use this repo's `lib/call_screen.dart`, `ios/Runner/Info.plist` and `ios/Podfile` as the working reference. `lib/main.dart` is only a button that opens it: do not copy it.

Two parts are the ones most often left undone: a LemonSlice API key set on the backend, and suggestion pills on the call screen.

**Changing the call itself.** Work in `packages/lemonslice_call/lib/ui/`. Read "Making it look the way you want" in the README first.

## Rules

- **A real call costs money.** Tapping "Start call" uses LemonSlice credits. Do not start calls to test unless the user said you may. To look at the in-call screen, use the preview (`--dart-define=LEMONSLICE_PREVIEW=...`) described in [`README.md`](README.md).
- **The API key stays on the server.** It lives in `backend/.env`, which git ignores. Never put a LemonSlice key in the app, in a `--dart-define`, or in git.
- **Settings go in `backend/call-config.ts`.** Routes are mounted in `backend/main.ts`.
- **Model names.** The menu shows FaceTime, FaceTime Lite, Roleplay and Voice only. In code and config these are `premium`, `standard`, `roleplay` and `voice`.
- **Voice and personality are set on the server too.** The app sends a portrait, and a voice only when the visitor picks one other than Suggested.
- **Do not edit `packages/lemonslice_call/lib/core/` or `backend/lemonslice/`** unless the LemonSlice protocol changed. They are the interface to LemonSlice, and updates from LemonSlice replace them.
- **Keep `handleAudioSessionActivation: false` on the tone players.** See "Making it look the way you want".
- **Keep `packages/lemonslice_call/` self-contained.** It must not import from the example app. Every package, asset and font it needs goes in its own `pubspec.yaml`; assets load as `packages/lemonslice_call/assets/...`. Outside code imports `package:lemonslice_call/lemonslice.dart` only; `main.dart`, `preview.dart` and the tests are the exceptions, because they use internal files.
- **Keep the example plain, with one config.** It is a **Video call** button, `call_screen.dart`, and `backend/call-config.ts` for every setting. The app loads its part from `GET /api/call-config`. Put a new setting in `call-config.ts` (and that route), never in a second file.
- **Keep the docs true.** If you change behavior, props or setup steps, update `README.md` in the same change.

## Commands

```sh
(cd backend && cp -n .env.example .env)   # once, then fill in LEMONSLICE_API_KEY
(cd backend && npm run dev)      # the backend, on port 4001 (installs itself)
flutter run                      # simulator or a connected phone (runs pub get and pod install)
flutter analyze
flutter test
dart format lib test packages
```

Run `flutter analyze` and `flutter test` before saying a task is done. The tests cover `core/` and the screens with made-up data; nothing tests a live call. Say plainly what you ran and what you only read.

## Conventions in this code

- Formatted with `dart format` (page width 112, set in `analysis_options.yaml`).
- One text style (`lsText` in `ui/theme.dart`). Colors only from `LsTheme`. The one exception is narrated actions, which use bundled Inter Italic: Flutter on iOS draws the system italic at the wrong optical size. Do not use `FontStyle.italic` with the system font.
- Motion uses Flutter's own `AnimationController`, springs and gesture detectors. No animation packages.
- `flutter/material.dart` and `flutter/cupertino.dart` are still imported, so the folder builds on Flutter 3.38. Flutter 3.47 deprecated them in favor of `material_ui` and `cupertino_ui`; the files that import them say so at the top.
- Every public widget has a comment saying what it is for. Comments explain why, not what.
- Log with the `[lemonslice]` prefix.
