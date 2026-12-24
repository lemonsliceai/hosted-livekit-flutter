# Changelog

What changed for apps that install `lemonslice_call`.

## Unreleased

- `agentOverrides.userSpokenLanguage`: the language the visitor speaks, so the speech to text knows what to expect. Cascaded pipelines only. Set it per user, only when you know it: a wrong one can lose what they say. Left out, the language is detected, as before. It also works with an older copy of `server/`.
- New speech-to-text model for cascaded pipelines: `fishaudio/transcribe-stream-2`. It is also what AssemblyAI falls back to, instead of Deepgram Flux. **To pick it as `stt` you must update your copy of `server/`**, not just `call-config.ts`: an older copy answers 400.
- `agentOverrides.agentIdlePrompt`: how the avatar looks while it is quiet and listening, sent as `agent_idle_prompt` (the sessions API name). The example sets "a person listening, looking directly at the camera".
- Fish Live 3 cleans the visitor's audio with ai-coustics by default, and Fish's own `noise_cancellation` defaults to off while it does (`true` runs both). Tune it with `audio_enhancement: { enabled, model, enhancement_level }` beside `model`; `enabled: false` goes back to Fish's cleanup. See "Voice settings" in the README.
- `aspectRatio` on `LemonSliceCall`: `LemonSliceAspectRatio.nineBySixteen` for a taller video that fills more of a phone screen. Defaults to 2:3. Sent as `agent_overrides.aspect_ratio`.
- Voice settings next to the voice's model in `agentOverrides.voicePipeline`, such as `speed` and `volume`. See "Voice settings" in the README. In Dart: `CascadedPipeline.ttsSettings` and `RealtimePipeline.settings`.
- Fish Live 3 takes the LLM that writes its replies: `llm: { model }` beside `model`, one of the cascaded LLMs. Default Gemma 4 31B. In Dart: `RealtimePipeline.llm`. Another LLM, or an `llm` on Realtime 1 Mini, gets a 400.
- New realtime model: `fishaudio/realtime-1-mini`. Not on Roleplay: the start-call route answers 400.
- Fish Live 3 needs `agentOverrides.replyLanguage` set to a language it speaks. Without one, the start-call route answers 400.
- `agentOverrides.metaprompt` and `greetingPrompt`: turn off our meta prompt, and set how the agent opens the call.
- `agentOverrides.checkInAfterSeconds` and `checkInPrompt`: the agent checks in ("are you still there?") when the visitor goes quiet. Off by default. They also work with an older copy of `server/`.
- `agentOverrides.fillerWords: false` tells the agent not to say "um" and "uh". Cascaded pipelines only. It also works with an older copy of `server/`.
- The agent sends errors to the room on the data topic `agent/events`. See "Errors from the agent" in the README.
- The example now uses Fish Live 3 with Qwen 3.8 Flash writing the replies, in English (Live 3 needs a reply language). Roleplay works on it; with Realtime 1 Mini it was refused.

## 0.1.0

First version: the `LemonSliceCall` widget, the route handlers in `server/`, and the example app.
