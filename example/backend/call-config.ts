import type { AgentOverrides } from "../../server/index";

// Update this file to customize the session (including agent image, dialogue prompt, etc).
// The backend uses all of it; the app loads its part (image, models, pills)
// from GET /api/call-config, so this is the only config.

// Public PNG/JPG of the character, used as the reference image for the video.
export const AGENT_IMAGE_URL =
  "https://6ammc3n5zzf5ljnz.public.blob.vercel-storage.com/inf2-image-uploads/image-GWtrBABzAKQUQW1END8bNe8ohJwkvQ.png";

// Shape of the avatar video: "2x3", or "9x16" to fill more of a phone screen.
export const ASPECT_RATIO: "2x3" | "9x16" = "9x16";

// Fish Audio voice id.
export const VOICE_ID = "0984f8581bbb4e5e980a990abb865874";

// Character description for the avatar.
// On Roleplay calls, the director infers the character's name, pronouns, scene, and look
// from the first 800 characters, so state them up front.
// A meta_prompt is added to the CHARACTER_PROMPT to turn it into a Facetime conversation
// (style, length, etc).
export const CHARACTER_PROMPT =
  "You are June, a small-town baker who moved to the city after calling off your wedding. " +
  "You’re warm, quietly stubborn. Remember little details, tell embarrassing stories about " +
  "yourself, and occasionally surprise the user with blunt advice.";

// Settings for the agent. Every field is forwarded to it.
export const AGENT_OVERRIDES: AgentOverrides = {
  // ── 1. Prompt: what the agent says (applies to every voice pipeline) ──
  // false leaves out the meta_prompt_prefix (style, length, etc), so only your CHARACTER_PROMPT applies.
  metaprompt: true,
  // How the agent opens the call. Empty uses "Greet them briefly, in character."
  // Send a different one per call for more variety, e.g. "Open mid-thought, about your day."
  greetingPrompt: "",
  // The agent checks in (e.g. "are you still there?") after this many seconds of silence, once per silence.
  // 5 to 55, or 0 for OFF. Another value ends the call with an `invalid_config` error.
  checkInAfterSeconds: 15,
  // How the agent checks in, Empty uses "Check in with one short, natural line, in character." 
  checkInPrompt: "",
  // How the avatar looks while it is quiet and listening. Empty uses "a person talking".
  // Ignored when actionEngine is on.
  agentIdlePrompt: "a person listening, looking directly at the camera",

  // ── 2. Voice: how the agent listens and speaks ──
  // Use one of the three pipelines below and leave the others commented out. Each has its own
  // settings; the values shown are the defaults. See "Voice settings" in the README for all of
  // them. A bad value ends the call with an `invalid_config` error, which the app does not show.

  // Realtime (speech to speech) with Live 3. Requires a replyLanguage below.
  voicePipeline: {
    type: "realtime",
    model: "fishaudio/live-3",
    llm: { model: "qwen/qwen3.8-flash" }, // "google/gemma-4-31b-it" (default),  "qwen/qwen3.6-flash", "qwen/qwen3.8-flash"
    own_speech: "natural", // "quiet" turns off the agent's "mm"s and breaths between replies
    answer_asides: false, // true also answers user/background speech that was not meant for the agent

    // 1. ai-coustics noise cancellation / voice isolation
    audio_enhancement: { // ai-coustics cleans the visitor's audio before Live 3 hears it
      enabled: true, // true | false
      model: "quail_vf_l", // or "quail_vf_s", "quail_l", "rook_s"
      // enhancement_level: 0.8, // optional, 0 to 1. Higher = more background noise removed. If omitted, ai-coustics picks the level
    },

    // 2. Fish Audio's built-in noise cancellation
    noise_cancellation: false, // Fish's own noise cleanup. Defaults to off with audio_enhancement on; true runs both
  },

  // Cascaded (speech to text, then LLM, then text to speech):
  // voicePipeline: {
  //   type: "cascaded",
  //   stt: { model: "assemblyai/assemblyai-stt-3-7-realtime-agent" }, // or "deepgram/flux-general-multi"
  //   // or "fishaudio/transcribe-stream-2". To use this one you MUST also update your copy of the
  //   // server/ folder, not just this file: an older copy refuses the call (400).
  //   llm: { model: "google/gemma-4-31b-it" }, // or "qwen/qwen3.6-flash", "qwen/qwen3.8-flash"
  //   tts: {
  //     model: "fishaudio/drama-3", // or "fishaudio/s3-pro", "fishaudio/s2.1-pro"
  //     speed: 1, // 0.5 to 2
  //     volume: 0, // -20 to 20, in decibels
  //     temperature: 0.7, // 0 to 1. Higher is more varied, lower is steadier
  //   },
  // },

  // Realtime with Realtime 1 Mini. English. Roleplay calls are refused (400), so take
  // "roleplay" out of MODELS below:
  // voicePipeline: {
  //   type: "realtime",
  //   model: "fishaudio/realtime-1-mini",
  //   eagerness: "auto", // "low" waits longer before answering
  //   backchannel_strength: 0, // 0 (off) to 10: listening sounds while the visitor talks
  // },

  // Cascaded only: false tells the agent not to say "um" and "uh". No effect on realtime.
  fillerWords: true,

  // ── 3. Language ──
  // Cascaded only. The language this visitor speaks, such as "zh", "ko" or "en". It tells the speech
  // to text what to expect. Set it per user, and only when you know it: a wrong one can lose what they
  // say. Empty or "auto" detects the language. No effect on replyLanguage.
  userSpokenLanguage: "",
  // "auto": the agent replies in whatever language the visitor speaks. A language tag forces it
  // to always reply in that language, whatever the visitor says. Live 3 has no auto and needs one of:
  // "en", "zh", "ja", "es", "pt", "fr", "de", "ko". Without one the call is refused (400).
  replyLanguage: "en",
  // Translate the agent's transcript and action captions into this language. Empty leaves them
  // untranslated. Any BCP 47 tag works here, for example:
  // "ja", "en", "zh-Hans", "zh-Hant", "ko", "es", "pt", "id", "vi", "th", "ru", "my", "fil"
  // subtitlesTranslateTo: "",
  subtitlesTranslateTo: "ja",

  // ── 4. Actions ──
  // The action engine plays passive actions in the background. Off by default; true turns it on
  // for every model. Roleplay's own actions are on either way.
  // actionEngine: true,

  // Roleplay only. Customize backend prompts. Empty keeps the backend's defaults.
  // Each is capped at 40,000 characters.
  // Used to detect if a user is requesting an action. Yes/no question scored against each
  // user line.
  actionDetectorPrompt: "",
  // Director system prompt. This is the system-prompt for the LLM that describes the action based on the user's input.
  // The description it generates is cut at 800 characters.
  directorPrompt: "",
  // Appended to every action description. Used to provide consistent guidance across all actions.
  // Cut at 800 characters. Description + suffix is cut at 1,600.
  actionDescriptionSuffix: "",
};

// Video model menu, in order; the first is selected by default. "standard" is FaceTime and
// "lite" is FaceTime Lite. Roleplay has to be listed to be offered. For a subtitle, use
// { model: "roleplay", description: "..." } instead.
// "voice" is voice only: no avatar video, the image in a circle.
export const MODELS: (string | { model: string; label?: string; description?: string })[] = [
  "standard",
  "lite",
  "voice",
  "roleplay",
];

// Roleplay only. Suggestions for actions. Empty shows none.
// { label, chatMessage?, turns?, sticky?, image?, roleplayPrompt? }: `label` is on the pill and
// is sent as a chat message unless `chatMessage` is set. Then, `chatMessage` is sent instead.
// `turns` hides the pill after that many visitor messages (omit to keep it for the call).
// `sticky` keeps an action pill after a tap so it can be tapped again (by default it leaves).
// `image` makes it a scene change: the action ends on that public https image, which stays as
// the agent's reference. `roleplayPrompt` replaces the default scene clip prompt (scene pills only).
export const SUGGESTIONS = [
  { label: "Hug your pet cat.", chatMessage: "Hug your pet cat. Snuggle him close to your chest, and give him a kiss on the head." },
  { label: "Show me a dance move.", chatMessage: "Show me a dance move. Give me something playful with a twirl." },
  { label: "Give me a rose please.", chatMessage: "Give me a rose please. I will take the rose from your hand." },
];
