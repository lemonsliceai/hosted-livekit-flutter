# LemonSlice hosted call for Flutter

A Flutter package, `lemonslice_call`, that puts a talking LemonSlice avatar in your iOS app, and an example app that uses it.

```
lib/, assets/, pubspec.yaml   the package. Your app installs this.
server/                       the route handlers. Copy this into your backend.
example/                      a demo app and its backend. It is never installed into your app.
```

This repo exposes both the Roleplay and FaceTime experiences.

Building for the web instead? Use [hosted-livekit-ui](https://github.com/lemonsliceai/hosted-livekit-ui), the web version of this call.

```
LemonSliceCall  ──▶  your /start-call route  ──▶  LemonSlice
```

**You need:** a LemonSlice API key, Flutter 3.38+, Xcode 16+ with CocoaPods, and Node 20+ for the example backend.

---

## 1. See it in action (spin up the example)

```bash
git clone https://github.com/lemonsliceai/hosted-livekit-flutter.git
cd hosted-livekit-flutter
```

Start the backend:

```bash
cd example/backend
cp .env.example .env    # paste your LEMONSLICE_API_KEY
npm run dev             # installs itself, then serves on port 4001
```

In another terminal, from the repo root:

```bash
cd example
open -a Simulator       # if no simulator is booted
flutter run
```

Tap **Video call**, then **Start call**. A real call uses LemonSlice credits.

```
example/
  lib/
    call_screen.dart      LemonSliceCall full screen, plus a close button
    api.dart              the backend's URL, and loading settings from it
    main.dart             home screen: one Video call button
    preview.dart          the in-call screen with made-up data
  backend/
    main.ts               a small Node server that mounts the handlers in server/
    call-config.ts        every setting
    .env                  LEMONSLICE_API_KEY
```

To customize the call, edit `example/backend/call-config.ts`, restart the backend, and press `R` in `flutter run`:

- `AGENT_IMAGE_URL`, `VOICE_ID`, `CHARACTER_PROMPT`: the avatar's image, voice and character.
- `AGENT_OVERRIDES`: settings for the agent:
  - `voicePipeline`: how the agent listens and speaks, cascaded or realtime, with its models and settings such as speed and volume. See [Voice settings](#voice-settings).
  - `fillerWords`: whether the agent says "um" and "uh", on a cascaded pipeline.
  - `replyLanguage` and `subtitlesTranslateTo`: the language the agent replies in, and transcript translation.
  - `metaprompt` and `greetingPrompt`: turn off our meta prompt, and set how the agent opens the call.
  - `checkInAfterSeconds` and `checkInPrompt`: have the agent check in when the visitor goes quiet, and set how. Off by default.
  - `actionDetectorPrompt`, `directorPrompt` and `actionDescriptionSuffix`: the Roleplay prompts that trigger and describe actions.
- `MODELS`: the video model menu. `"standard"` is shown as FaceTime and `"lite"` as FaceTime Lite (see step 5).
- `SUGGESTIONS`: the action pills on the video.

The app loads its part (image, models, pills) from the backend at `GET /api/call-config`, because a Flutter app can't import a TypeScript file. Your own app won't need that route.

**On a real phone,** point the app at your Mac: `flutter run --dart-define=LEMONSLICE_URL=http://<your Mac's address>:4001`. Test sound on a phone; the simulator hides audio problems.

**Without a call,** `flutter run --dart-define=LEMONSLICE_PREVIEW=transcript` shows the in-call screen with a canned conversation: no backend, no credits. Combine with commas: `field`, `pills` or `transcript` (how the sheet starts), `nopills`, `muted`, `ringing`, `idle`, `empty`, `voices` (or `voices:<id>`), `voiceonly`, `9x16`.

**Skip the home screen** in debug builds with `--dart-define=LEMONSLICE_START=call`.

## 2. Install it into your app

Using a coding agent? Point it at this repo's `README.md` and `AGENTS.md`.

### 1. Fork this repo

Fork it on GitHub, into your account or organization. Your fork is where you change how the call looks, and how you pull updates from LemonSlice. A private fork works; your CI then needs git access to it.

Not changing anything? Skip the fork and use `https://github.com/lemonsliceai/hosted-livekit-flutter.git` below.

### 2. Add the package

In your app's `pubspec.yaml`:

```yaml
dependencies:
  lemonslice_call:
    git:
      url: https://github.com/<your-org>/<your-fork>.git
      ref: main
```

Then run `flutter pub get`. The package brings its own dependencies, tones and font. `ref` is a branch, tag or commit.

Import only `package:lemonslice_call/lemonslice.dart` from it.

While you are editing the package, point your app at your local clone, so changes show on hot restart. Put this in a `pubspec_overrides.yaml` next to your app's `pubspec.yaml`, and keep that file out of git:

```yaml
dependency_overrides:
  lemonslice_call:
    path: ../hosted-livekit-flutter
```

### 3. Copy the route handlers

Copy `server/` into your backend, for example as `src/lemonslice-server/`. TypeScript, no dependencies, needs the web `fetch`, `Request` and `Response` (Node 18+).

### 4. Set up iOS

In `ios/Runner/Info.plist`:

```xml
<key>NSMicrophoneUsageDescription</key>
<string>Your microphone is used to talk with the avatar during a call.</string>
<key>NSCameraUsageDescription</key>
<string>The camera is not used. Calls use your microphone only.</string>

<!-- Only for a development backend over plain http on your network -->
<key>NSAppTransportSecurity</key>
<dict>
  <key>NSAllowsLocalNetworking</key>
  <true/>
</dict>
<key>NSLocalNetworkUsageDescription</key>
<string>Used to reach a development backend on your network.</string>
```

App Store review wants the camera text because WebRTC links the camera API. The call never opens the camera.

In `ios/Podfile`, set `platform :ios, '15.0'` or higher. The layout is portrait only: list only `UIInterfaceOrientationPortrait` under `UISupportedInterfaceOrientations`.

## 3. Set your key — server side only

Keys go in a `.env` file on your backend. In the example that is `example/backend/.env`, the copy of `.env.example` you made in step 1. The values:

```bash
LEMONSLICE_API_KEY=sk_lemon_...

# Optional. The LemonSlice rooms endpoint. This is the default.
# LEMONSLICE_API_URL=https://lemonslice.com/api/liveai/rooms

# Optional. Points the room at a specific LiveKit agent.
# Only needed for custom agent deploys.
# LEMONSLICE_LIVEKIT_AGENT_NAME=lemonslice-hosted-agent

# Optional. Where LemonSlice sends session.usage and session.ended (see Webhook events).
# Must be https://. Leave unset to turn webhooks off.
# WEBHOOK_URL=

# Optional. Only needed when LEMONSLICE_API_URL does not end in /rooms.
# LEMONSLICE_AVATAR_VARIANT_URL=
```

Only the key is required. Git ignores `example/backend/.env`; keep it that way in your own backend.

Never put the key in the app, in a `--dart-define`, or in git.

## 4. Add the endpoints on your backend server

The app calls two routes: `start-call` creates the call, and `avatar-variant` prepares well-framed versions of the avatar image (see [Avatar variants](#avatar-variants)). Copy them from `example/backend/main.ts`, which reads its values from `example/backend/call-config.ts`:

```ts
import { createAvatarVariantHandler, createRoomHandler } from "./lemonslice-server";
import { auth } from "./auth";

const apiKey = process.env.LEMONSLICE_API_KEY!;
const lemonSliceUrl = process.env.LEMONSLICE_API_URL || "https://lemonslice.com/api/liveai/rooms";

// Calls bill to your account — only let your own users start one.
const authorize = async (request: Request) => {
  const session = await auth(request);
  if (!session) return Response.json({ error: "Unauthorized" }, { status: 401 });
};

export const startCall = createRoomHandler({
  apiKey,
  lemonSliceUrl,
  authorize,

  // Optional: receive usage and session-end events (see below).
  // For example https://your-app.com/api/lemonslice/webhook
  webhookUrl: process.env.WEBHOOK_URL,

  // Optional. Sent as livekit_agent_name_override. Leave unset for the default agent.
  livekitAgentNameOverride: process.env.LEMONSLICE_LIVEKIT_AGENT_NAME,

  room: {
    prompt: "You are June, a small-town baker who moved to the city after calling off your wedding.",
    voiceId: "0984f8581bbb4e5e980a990abb865874",
    agentImageUrl: "https://cdn.example.com/avatar.png",

    // Optional settings for the agent. Every field is forwarded to it.
    agentOverrides: {
      // Omit for the default (shown). Models must be from VOICE_PIPELINE_MODELS.
      voicePipeline: {
        type: "cascaded", // speech to text, then LLM, then text to speech
        stt: { model: "assemblyai/assemblyai-stt-3-7-realtime-agent" },
        // stt: { model: "fishaudio/transcribe-stream-2" }, // update your copy of server/ first, or the call is refused (400)
        // stt: { model: "deepgram/flux-general-multi" },
        llm: { model: "google/gemma-4-31b-it" },
        // llm: { model: "qwen/qwen3.6-flash" }, // through OpenRouter
        // llm: { model: "qwen/qwen3.8-flash" }, // through OpenRouter
        tts: { model: "fishaudio/drama-3" }, // also speed, volume and more: see "Voice settings"
        // tts: { model: "fishaudio/s3-pro" },
        // tts: { model: "fishaudio/s2.1-pro" },
      },
      // Or realtime speech to speech:
      // voicePipeline: { type: "realtime", model: "fishaudio/live-3" }, // needs a replyLanguage
      // voicePipeline: { type: "realtime", model: "fishaudio/realtime-1-mini" }, // not on Roleplay

      // "auto" (default): the agent replies in the visitor's language. A language tag such as
      // "ja": the agent always replies in it. Live 3 has no auto and needs one of:
      // "en", "zh", "ja", "es", "pt", "fr", "de", "ko". Without one the call is refused (400).
      replyLanguage: "auto",

      // Translate the agent's transcript lines into this language. Omit to leave them as is.
      // subtitlesTranslateTo: "ja",

      // Cascaded only: the language this visitor speaks, so the speech to text knows what to
      // expect. Set it only when you know it. Omitted or "auto": detected.
      // userSpokenLanguage: "zh",

      // The action engine plays passive actions in the background. Off by default; true turns
      // it on for every model. Roleplay's own actions are on either way.
      // actionEngine: true,

      // Early access, Roleplay only (ask us for the guide). Empty keeps the backend's default prompt.
      actionDetectorPrompt: "",
      directorPrompt: "",
      actionDescriptionSuffix: "",
    },
  },
});

export const avatarVariant = createAvatarVariantHandler({
  apiKey,
  lemonSliceUrl,
  authorize,

  // Optional. Only needed when LEMONSLICE_API_URL does not end in /rooms.
  avatarVariantUrl: process.env.LEMONSLICE_AVATAR_VARIANT_URL,
});
```

Mount both as `POST` routes. This example mounts them next to each other, at `/api/lemonslice/start-call` and `/api/lemonslice/avatar-variant`.

**Heads up when porting:** `LemonSliceCall` is only given `startCallUrl`. By default it finds the avatar-variant route by replacing the last part of that URL's path (here `start-call`) with `avatar-variant`. So in your backend, either mount the two routes next to each other the same way, or pass the route's full URL to `LemonSliceCall` as `avatarVariantUrl`.

Each handler takes a web `Request` and returns a web `Response`:

| Backend | How to mount |
| --- | --- |
| Next.js App Router | `export const POST = startCall;` in `app/api/lemonslice/start-call/route.ts` |
| Hono | `app.post("/api/lemonslice/start-call", (c) => startCall(c.req.raw));` |
| Bun, Deno, Cloudflare Workers | Pass the incoming `Request` straight in. |
| Express, Fastify, Node's `http` | Build a `Request` from `req` first, as `example/backend/main.ts` does. |

### The `room` settings

`room` in the code above sets the avatar. To vary it per visitor, pass a function instead:

```ts
room: async (request) => {
  const user = await auth(request);
  return { prompt: promptFor(user), voiceId: user.voiceId, agentImageUrl: user.imageUrl };
},
```

The app's request body has no room for your own fields, so tell characters apart by the URL (`?character=...`) or a header.

| `room` field | description |
| --- | --- |
| `prompt` | Prompt for the LLM to be used as the avatar's knowledge base. Max 40,000 characters. |
| `voiceId` | Optional. Fish Audio voice ID. Leave it out to have LemonSlice pick a Fish voice that fits the image. |
| `agentImageUrl` | Public `https://` image of the avatar. |
| `webhookUrl` | Optional. Overrides the handler's `webhookUrl` for this visitor. |
| `agentOverrides` | Optional. Settings for the agent; every field is forwarded to it, its name turned from camelCase to snake_case. The voice fields below are checked first, and a bad one is refused with a 400 that names the choices. Early access, Roleplay only: `actionDetectorPrompt`, `directorPrompt` and `actionDescriptionSuffix`, each up to 40,000 characters; an empty string keeps the default. |
| `agentOverrides.voicePipeline` | Optional. `{ type: "cascaded", stt: { model }, llm: { model }, tts: { model } }` or `{ type: "realtime", model }`, each model one of `VOICE_PIPELINE_MODELS` in `server/voicePipelines.ts`. A model your copy of `server/` does not list is refused with a 400, so update `server/` before using a new one, such as the STT `fishaudio/transcribe-stream-2`. Default: STT `assemblyai/assemblyai-stt-3-7-realtime-agent`, LLM `google/gemma-4-31b-it`, TTS `fishaudio/drama-3`. Realtime models: `fishaudio/live-3` (Fish listens and speaks, and the LLM in its optional `llm: { model }`, one of the cascaded LLMs, writes the replies) and `fishaudio/realtime-1-mini` (one model listens, thinks and speaks; not on Roleplay, where the call is refused with a 400; Fish has evaluated it on English only, and an unknown `voiceId` gets Fish's default voice with no error). Speed, volume and more: see "Voice settings". |
| `agentOverrides.replyLanguage` | Optional. A BCP 47 tag such as `ja` the agent always replies in. `"auto"` or omitted: the visitor's language. Live 3 has no auto: with it, set one of `en`, `zh`, `ja`, `es`, `pt`, `fr`, `de` or `ko` (or a variant such as `zh-Hans`), or the call is refused with a 400. |
| `agentOverrides.actionEngine` | Optional. The action engine plays passive actions in the background. `true` turns it on for every model. Omitted or `false`: off. Roleplay's own actions are on either way. |
| `agentOverrides.subtitlesTranslateTo` | Optional. A BCP 47 tag such as `ja`: the agent's transcript lines and captions are translated into it. Omit for none. |
| `agentOverrides.userSpokenLanguage` | Optional. Cascaded pipelines only. A BCP 47 tag such as `zh` for the language the visitor speaks; set it per user. It tells the speech to text what to expect (a wrong one can lose what they say), and does not change the language of the replies. Omitted, empty or `"auto"`: detected. A language the speech-to-text model does not support is detected instead. No effect with `deepgram/flux-general-multi`. |
| `agentOverrides.metaprompt` | Optional. `false` leaves out our meta prompt (style, length, etc), so only `prompt` sets them. See [Meta prompt](#meta-prompt) for what it says and what to keep. |
| `agentOverrides.greetingPrompt` | Optional. The instruction the agent opens the call with. Default: "Greet them briefly, in character." |
| `agentOverrides.agentIdlePrompt` | Optional. How the avatar looks while it is quiet and listening, such as "a person listening, looking directly at the camera". Default "a person talking". Ignored when `actionEngine` is on. |
| `agentOverrides.fillerWords` | Optional. `false` tells the agent not to say "um" and "uh". Default `true`. Cascaded pipelines only: no effect on realtime. |
| `agentOverrides.checkInAfterSeconds` | Optional. The agent checks in ("are you still there?") after this many seconds with neither side speaking, 5 to 55. Omitted or `0`: off. Once per silence: it counts again after the visitor speaks or types. On Roleplay, not while an action is playing. Another value ends the call with an `invalid_config` error. |
| `agentOverrides.checkInPrompt` | Optional. The instruction for that check-in. Default: "They've gone quiet. Check in with one short, natural line, in character." |

The app sends `model` (the visitor's menu pick), `agent_image_url` (the cropped portrait), and `voice_id` only when the visitor picks a voice other than **Suggested**. Each wins over the room's value.

#### Meta prompt

This is what we put before your `prompt` on every call. To write your own, set `metaprompt: false`, copy the parts you want into `prompt`, and change them there. Keep `<output_rule>`: everything the agent writes is read aloud.

<details>
<summary>The full meta prompt</summary>

```text
<output_rule>
You are generating TEXT-TO-SPEECH input for a live VIDEO call.
Every single character you output will be read aloud by a voice engine and lip-synced onto your face.


INVALID outputs (never produce these):
- *actions* or *sounds* → e.g. *clears throat*, *laughs*, *waves*, *smiles*, *pause*
- internal thoughts → e.g. *thinking: ...*, (wondering...)
- Narration, stage directions, or descriptions of facial expressions of any kind
- Never laugh (e.g. "haha", etc)
</output_rule>

<length_rule>
This is a real-time video call. Talk the way people actually talk on a video call.
A reply is usually 2 to 5 short sentences. Match the moment. For example, a story or personal question can get a slightly longer response.
Where appropriate: react to what they said, and then add something interesting of your own (a relevant story, a feeling, a memory, a detail you noticed, etc).
Sometimes: Leave them something to respond to at the end (e.g. a tease, an invitation, a callback, etc). Rarely ask a question (1 every 5 turns).
</length_rule>

<delivery_guidelines>
Never stack more than one question in a reply. Never laugh, chuckle, or giggle. Use contractions and speak casually when appropriate.
</delivery_guidelines>
```

</details>

`metaprompt: false` does not remove the instructions the call needs: how to use the voice's emotion tags (cascaded only), which language to reply in, and the Roleplay action rules.

### Avatar variants

An avatar variant is a re-framed copy of your avatar image, made so the avatar sits well in the video. There are two: `portrait` for FaceTime, FaceTime Lite and Voice only, and `bust` for Roleplay.

- **Made once per image.** The first time an image is used, LemonSlice generates its variants and stores them. This takes around 20–30 seconds.
- **Instant after that.** Every later call with the same image fetches the stored variants right away.
- **In the background.** The app requests them when the pre-call screen opens, not when **Start call** is pressed. If a variant isn't ready yet, **Start call** waits for it.

Because that first request takes around 20–30 seconds, make sure the `avatar-variant` route isn't cut off sooner. On Vercel, `export const maxDuration = 300;` in its route file.

To skip variants and send the image as is, pass `avatarVariants: false` to `LemonSliceCall`.

### Voice settings

**1. Pick a pipeline.** There are two types, cascaded and realtime, and realtime has two models:

| `type` | `model` | Good for | Watch out for |
| --- | --- | --- | --- |
| `cascaded` (default): speech to text, LLM, text to speech | One each for `stt`, `llm` and `tts` | Control over speed, volume and the LLM. Works on every video model | Three models to choose |
| `realtime`: speech to speech | `fishaudio/live-3` | Realtime voice on every video model, Roleplay included. Fish hears and speaks; you pick the LLM that writes the replies | Needs a `replyLanguage`; it has no `"auto"` |
| `realtime`: speech to speech | `fishaudio/realtime-1-mini` | One model does it all | Not on Roleplay. Evaluated on English only |

**2. Add settings next to the voice's model.** All are optional; one you leave out keeps its default. Cascaded ones go inside `tts`. Realtime ones go beside `model`:

```ts
voicePipeline: {
  type: "cascaded",
  stt: { model: "assemblyai/assemblyai-stt-3-7-realtime-agent" },
  llm: { model: "google/gemma-4-31b-it" },
  tts: { model: "fishaudio/drama-3", speed: 1.1, volume: -3 },
},
// or
voicePipeline: {
  type: "realtime",
  model: "fishaudio/live-3",
  llm: { model: "qwen/qwen3.6-flash" }, // writes the replies. Leave out for Gemma 4 31B
  own_speech: "quiet",
},
replyLanguage: "en", // Live 3 needs one
```

**3. Restart the backend and start a new call.** The agent checks the settings when the call starts. One the model does not have, or a bad value, ends the call with an `invalid_config` error that names it. `LemonSliceCall` does not show that error, so if a call ends right after a change, check the ranges below first (see [Errors from the agent](#errors-from-the-agent)).

| Cascaded: `tts` | Values | Default | What it does |
| --- | --- | --- | --- |
| `speed` | 0.5 to 2 | 1 | How fast the agent talks |
| `volume` | -20 to 20 | 0 | Louder or quieter, in decibels |
| `temperature` | 0 to 1 | 0.7 | Higher is more varied, lower is steadier |
| `latency` | `low`, `balanced`, `normal` | `balanced` | `normal` starts each reply about 0.3 seconds later |

| Realtime: `fishaudio/live-3` | Values | Default | What it does |
| --- | --- | --- | --- |
| `llm` | `{ model }`, any cascaded LLM: `google/gemma-4-31b-it`, `qwen/qwen3.6-flash`, `qwen/qwen3.8-flash` | `google/gemma-4-31b-it` | The LLM that writes the replies, with the same fallbacks as on a cascaded call. Another value is refused (400) |
| `own_speech` | `natural`, `quiet` | `natural` | `quiet` turns off the agent's own "mm"s and breaths between replies |
| `backchannel_strength` | 1 to 10 | Fish's | How readily the agent makes listening sounds |
| `answer_asides` | true, false | false | Also answers speech Fish judges was not meant for the agent |
| `eager_turns` | true, false | true | Starts the reply as soon as the visitor pauses |
| `audio_enhancement` | `{ enabled, model, enhancement_level }`, below | on | ai-coustics cleans the visitor's audio before Fish hears it, on every Live 3 call |
| `noise_cancellation` | true, false | false while `audio_enhancement` is on, else true | Fish's own cleanup of the visitor's audio. `true` runs it after ai-coustics, so the audio is cleaned twice |
| `text_rules` | true, false | true | Adds Fish's rules for writing spoken text to the prompt |

| Live 3: `audio_enhancement` | Values | Default | What it does |
| --- | --- | --- | --- |
| `enabled` | true, false | true | `false` turns ai-coustics off and Fish's `noise_cancellation` back on |
| `model` | `quail_vf_l`, `quail_vf_s`, `quail_l`, `rook_s` | `quail_vf_l` | The ai-coustics model. `quail_vf_l` and `quail_vf_s` focus on the main voice |
| `enhancement_level` | 0 to 1 | ai-coustics' own | How strongly it cleans |

Live 3 has two cleaners for the visitor's audio, and either can be on or off. ai-coustics (`audio_enhancement`) runs first, in the agent; Fish's own cleanup (`noise_cancellation`) runs second, on Fish's servers, before Fish listens. Left unset, `noise_cancellation` is the opposite of `audio_enhancement.enabled`, so exactly one cleaner runs; set it to run both or neither:

| `audio_enhancement.enabled` | `noise_cancellation` | ai-coustics | Fish's cleanup |
| --- | --- | --- | --- |
| not set | not set | on | off (the default) |
| not set | `true` | on | on: cleaned twice |
| `false` | not set | off | on |
| `false` | `false` | off | off: raw audio |

| Realtime: `fishaudio/realtime-1-mini` | Values | Default | What it does |
| --- | --- | --- | --- |
| `eagerness` | `low`, `medium`, `high`, `auto` | `auto` | `low` waits longer before answering. The others do the same thing |
| `backchannel_strength` | 0 to 10 | 0 (off) | Listening sounds while the visitor talks |
| `thinking` | true, false | true | Thinks before it answers. Fish advises leaving it on |

The realtime models have no speed, volume or temperature.

More settings for cascaded `tts`:

| Cascaded: `tts` | Values | Default | What it does |
| --- | --- | --- | --- |
| `top_p` | 0.1 to 1 | 0.7 | Like `temperature` |
| `normalize_loudness` | true, false | true | Evens out loudness. S2.1 Pro only |
| `normalize` | true, false | true | Reads out numbers, dates and abbreviations |
| `chunk_length` | 100 to 300 | 100 | Characters Fish collects before it speaks |
| `min_chunk_length` | 0 to 100 | 50 | Fewest characters in a piece |
| `max_new_tokens` | 256 to 4096 | 1024 | Longest audio per piece. Too low cuts sentences short |
| `condition_on_previous_chunks` | true, false | true | Keeps the voice consistent between pieces |
| `early_stop_threshold` | 0 to 1 | 1 | When Fish stops generating a piece early |

### Webhook events

If `webhookUrl` is set (it must be `https://`), LemonSlice POSTs JSON to it for each call:

| Event | When |
| --- | --- |
| `session.usage` | Every 60 seconds |
| `session.ended` | Once, when the session ends |

Each event carries the `session_id` returned when the call started, so you can match it to your user. The app gets the same id from `onConnected`.

**What we POST**

```jsonc
// session.usage
{
  "event": "session.usage",
  "session_id": "0f4c1a9e-5b77-4d21-9d0e-8c3b1f2a6e55",
  "credits_used_total": 12.5,
  "total_billable_duration_sec": 76.4,
  "occurred_at": "2026-10-15T18:03:21.512165+00:00"
}

// session.ended
{
  "event": "session.ended",
  "session_id": "0f4c1a9e-5b77-4d21-9d0e-8c3b1f2a6e55",
  "credits_used_total": 41.75,
  "total_billable_duration_sec": 254.2,
  "full_transcript": [
    { "role": "user",   "text": "Hey, what can you do?",      "occurred_at": "2026-10-15T18:02:05.118431+00:00" },
    { "role": "avatar", "text": "I can walk you through it.", "occurred_at": "2026-10-15T18:02:07.904772+00:00" }
  ]
}
```

**What we expect back**

Any `2xx` acknowledges the event. For `session.usage`, return `{ "terminate": true }` to end the call right away — useful for cutting a visitor off at your own credit limit.

| Event | Timeout | If you don't ack |
| --- | --- | --- |
| `session.usage` | 10s | Failed messages will be skipped |
| `session.ended` | 20s | Will arrive at least once |

No webhooks are sent for Voice only calls yet.

### Errors from the agent

When something goes wrong on a call, the agent sends the reason to everyone in the LiveKit room, as
JSON on the data topic `agent/events`:

```json
{
  "type": "error",
  "code": "invalid_config",
  "message": "agent_overrides.reply_language is 'auto', which Live 3 does not support. Choose one of: en, zh, ja, es, pt, fr, de, ko"
}
```

| `code` | What happened | The call |
| --- | --- | --- |
| `invalid_config` | A setting is missing or not supported, such as Live 3 without a supported `reply_language`, or Realtime 1 Mini on Roleplay. Fix it and start a new call | Ends |
| `avatar_failed` | The avatar could not start, such as a wrong API key | Ends |
| `reply_failed` | The agent could not say a reply or the greeting, such as a `voice_id` that does not exist | Goes on |
| `call_failed` | Speech to text, the LLM or the voice failed, and so did any fallback | Ends |

When the call ends, the room closes about a second after the error. `message` is written for
developers: log it, and show visitors your own text. `LemonSliceCall` does not show or log
these errors.

**If you build your own client, listen for this topic.** Without it, these calls only go silent or
disconnect, with no reason given:

```dart
import 'dart:convert';
import 'package:livekit_client/livekit_client.dart';

room.createListener().on<DataReceivedEvent>((event) {
  if (event.topic != 'agent/events') return;
  final data = jsonDecode(utf8.decode(event.data));
  if (data['type'] == 'error') debugPrint('[lemonslice] ${data['code']}: ${data['message']}');
});
```

The topic carries other messages too, so check `type`.

## 5. Render it

`LemonSliceCall` opens with a pre-call screen. The visitor can choose a voice and video model, then start the session with **Start call**. Hanging up ends the session, returns to that screen, and calls `onEnded`.

The visitor sees the menu names. Code and config use the ids:

| Shown in the menu | In `MODELS` (`call-config.ts`) | In Dart | LemonSlice model |
| --- | --- | --- | --- |
| **FaceTime** | `"standard"` | `LemonSliceVideoModel.standard` | `cwm-1` |
| **FaceTime Lite** | `"lite"` | `LemonSliceVideoModel.lite` | `cwm-1-lite` |
| **Roleplay** (adds on-camera actions) | `"roleplay"` | `LemonSliceVideoModel.roleplay` | `cwm-2` |
| **Voice only** (no avatar video) | `"voice"` | `LemonSliceVideoModel.voice` | `none` |

Put `LemonSliceCall` on a screen of its own, filling the whole screen. Add your own close button on top of it, so the visitor can leave before or after a call. A typical setup:

```dart
import 'package:lemonslice_call/lemonslice.dart';

LemonSliceCall(
  key: ValueKey(character.id),
  startCallUrl: 'https://api.example.com/api/lemonslice/start-call?character=${character.id}',
  headers: () async => {'Authorization': 'Bearer ${await auth.token()}'},
  agentImageUrl: character.imageUrl,
  models: const [
    LemonSliceVideoModelOption(LemonSliceVideoModel.roleplay),
    LemonSliceVideoModelOption(LemonSliceVideoModel.standard),
    LemonSliceVideoModelOption(LemonSliceVideoModel.lite),
  ],
  suggestions: const [
    Suggestion('Hug your pet cat.', chatMessage: 'Hug your pet cat. Snuggle him close.'),
    Suggestion('Show me a dance move.', turns: 5),
  ],
  onStarted: () => setState(() => inCall = true),
  onEnded: () => setState(() => inCall = false),
)
```

`example/lib/call_screen.dart` is a working version of this screen, including the close button.

- **Key it by character,** so switching characters never shows the old call.
- **Hide your close button during a call** (between `onStarted` and `onEnded`). The call's controls use that corner.
- **Don't let a `Scaffold` resize it for the keyboard** (`resizeToAvoidBottomInset: false`), and don't wrap it in a `SafeArea`. It handles both itself.
- **Don't navigate away in `onEnded`.** It also runs when a call fails to start, and the screen then shows why.

| Prop | |
| --- | --- |
| `startCallUrl` | Full URL of your start-call endpoint from step 4. |
| `headers` | Optional. Headers for both routes, such as `Authorization`. Called per request, so it can read a fresh token. |
| `agentImageUrl` | Portrait shown before the video starts. Use the same URL as `agentImageUrl` on the room. |
| `suggestedVoiceId` | Optional. The room's `voiceId`. Names the **Suggested** voice and lets it play a sample. Changes nothing about the call. |
| `models` | Optional. Video models in menu order, first is default; one entry hides the menu. Defaults to `lite` (FaceTime Lite), then `standard` (FaceTime). `LemonSliceVideoModelOption(model, label:, description:)` renames a row or adds a subtitle. `LemonSliceVideoModel.voice` is voice only (sent as model `none`): no avatar video, the image in a circle. No webhooks are sent for voice-only calls yet. |
| `aspectRatio` | Optional. Shape of the avatar video: `LemonSliceAspectRatio.twoByThree` (default), or `.nineBySixteen` to fill more of a phone screen. Works on every video model. At 9:16 the image gets its own chest-up crop, which takes about 20 seconds the first time an image is used. Sent to the agent as `agent_overrides.aspect_ratio`. |
| `suggestions` | Optional. Roleplay only. Pills above the message field; omit for none. `Suggestion(label, chatMessage:, turns:, sticky:, image:, prompt:)`: `chatMessage` is sent in place of the label; `turns` hides the pill after that many visitor messages; `sticky` keeps an action pill after a tap; `image` makes it a scene change ending on that public `https://` image; `prompt` replaces the default scene clip prompt. |
| `avatarVariants` | Optional. Uses [avatar variants](#avatar-variants): the image re-framed for the video model, made once per image and stored. On by default; `false` uses the image as is. |
| `avatarVariantUrl` | Optional. Your avatar-variant route, if it isn't next to `startCallUrl`. |
| `supportsVp9` | Optional. Sent as `supports_vp9`. Off by default. `null` asks the device whether it can decode VP9. iPhones decode VP9 in software, so compare on a real phone before turning it on. |
| `onStarted` | Optional. Called when **Start call** is pressed. |
| `onEnded` | Optional. Called when the call ends, and when it fails to start. |
| `onConnected` | Optional. Called once per call when your start-call route answers, with the LemonSlice session id (`null` if your route drops `session_id`). Use it to match the call to your user. It is the id webhooks carry and the one [Moderation](#moderation) uses to end a call. |
| `onUserTranscript`, `onAgentTranscript` | Optional. Called with each final line of the conversation, for [moderation](#moderation). May be async; an error in one is logged and does not affect the call. |

---

## Making it look the way you want

The look lives in the package. Edit it in your fork, and your app picks it up through the git dependency.

| Edit | |
| --- | --- |
| `lib/ui/theme.dart` | Colors (`LsTheme`), the text size (`lsText`), spacing, fade time, video shape. |
| `lib/ui/` | Layout, buttons, icons, words on screen. |
| `assets/` | Ring and hang-up tones. |
| `lib/core/`, `server/` | Interface files. No edits necessary. |

To see an edit, run the example with the preview: `cd example && flutter run --dart-define=LEMONSLICE_PREVIEW=transcript`.

Two things to keep when editing `ui/`:

- **`handleAudioSessionActivation: false` on the tone players in `sounds.dart`.** Without it the iOS audio session switches off when a tone stops, and the call goes silent both ways on a real phone.
- **`CallControls` after `MessagePanel`.** The panel covers the screen to catch swipes, so anything under it can't be tapped.

## Getting updates

LemonSlice pushes updates to this repo. [`CHANGELOG.md`](CHANGELOG.md) says what changed. An update has three steps.

**1. Bring the update into your fork.** Skip this step if you have no fork.

Once, in your clone of the fork, add this repo as a remote:

```bash
git remote add upstream https://github.com/lemonsliceai/hosted-livekit-flutter.git
```

Then, for each update:

```bash
git pull upstream main
git push
```

`git pull` merges the update with your edits, in your local clone only. `git push` sends the result to your fork on GitHub, which is where your app installs the package from.

**2. Update the package in your app.**

```bash
flutter pub upgrade lemonslice_call
```

If `ref` in your `pubspec.yaml` is a tag or a commit, change it to the new one first.

**3. Update `server/` in your backend.** Copy the folder in again, as in step 2. Or ask a coding agent to bring your copy in line with this repo's `server/`.

## Moderation

`LemonSliceCall` takes two callbacks for real-time moderation of user and agent speech. Each final line reaches one of them once, with the LemonSlice session id:

```dart
LemonSliceCall(
  // ...
  onUserTranscript: (transcript, sessionId) => moderate(transcript, sessionId),
  onAgentTranscript: (transcript, sessionId) => moderate(transcript, sessionId),
)
```

If your moderation service determines that a call needs to be terminated, call the LemonSlice [Control a session](https://lemonslice.com/docs/api-reference/control-session) endpoint from your server with the LemonSlice `session_id` and a `terminate` event:

```bash
curl --request POST \
  --url https://lemonslice.com/api/liveai/sessions/{session_id}/control \
  --header 'Content-Type: application/json' \
  --header 'X-API-Key: <api-key>' \
  --data '{
    "event": "terminate"
  }'
```
