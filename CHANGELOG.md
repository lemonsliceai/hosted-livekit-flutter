# Changelog

What changed for apps that install `lemonslice_call`.

## Unreleased

- `aspectRatio` on `LemonSliceCall`: `LemonSliceAspectRatio.nineBySixteen` for a taller video that fills more of a phone screen. Defaults to 2:3. Sent as `agent_overrides.aspect_ratio`.
- Voice settings next to the voice's model in `agentOverrides.voicePipeline`, such as `speed` and `volume`. See "Voice settings" in the README. In Dart: `CascadedPipeline.ttsSettings` and `RealtimePipeline.settings`.
- Fish Live 3 takes the LLM that writes its replies: `llm: { model }` beside `model`, one of the cascaded LLMs. Default Gemma 4 31B. In Dart: `RealtimePipeline.llm`. Another LLM, or an `llm` on Realtime 1 Mini, gets a 400.
- New realtime model: `fishaudio/realtime-1-mini`. Not on Roleplay: the start-call route answers 400.
- Fish Live 3 needs `agentOverrides.replyLanguage` set to a language it speaks. Without one, the start-call route answers 400.
- The agent sends errors to the room on the data topic `agent/events`. See "Errors from the agent" in the README.
- The example now uses the cascaded pipeline, so Roleplay works; with Realtime 1 Mini it was refused.

## 0.1.0

First version: the `LemonSliceCall` widget, the route handlers in `server/`, and the example app.
