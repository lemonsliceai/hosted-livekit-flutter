# Changelog

What changed for apps that install `lemonslice_call`.

## Unreleased

- The call is a Flutter package at the repo root. Install it with a git dependency (README step 2) instead of
  copying `lib/lemonslice/`. Imports become `package:lemonslice_call/lemonslice.dart`. The tones and the italic
  font come with the package, so remove them from your own `pubspec.yaml`.
- Moderation is two callbacks on `LemonSliceCall`, `onUserTranscript` and `onAgentTranscript`, in place of
  editing `moderation.dart`.
- New `onConnected(sessionId)` callback on `LemonSliceCall`: the LemonSlice session id, once per call, when your
  start-call route answers.
- The route handlers moved from `backend/lemonslice/` to `server/`. The example app and its backend moved to
  `example/`.
- Only if you copied the call while FaceTime was still called `premium`: that id is now `standard`, and the id
  that was `standard` then (FaceTime Lite) is now `lite`. If your code already has `lite`, change nothing.
