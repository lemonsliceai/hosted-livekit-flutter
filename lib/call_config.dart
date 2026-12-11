import 'lemonslice/lemonslice.dart';

// Update this file to customize the call, as `call-config.ts` does in the web example.
// Her voice and personality are set on your backend (`room()` in `server/`), never in the app.

/// Where your backend lives. It serves the two routes from `server/`.
/// The simulator can reach your Mac on localhost. A real phone needs your Mac's LAN address or a deployed URL:
///
///   flutter run --dart-define=LEMONSLICE_URL=http://192.168.1.20:4001
const _backendUrl = String.fromEnvironment('LEMONSLICE_URL', defaultValue: 'http://localhost:4001');

const startCallUrl = '$_backendUrl/api/lemonslice/start-call';

/// Public PNG/JPG of the character, used as the reference image for the video.
const agentImageUrl =
    'https://6ammc3n5zzf5ljnz.public.blob.vercel-storage.com/inf2-image-uploads/image-GWtrBABzAKQUQW1END8bNe8ohJwkvQ.png';

/// Video models in menu order. The first is selected by default.
const List<LemonSliceVideoModelOption> models = [
  LemonSliceVideoModelOption(LemonSliceVideoModel.roleplay),
  LemonSliceVideoModelOption(LemonSliceVideoModel.premium),
  LemonSliceVideoModelOption(LemonSliceVideoModel.standard),
  // Voice only: no avatar video, her image in a circle.
  LemonSliceVideoModelOption(LemonSliceVideoModel.voice),
];

/// Roleplay only. Pills on the video. Empty shows none. Each is sent as the visitor's line.
/// `turns` hides it after that many visitor messages (omit to keep it for the call). `image`
/// makes it a scene change. See "Suggestion pills" in `lib/lemonslice/README.md`.
const List<Suggestion> suggestions = [
  Suggestion('Hug your pet cat.'),
  Suggestion('Show me a dance move.'),
  Suggestion('Give me a rose please.'),
];

/// Debug: the Debug pill on the start screen, to pick the voice pipeline (cascaded or realtime),
/// each model, the reply language and the transcript translation. Turn it on with
///
///   flutter run --dart-define=LEMONSLICE_VOICE_PIPELINE_PICKER=1
///
/// The backend must accept the pick too: `allowVoicePipelinePick: true` on `createRoomHandler`.
/// Without it the pick is ignored and the room's own pipeline is used.
const voicePipelinePicker = String.fromEnvironment('LEMONSLICE_VOICE_PIPELINE_PICKER') == '1';

/// The voice pipeline the Debug menu starts on. Keep it the same as your backend's room
/// `voicePipeline`, so an untouched menu sends what the room would use.
const VoicePipeline voicePipeline = CascadedPipeline(
  // Speech to text, then LLM, then text to speech.
  stt: 'assemblyai/assemblyai-stt-3-7-realtime-agent', // or 'deepgram/flux-general-multi'
  llm: 'google/gemma-4-31b-it', // or 'qwen/qwen3.6-flash', 'qwen/qwen3.8-flash' (through OpenRouter)
  tts: 'fishaudio/drama-3', // or 'fishaudio/s2.1-pro'
);
// Or speech to speech (not with Roleplay, which needs cascaded):
// const VoicePipeline voicePipeline = RealtimePipeline(model: 'fishaudio/live-3');

/// The language she replies in. 'auto': whatever language the visitor speaks. A language tag
/// such as 'ja' makes her always reply in it. The Debug menu starts on this.
const replyLanguage = 'auto';

/// Translate her transcript into this language. 'off' leaves it untranslated. The Debug menu
/// starts on this. Any BCP 47 tag works; the menu offers
/// 'ja', 'en', 'zh-Hans', 'zh-Hant', 'ko', 'es', 'pt', 'id', 'vi', 'th', 'ru', 'my', 'fil'.
const translateTo = 'off';
