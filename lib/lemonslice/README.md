# LemonSlice call for Flutter (iOS)

A full-screen video call with a LemonSlice avatar, as one Flutter widget: `LemonSliceCall`. The visitor picks a voice and a video model, starts the call, talks or types, and hangs up.

It is the Flutter counterpart of `hosted-livekit-expo`'s `src/lemonslice/`, and it talks to the same backend routes. The logic in `core/` is a line-by-line port; the look in `ui/` follows the Expo app, drawn with Flutter widgets.

**If you are a coding agent adding this to an app:** read "Before you start", do "Part 1" and "Part 2" in order, then run "Check it worked". The repo around this folder is a working example: its `lib/call_screen.dart`, `ios/Runner/Info.plist` and `pubspec.yaml` show each step done.

## Requirements

| Need | Detail |
| --- | --- |
| Platform | iOS. Nothing here is iOS-only code, but only iOS has been set up and looked at. |
| Flutter | 3.38 or later (Dart 3.10), which `livekit_client` 2.15 needs. Built with 3.50. |
| Xcode | 16 or later, with CocoaPods. |
| iOS | 15.0 and later (`platform :ios, '15.0'` in `ios/Podfile`). |
| Host app | A `MaterialApp`, or anything that provides a `Navigator`, an `Overlay` and Material localizations. The voice list is a bottom sheet and the model list is a menu. |
| Backend | Any server you control that can hold a secret. Node 18 or later can use the files in `server/` as they are. Other languages make two HTTP requests, described in Part 1. |

## Before you start

Find these out about the app first. Ask the user for anything you cannot find. Do not guess.

| Find out | Where to look | Why it matters |
| --- | --- | --- |
| Flutter version | `flutter --version` | 3.38 or later. |
| Navigation | `go_router`, `auto_route`, or plain `Navigator` | Step 6 of Part 2 opens the call screen with it. |
| How users sign in | The app's API client | The call's two requests need the same auth header. |
| The backend | Where the app's API lives | Part 1 adds two routes there. |
| Characters | Where the app keeps them | Each needs an id, a public https portrait, and pill texts. |

### Two things this is not finished without

Both are easy to leave for later, and both leave the user with a call that looks broken.

1. **A working LemonSlice API key on the backend.** Without it "Start call" fails with `LEMONSLICE_API_KEY is not set`.
   - Look first. The team may already use LemonSlice somewhere else, so search the backend's env files, secrets and config for `LEMONSLICE`. If a key is there, use it.
   - If there is none, ask the user for one as soon as you start, not at the end. Have them put it in the backend's environment as `LEMONSLICE_API_KEY`.
   - Then prove it works with the free check in Part 1, step 5. A key that is set but wrong fails there too.
   - Never put it in the app, in a `--dart-define` value, or in git. Never print it.
2. **Suggestion pills on the call screen.** The pills are how a visitor finds out what she can do. The component shows none unless you pass them. Part 2, step 5 is not optional.

Two more things only the user can give you:

- **A voice id for each character,** if the app's data has none. Voices are Fish Audio ids.
- **Permission to place a test call.** A call uses LemonSlice credits. Everything up to "Start call" is free.

Portraits must be public `https` URLs. LemonSlice downloads the image, so it has to be reachable from the internet, and the crop route refuses a URL that is not `https`.

## Part 1: the backend

The app calls two routes on your backend:

| Route | What it does |
| --- | --- |
| `start-call` | Creates the call. Checks the user, chooses the prompt, voice and portrait, and returns a token for one room. |
| `avatar-variant` | Crops the portrait to suit each video model. The app calls it when the call screen opens. |

If the app has no backend, it needs one for this. Two serverless functions are enough.

### 1. Copy the handlers

Copy the four files in `server/` into the backend, for example to `src/lemonslice-server/`. They have no dependencies. They need a runtime with the web `fetch`, `Request` and `Response`, which Node has had since version 18.

They are the same code as `@lemonslice/hosted-lemonslice-call/server`. If the backend already has that package, import the two functions from it and skip the copy.

### 2. Build the two handlers

`findUser` and `findCharacter` stand for the backend's own code.

```ts
import { createAvatarVariantHandler, createRoomHandler } from "./lemonslice-server";

const LEMONSLICE_URL = "https://lemonslice.com/api/liveai/rooms";
const apiKey = process.env.LEMONSLICE_API_KEY ?? "";

/** Refuses anyone who is not signed in. Returning nothing lets the request through. */
async function authorize(request: Request) {
  const user = await findUser(request.headers.get("Authorization"));
  if (!user) return Response.json({ error: "Not signed in" }, { status: 401 });
}

export const startCall = createRoomHandler({
  apiKey,
  lemonSliceUrl: LEMONSLICE_URL,
  authorize: async (request) => {
    const rejection = await authorize(request);
    if (rejection) return rejection;
    const id = new URL(request.url).searchParams.get("character");
    if (!findCharacter(id)) return Response.json({ error: "No such character" }, { status: 404 });
  },
  room: (request) => {
    const character = findCharacter(new URL(request.url).searchParams.get("character"))!;
    return { prompt: character.prompt, voiceId: character.voiceId, agentImageUrl: character.imageUrl };
  },
});

export const avatarVariant = createAvatarVariantHandler({
  apiKey,
  lemonSliceUrl: LEMONSLICE_URL,
  authorize,
});
```

How the options work:

- **`authorize(request)`** runs first, on both routes. Return a `Response` to refuse the request. Return nothing to allow it. Use the same check as the rest of the backend, so a call is as private as a chat. Refuse an unknown character here too, as above: `room` has no way to refuse.
- **`room(request)`** returns the `prompt` (her personality, up to 40,000 characters), the `voiceId` and the `agentImageUrl` for this call. The app's request body has no room for your own fields, so tell characters apart by the URL, as `?character=` does here, or by a header.
- **What the phone can override.** The request body may carry `model`, `agent_image_url` and `voice_id`, and each one wins over what `room` returns. The app sends `model` (the visitor's pick from the menu), `agent_image_url` (the cropped portrait), and `voice_id` when the visitor picks a voice other than **Suggested**. Suggested sends no voice, so the one from `room` is used. The prompt can only come from `room`.
- **Voice pipeline and languages.** `room` may also return `voicePipeline` (cascaded `{ type: "cascaded", stt: { model }, llm: { model }, tts: { model } }` or realtime `{ type: "realtime", model: "fishaudio/live-3" }`, each model one of `VOICE_PIPELINE_MODELS` in `server/voicePipelines.ts`), `subtitles: { translateTo: "ja" }` (her transcript lines come translated) and `replyLanguage` (a language she always replies in; omitted or `"auto"`, she replies in the visitor's). Omit them for the default pipeline: AssemblyAI STT 3.7 Realtime Agent, Gemma 4 31B and Fish Drama 3. The app's Debug menu (`voicePipelinePicker`) sends its own pick as `voice_pipeline`, `subtitles_translate_to` and `reply_language`. The handler uses that pick, over what `room` returns, only with `allowVoicePipelinePick: true`. Leave that off in production: without it the pick is ignored. A pipeline that is not a listed combination is refused with a 400.

### 3. Mount them

Each handler takes a web `Request` and returns a web `Response`. Give it the untouched request: if something has already read the body, the handler fails.

| Backend | How to mount |
| --- | --- |
| Next.js App Router | In `app/api/lemonslice/start-call/route.ts`: `export const POST = startCall;` |
| Hono | `app.post("/api/lemonslice/start-call", (c) => startCall(c.req.raw));` |
| Bun, Deno, Cloudflare Workers, Expo API routes | Pass the incoming `Request` straight in. |
| Express, Fastify and others with Node's own `req` and `res` | Build a `Request` first. See below. |

For Express:

```ts
/** Lets a handler that takes a web Request run as an Express route. */
function toExpress(handler: (request: Request) => Promise<Response>) {
  return async (req: express.Request, res: express.Response) => {
    const request = new Request(`${req.protocol}://${req.get("host")}${req.originalUrl}`, {
      method: "POST",
      headers: { "content-type": "application/json", authorization: req.get("authorization") ?? "" },
      body: JSON.stringify(req.body ?? {}),
    });
    const response = await handler(request);
    res.status(response.status).type("application/json").send(await response.text());
  };
}

app.post("/api/lemonslice/start-call", express.json(), toExpress(startCall));
app.post("/api/lemonslice/avatar-variant", express.json(), toExpress(avatarVariant));
```

Three things to get right:

- **Both routes are `POST`.**
- **Keep the two side by side.** The app finds `avatar-variant` by replacing the last part of `startCallUrl`. If yours is somewhere else, pass `avatarVariantUrl` to the widget.
- **Let `avatar-variant` run for up to three minutes.** The first time LemonSlice sees a portrait it makes the crops, and that is slow. Later requests are quick. On a host with a short limit, raise it for this route. On Vercel that is `export const maxDuration = 300;` in the route file.

### 4. Set the key

The key has to be in the backend's environment as `LEMONSLICE_API_KEY` before you go on. See "Two things this is not finished without".

- Add the name to `.env.example` with no value.
- Put the real key in the env file the server actually loads, or have the user do it. Check how the server reads its environment: a key in a file nothing loads is the same as no key.
- Restart the server afterwards. Most servers read the environment once, at start.

### 5. Check the routes

This asks which crops exist for a portrait. It makes nothing and costs nothing, and it only succeeds with a key LemonSlice accepts. Run it, and do not go on to Part 2 until it answers `200`.

```sh
curl -i -X POST "http://localhost:3000/api/lemonslice/avatar-variant" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer <a signed-in user's token>" \
  -d '{"image_url":"https://example.com/portrait.jpg","variant_ids":["portrait","bust"],"generate":false}'
```

| Answer | Meaning |
| --- | --- |
| `200` and `{"images":{...}}` | Working, and the key is good. `images` is empty for a portrait that has no crops yet. |
| `500` and `LEMONSLICE_API_KEY is not set` | Not done. The key is missing, or the server did not load it, or it was not restarted. Fix this now. If you have no key, stop and ask the user for one. |
| `401` and `Invalid API key` | Not done. LemonSlice refused the key. Ask the user for the right one. |
| Your own `401` | `authorize` refused the request. Send the same request without the header to check that it does. |
| `404` | The route is not where the app will look for it. |

Then send `start-call` a request with no `Authorization` header and expect your `401`. Do not send it a valid one to test: that creates a real session.

### A backend that is not JavaScript

Make the same two routes by hand. In each, check the user first, then make one request to LemonSlice with the header `X-API-Key: <your key>` and a JSON body.

**`start-call`.** `POST https://lemonslice.com/api/liveai/rooms`:

```json
{
  "transport_type": "livekit",
  "prompt": "<her personality>",
  "voice_id": "<voice_id from the app's request, or else the character's Fish Audio voice id>",
  "agent_image_url": "<agent_image_url from the app's request, or else the character's portrait>",
  "supports_vp9": false,
  "model": "<model from the app's request, when present>"
}
```

Answer the app with `room_url`, `token` and `session_id` from LemonSlice's answer, and with its status code.

**`avatar-variant`.** `POST https://lemonslice.com/api/liveai/hosted-avatar-variants` with the app's `image_url`, `variant_ids` and `generate` unchanged. Accept only an `https` image URL and at most 8 variant ids. Send LemonSlice's answer back as it is. Allow three minutes.

What the app sends to each route is under "What the app sends".

### Optional: spending limits and transcripts

Pass `webhookUrl` to `createRoomHandler`, or return one from `room`, and LemonSlice posts events for each session to that URL on your backend:

| Event | Sent | Your answer |
| --- | --- | --- |
| `session.usage` | During the call, with `session_id` and `credits_used_total` | `{ "terminate": true }` ends the call. Anything else lets it run. |
| `session.ended` | Once, with `credits_used_total` and `full_transcript` | Any `2xx`. |

## Part 2: the app

### 1. Copy the folder

Copy `lib/lemonslice/` into the app's `lib/`. Import only `lemonslice/lemonslice.dart` from outside it. The folder imports nothing from the rest of the app.

### 2. Add the packages

```sh
flutter pub add livekit_client just_audio audio_session http cupertino_icons
```

Then add the two tones and the italic font to the app's `pubspec.yaml`, with the path to where the folder now sits:

```yaml
flutter:
  assets:
    - lib/lemonslice/assets/ring.m4a
    - lib/lemonslice/assets/hangup.mp3
  fonts:
    - family: LsInterItalic
      fonts:
        - asset: lib/lemonslice/assets/fonts/Inter-Italic.ttf
          style: italic
```

The tone paths are also written in `ui/sounds.dart`. If the folder sits somewhere else, change them there too. The font is Inter Italic (SIL Open Font License, in `assets/fonts/Inter-LICENSE.txt`). It draws narrated actions such as "Ember does a victory dance." Without it they fall back to the system font's italic, which Flutter draws badly on iOS.

### 3. iOS settings

In `ios/Runner/Info.plist`, inside the top `<dict>`:

```xml
<key>NSMicrophoneUsageDescription</key>
<string>Your microphone is used to talk with the avatar during a call.</string>
<key>NSCameraUsageDescription</key>
<string>The camera is not used. Calls use your microphone only.</string>
```

WebRTC links the camera API, so App Store review wants the camera text even though the call never opens the camera.

For a development backend over plain `http` on your Mac or your network, also add:

```xml
<key>NSAppTransportSecurity</key>
<dict>
  <key>NSAllowsLocalNetworking</key>
  <true/>
</dict>
<key>NSLocalNetworkUsageDescription</key>
<string>Used to reach a development backend on your network.</string>
```

In `ios/Podfile`, set `platform :ios, '15.0'` (or higher). Then `cd ios && pod install`.

### 4. Keep it in portrait

The layout is portrait only. Lock the app, or at least the call screen:

```dart
SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
```

and list only `UIInterfaceOrientationPortrait` under `UISupportedInterfaceOrientations` in `Info.plist`.

### 5. The call screen

Give `LemonSliceCall` the whole screen, and add a way out. This is `lib/call_screen.dart` in the example, trimmed:

```dart
import 'lemonslice/lemonslice.dart';

LemonSliceCall(
  key: ValueKey(character.id),
  startCallUrl: 'https://api.example.com/api/lemonslice/start-call?character=${character.id}',
  headers: () async => {'Authorization': 'Bearer ${await auth.token()}'},
  agentImageUrl: character.imageUrl,
  models: const [
    LemonSliceVideoModelOption(LemonSliceVideoModel.roleplay),
    LemonSliceVideoModelOption(LemonSliceVideoModel.premium),
    LemonSliceVideoModelOption(LemonSliceVideoModel.standard),
  ],
  suggestions: const [
    Suggestion('Hug your pet cat.', turns: 5),
    Suggestion('Give me a flower.', turns: 5),
    Suggestion('Show me a dance move.', turns: 5),
  ],
  onStarted: () => setState(() => inCall = true),
  onEnded: () => setState(() => inCall = false),
)
```

- **`suggestions` is not optional.** The pills are how a visitor finds out what she can do. They show on the Roleplay model only, so list `roleplay` in `models`. First makes it the default.
- **A new character is a new widget.** Key it by the character's id, so the old call never shows a new face.
- **Hide your close button during a call** (`onStarted` to `onEnded`). The call's own controls sit in the top-left corner, and hanging up is the way out.
- **Do not let a `Scaffold` resize it for the keyboard.** If the screen has a `Scaffold`, set `resizeToAvoidBottomInset: false`. The call moves its sheet with the keyboard itself.
- **Do not navigate away in `onEnded`.** It also runs when a call fails to start, and the start screen then shows why.

### 6. Open it

Push the call screen however the app navigates, as a full-screen page. The example pushes a `MaterialPageRoute` with `fullscreenDialog: true` from its **Video call** button.

## Check it worked

1. The backend check in Part 1, step 5 answers `200`. That proves the API key is set and LemonSlice accepts it. Anything else means the call will not start.
2. The call screen passes `suggestions`, and `roleplay` is in `models`.
3. `flutter analyze` reports no issues, and `flutter test` passes.
4. `flutter run` on the iOS simulator opens the app with no red screen.
5. The call screen shows her portrait and a "Start call" button. Above the button is a "Voice" button, and beside it a "Video model" menu when there is more than one model.
6. The run log has no line containing `[lemonslice]`. Every one of those is an error or a warning.

**These place a real call, which uses LemonSlice credits. Do them only if the user said you may. Otherwise list them for the user.**

7. Tapping "Start call" asks for the microphone once, rings, then shows her video.
8. She hears you, you hear her, and a typed message gets an answer.
9. On the Roleplay model, the suggestion pills show above the message field. Tapping one sends it, and that pill goes away.
10. Hanging up returns to the start screen and calls `onEnded`.
11. On a real phone, sound works both ways. The simulator hides audio problems.

## Props

| Prop | Type | What it does |
| --- | --- | --- |
| `startCallUrl` | `String`, required | Full URL of your start-call route. A relative path does not work: a phone has no page origin. |
| `avatarVariantUrl` | `String?` | Full URL of your avatar-variant route. Defaults to `avatar-variant` next to `startCallUrl`. |
| `headers` | `FutureOr<Map<String, String>> Function()?` | Headers sent to both routes, such as `Authorization`. Called for every request, so it can read a fresh token. |
| `agentImageUrl` | `String?` | Portrait shown before her video arrives. Also the image sent for cropping. |
| `suggestedVoiceId` | `String?` | The Fish Audio voice your `room` uses for this character. It names the **Suggested** row when it matches a listed voice, as in "Olivia (Suggested)", and lets that row play a preview. It changes nothing about the call. |
| `models` | `List<LemonSliceVideoModelOption>?` | Video models in menu order. `LemonSliceVideoModelOption(LemonSliceVideoModel.premium, label: 'HD')` renames one. The first is selected. Defaults to standard then premium. One entry hides the menu. `LemonSliceVideoModel.voice` is voice only (sent as model `none`): no avatar video, her image in a circle, and the call is live once her voice arrives. No webhooks are sent for voice-only calls yet. |
| `suggestions` | `List<Suggestion>` | Pills above the message field. None by default, so pass them. Shown for the roleplay model only. |
| `avatarVariants` | `bool` | Prepare a crop of the portrait through the avatar-variant route. Default `true`. Needs `agentImageUrl`. |
| `supportsVp9` | `bool` | Sent to start-call as `supports_vp9`. Default `false`. |
| `voicePipelinePicker` | `bool` | Debug. A **Debug** pill in the top corner of the start screen opens a menu: cascaded (STT, LLM, TTS) or realtime (speech to speech), each model, the reply language and the transcript translation. The pick is sent with the call; the backend uses it only with `allowVoicePipelinePick: true`. Default `false`, and then nothing is sent. |
| `voicePipelinePickerStart` | `VoicePipelineSettings?` | Debug. What the menu starts on: `VoicePipelineSettings(pipeline: CascadedPipeline(stt: ..., llm: ..., tts: ...), translateTo: 'off', replyLanguage: 'auto')`. Match the room's own values, so an untouched menu sends those. Defaults to the default pipeline, translation off and reply language auto. |
| `onStarted` | `VoidCallback?` | Called when a call begins: "Start call" was pressed and the screen switches to ringing. |
| `onEnded` | `VoidCallback?` | Called every time a call ends, for any reason, and when a call fails to start. |

The default menu names are FaceTime Lite (`standard`), FaceTime (`premium`) and Roleplay (`roleplay`).

### Voices

The start screen has a **Voice** button beside the video model menu. It opens a sheet of 22 voices, each with a short description and a play button for a sample, and a filter for All, Female or Male. The first row is **Suggested**, and it is selected to begin with. Suggested keeps the voice your `room` returns; any other row sends that Fish Audio voice to the start-call route. The list is in `core/voices.dart` and matches the web UI and the Expo app.

### Suggestion pills

Tapping a pill sends its message, and an action pill leaves for the rest of the call unless it is `sticky`. Scene pills stay; the one for the image she is on is hidden. If the message fails to send, the pill comes back. The fields are the web package's, and `Suggestion.fromJson` reads its `{ label, chatMessage?, turns?, sticky?, image?, roleplayPrompt? }`.

| Field | What it does |
| --- | --- |
| `label` | Shown on the pill, and sent as the visitor's message when tapped unless `chatMessage` is set. |
| `chatMessage` | Sent in place of the label. |
| `sticky` | Keeps an action pill after a tap, so it can be tapped again. |
| `turns` | Also hide the pill after this many visitor messages, tapped or not. Leave it out to keep the pill until it is tapped. |
| `image` | Makes it a scene change. She moves to this image, which must be a public https URL. |
| `prompt` | Scene pills only. Describes the change, replacing the default description. `roleplayPrompt` in JSON. |

## What the app sends

The same as the Expo and web calls. The handlers in `server/` already speak this.

**Start a call.** `POST` to `startCallUrl`, with your `headers`, and JSON:

```json
{ "supports_vp9": false, "model": "roleplay", "agent_image_url": "https://...", "voice_id": "..." }
```

With `voicePipelinePicker` on, it also carries the Debug menu's pick:

```json
{
  "voice_pipeline": { "type": "cascaded", "stt": { "model": "..." }, "llm": { "model": "..." }, "tts": { "model": "..." } },
  "subtitles_translate_to": "off",
  "reply_language": "auto"
}
```

`model` is `cwm-1-lite`, `cwm-1`, `roleplay`, or `none` for voice only. `agent_image_url` is sent when a crop was prepared. `voice_id` is sent when the visitor picked a voice other than Suggested. The answer must be `{ "token": "...", "room_url": "wss://...", "session_id": "..." }`. Any other status shows on the start screen as "Room request failed", with the status and the body.

**Prepare a crop.** `POST` to `avatarVariantUrl`, with your `headers`, and `{ "image_url": "https://...", "variant_ids": ["portrait", "bust"], "generate": false }`. The app asks once with `generate: false`, then with `generate: true` for the missing ones. Roleplay uses `bust`; the other models use `portrait`.

Use `https` for a deployed backend: iOS refuses plain `http` to hosts on the internet.

## How it is put together

```
lib/lemonslice/
  lemonslice.dart    What the folder exports: LemonSliceCall, its option types, Suggestion.
  moderation.dart    Two functions called with each finished line. Empty. Yours to fill in.
  assets/            Ring tone, hang-up tone, and Inter Italic for narrated actions.
  core/              Talks to your backend and to the LiveKit room. No UI. Avoid editing.
  ui/                Everything on screen. Edit freely.
```

`core/`, ported from the Expo app's `core/`:

| Dart file | Expo file | What it does |
| --- | --- | --- |
| `room.dart` | `room.ts` | Calls your start-call route. |
| `call_controller.dart` | `useLemonSliceCall.ts` | The call's state: idle, connecting, live, ended, error. A `ChangeNotifier`. |
| `avatar_variant.dart` | `avatarVariant.ts` | Calls your avatar-variant route and remembers the crops. |
| `models.dart` | `models.ts` | The video models and their names. |
| `voice_pipelines.dart` | `voicePipelines.ts` (web) | The voice pipelines, their models, and the languages the Debug menu offers. |
| `transcript.dart` | `useTranscript.ts` | Receives her speech and the visitor's as text, and sends typed messages. |
| `suggestions.dart` | `suggestions.ts` | Which pills to show, and scene changes. |
| `voices.dart` | `voices.ts` | The voices, their filters, and where each sample is. |
| `idle_countdown.dart` | `useIdleCountdown.ts` | The idle warning. |

`ui/`, from the outside in:

| Dart file | Expo file | What it does |
| --- | --- | --- |
| `lemon_slice_call.dart` | `LemonSliceCall.tsx` | The widget you render. Start screen, ringing, and the room around a live call. |
| `call_room.dart` | `CallRoom.tsx` + `useAvatarVideo.ts` | Joins the LiveKit room, reads it, and hands plain values to `CallView`. Leaving the tree leaves the room. |
| `call_view.dart` | `CallScreen.tsx` | The in-call layout. It takes plain values, so it can be shown without a call. Renamed so it is not confused with the example's `CallScreen`. |
| `call_stage.dart` | `CallStage.tsx` | Her portrait and video, or for voice only her image in a circle. |
| `call_controls.dart` | `CallControls.tsx` | Hang up, mute, transcript, and the round button they share. Tap targets are `CupertinoButton`. |
| `message_panel.dart` | `MessagePanel.tsx` | The bottom sheet: its heights, gestures and shape. |
| `transcript_thread.dart` | `TranscriptThread.tsx` | The scrolling transcript. |
| `suggestion_pills.dart` | `SuggestionPills.tsx` | The row of pills. |
| `composer.dart` | `Composer.tsx` | The message field and send button. |
| `floating_lines.dart` | `FloatingLines.tsx` | The bubbles that pop up above the sheet. |
| `action_bar.dart` | `ActionBar.tsx` | The start screen's menus and button, and the "Calling..." bar. |
| `pickers.dart` | `VoicePicker.tsx` + `ModelPicker.tsx` | The voice button and its sheet, and the video model menu. |
| `voice_preview.dart` | `useVoicePreview.ts` | Plays one voice sample at a time. |
| `voice_pipeline_debug.dart` | `VoicePipelineSetup.tsx` (web) | The Debug pill and its sheet, for `voicePipelinePicker`. |
| `glass.dart` | `Glass.tsx` | The surface every floating control sits on. |
| `theme.dart` | `theme.ts` + `useFade.ts` + `useReduceMotion.ts` | Colors, the text size, spacing, fade time. |
| `sounds.dart` | `sounds.ts` | Ring and hang-up tones. |
| `screen_corners.dart` | `screenCorners.ts` | Corner radius of each iPhone screen, for the sheet's lower corners. |

The Expo app's `useKeyboardHeight.ts` has no counterpart: Flutter already moves `MediaQuery.viewInsets` with the keyboard, frame by frame.

## Different from the Expo app

| | Expo | Flutter |
| --- | --- | --- |
| Floating surfaces | Liquid Glass on iOS 26, a system blur before | A blur with a hairline edge everywhere. Flutter draws its own pixels, so it cannot show Liquid Glass without a native view per surface. |
| Solid surfaces | With Reduce Transparency on | With Increase Contrast on. Flutter does not report Reduce Transparency. |
| Voice sheet and model menu | SwiftUI, through `@expo/ui` | A Material bottom sheet and `MenuAnchor`, styled dark. |
| Icons | SF Symbols | `CupertinoIcons` |
| Tones | `expo-audio` with `keepAudioSessionActive` | `just_audio` with `handleAudioSessionActivation: false`. Same reason. |
| Room | `<LiveKitRoom>` | `CallRoom` owns a `Room` and disconnects it on dispose. |
| Turning on the preview and start screen | `xcrun simctl ... defaults write` | `--dart-define` |

## Changing things

| To change | Edit |
| --- | --- |
| Colors | `ui/theme.dart`, `LsTheme`. |
| Text size | `ui/theme.dart`, `lsText`. There is one size everywhere. |
| Words on screen | Plain strings in `action_bar.dart`, `call_view.dart`, `composer.dart`, `floating_lines.dart`, `call_room.dart` and `pickers.dart`. VoiceOver labels sit beside the controls they describe. |
| Menu names | `LemonSliceVideoModelOption(LemonSliceVideoModel.premium, label: 'HD')` in `models`. |
| Message field height | `composerHeight` in `ui/composer.dart`. |
| Transcript height | `_expanded` in `ui/message_panel.dart`. |
| How fast the controls fade | `fadeDuration` in `ui/theme.dart`. |
| How long a sent bubble stays | `_hold` in `ui/floating_lines.dart`. |
| Ring and hang-up sounds | Replace the files in `assets/`, or remove the calls in `lemon_slice_call.dart`. |
| Video shape | `videoAspect` in `ui/theme.dart`. |
| Moderation | Fill in `moderation.dart`. It is called with each finished line and the session id. |
| No voice choice | Remove the Voice field from `ui/action_bar.dart`. |

## Rules that keep it working

- **Keep `handleAudioSessionActivation: false` on the tone players in `sounds.dart`.** A player that manages the session switches it off when the tone stops, and the call goes silent both ways. It only shows on a real phone. Do not swap in `audioplayers`: it deactivates the session whenever nothing of its own is playing.
- **Put `CallControls` after `MessagePanel`.** The panel covers the screen to catch swipes, so anything under it cannot be tapped.
- **No `Scaffold` resizing, no `SafeArea` around the call.** It reads the safe area and the keyboard itself.
- **Keep the `TranscriptController` alive for the whole call,** even with no transcript on screen. It also sends typed messages and counts turns for the pills. `CallRoom` already does.
- **Register stream handlers before `room.connect`.** `CallRoom` builds the transcript, idle and scene listeners first, so nothing she sends at the start is missed.
- **Leave `core/` and `server/` alone** unless the LemonSlice protocol changes. They mirror the web package.

## When something goes wrong

| What you see | Why | Fix |
| --- | --- | --- |
| `MissingPluginException`, or the app closes on launch | The native app was not rebuilt after adding packages | Stop the app, `cd ios && pod install`, then `flutter run` again. A hot restart is not enough. |
| "ClientException" or "Connection refused" on Start call | The phone cannot reach the backend. `localhost` on a phone is the phone itself | Use a URL the phone can reach: `flutter run --dart-define=LEMONSLICE_URL=http://<your Mac's address>:4001` in the example |
| "Room request failed (500): LEMONSLICE_API_KEY is not set" | The backend has no key, did not load it, or was not restarted | Part 1, steps 4 and 5 |
| No pills during a call | `suggestions` was not passed, or the call is not on the Roleplay model | Part 2, step 5 |
| "Room request failed (401)" or another number | Your start-call route refused the request, or LemonSlice refused the key | Check `headers` and the route's `authorize`. `Invalid API key` in the message means the key is wrong |
| "Room request failed (404)" | `startCallUrl` does not point at the route | Compare it with the route's path. Include the backend's base URL |
| "Could not prepare the avatar", or "Preparing avatar…" never ends | The avatar-variant route is missing, refused the request, or timed out | Part 1, steps 3 and 5 |
| It rings and never connects | The backend answered, but the avatar did not join | Check the server logs and the LemonSlice API key on the server |
| No sound either way on a real phone, but the ring tone played | The audio session was switched off | See the first rule above |
| "Microphone access is off" | The visitor refused the microphone | They allow it in Settings, under the app |
| Controls cannot be tapped | Something is drawn over them | Put `CallControls` after `MessagePanel` |
| "No MaterialLocalizations found" when tapping Voice | The app is a `CupertinoApp` or a bare `WidgetsApp` | Use `MaterialApp`, or add `GlobalMaterialLocalizations.delegate` |
| `Unable to load asset: lib/lemonslice/assets/ring.m4a` (a warning only; the call still works) | The tones are not listed in `pubspec.yaml`, or the folder moved | Part 2, step 2 |

## What has been tested

| Checked | How |
| --- | --- |
| `flutter analyze` | No issues, Flutter 3.50.2 |
| `core/` logic: models, crops, voices, pills, transcript merging | Unit tests in `test/widget_test.dart` |
| The in-call screen with made-up data: transcript, send, the handle, tap to hide the controls and back, swipe up to open the transcript | Widget tests |
| The start screen, the voice sheet and its filter, picking a voice | Widget tests |
| How each screen lays out | Rendered off-screen at iPhone 16 Pro size and checked by eye |

Not tested: a build in Xcode, the iOS simulator or a phone, a real call, sound, the keyboard on a device, VoiceOver, iPad, and any Flutter other than 3.50.
