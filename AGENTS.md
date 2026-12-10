# For coding agents

This repo is a Flutter (iOS) example app around two folders that are meant to be copied into another project:

- `lib/lemonslice/` is the app half: a full-screen video call with a LemonSlice avatar.
- `server/` is the backend half: the two routes the call needs, which hold the LemonSlice API key.

It is the Flutter port of `hosted-livekit-expo`. When a feature lands in one, it belongs in the other.

## Which job are you doing?

**Adding the call to another app.** Follow [`lib/lemonslice/README.md`](lib/lemonslice/README.md): "Before you start", then "Part 1: the backend", then "Part 2: the app", then "Check it worked". Use this repo's `lib/call_screen.dart`, `ios/Runner/Info.plist`, `ios/Podfile` and `pubspec.yaml` as the working reference. Everything in `lib/placeholder/` is a mock-up of the app around the call: do not copy it.

Two parts of that guide are the ones most often left undone, and neither is optional: a LemonSlice API key that is set on the backend and proven to work, and suggestion pills on the call screen.

**Changing the call itself.** Work in `lib/lemonslice/ui/`. Read "How it is put together" and "Rules that keep it working" in the same README first.

## Rules

- **A real call costs money.** Tapping "Start call" uses LemonSlice credits. Do not start calls to test unless the user said you may. To look at the in-call screen, use the preview (`--dart-define=LEMONSLICE_PREVIEW=...`) described in [`README.md`](README.md).
- **The API key stays on the server.** Never put a LemonSlice key in the app, in `call_config.dart`, or in a `--dart-define`.
- **Voice and personality are set on the server too.** The app sends a portrait and a character id, and a voice only when the visitor picks one other than Suggested.
- **Do not edit `lib/lemonslice/core/` or `server/`** unless the LemonSlice protocol changed. They mirror the web and Expo packages.
- **Keep `handleAudioSessionActivation: false` on the tone players.** See "Rules that keep it working".
- **Keep `lib/lemonslice/` self-contained.** It must not import from outside itself. Outside code imports `lemonslice/lemonslice.dart` only; `preview.dart` is the one exception, because it draws the internal `CallView`.
- **Keep placeholders labelled.** Anything that stands in for the app around the call goes in `lib/placeholder/`, has a name starting with `Placeholder`, opens with the banner comment the other files there have, and is drawn plainly with `Gray`. Do not polish placeholders. Nothing in `lib/lemonslice/` or `call_screen.dart` may import from `lib/placeholder/`.
- **Keep the docs true.** If you change behavior, props or setup steps, update `lib/lemonslice/README.md` in the same change.

## Commands

```sh
flutter pub get
cd ios && pod install && cd ..
flutter run                      # simulator or a connected phone
flutter analyze
flutter test
dart format lib test
```

Run `flutter analyze` and `flutter test` before saying a task is done. The tests cover `core/` and the screens with made-up data; nothing tests a live call. Say plainly what you ran and what you only read.

## Conventions in this code

- Formatted with `dart format` (page width 112, set in `analysis_options.yaml`).
- One text style (`lsText` in `ui/theme.dart`). Colors only from `LsTheme`. The one exception is narrated actions, which use bundled Inter Italic: Flutter on iOS draws the system italic at the wrong optical size. Do not use `FontStyle.italic` with the system font.
- Motion uses Flutter's own `AnimationController`, springs and gesture detectors. No animation packages.
- `flutter/material.dart` and `flutter/cupertino.dart` are still imported, so the folder builds on Flutter 3.38. Flutter 3.47 deprecated them in favor of `material_ui` and `cupertino_ui`; the files that import them say so at the top.
- Every public widget has a comment saying what it is for. Comments explain why, not what.
- Log with the `[lemonslice]` prefix.
