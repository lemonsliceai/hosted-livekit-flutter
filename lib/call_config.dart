import 'lemonslice/lemonslice.dart';

// What the call screen shows. The agent itself (prompt, voice, voice pipeline, languages) is set on the
// backend, in `backend/call-config.ts`.

/// Where your backend lives. The simulator reaches your Mac on localhost; a real phone needs your Mac's
/// network address or a deployed URL:
///
///   flutter run --dart-define=LEMONSLICE_URL=http://192.168.1.20:4001
const backendUrl = String.fromEnvironment('LEMONSLICE_URL', defaultValue: 'http://localhost:4001');

const startCallUrl = '$backendUrl/api/lemonslice/start-call';

/// Public PNG/JPG of the character. Keep it the same as AGENT_IMAGE_URL in `backend/call-config.ts`.
const agentImageUrl =
    'https://6ammc3n5zzf5ljnz.public.blob.vercel-storage.com/inf2-image-uploads/image-GWtrBABzAKQUQW1END8bNe8ohJwkvQ.png';

/// The video model menu, in order; the first is selected. Roleplay has to be listed to be offered.
/// `LemonSliceVideoModel.voice` is voice only: no avatar video, the image in a circle.
/// For a subtitle: `LemonSliceVideoModelOption(LemonSliceVideoModel.roleplay, description: '...')`.
const models = [
  LemonSliceVideoModelOption(LemonSliceVideoModel.premium),
  LemonSliceVideoModelOption(LemonSliceVideoModel.standard),
  LemonSliceVideoModelOption(LemonSliceVideoModel.voice),
  LemonSliceVideoModelOption(LemonSliceVideoModel.roleplay),
];

/// Roleplay only. The action pills on the video; empty shows none.
/// `label` is on the pill and is sent as a chat message unless `chatMessage` is set.
/// `turns` hides the pill after that many visitor messages. `sticky` keeps an action pill after a tap.
/// `image` makes it a scene change ending on that public https image. `prompt` replaces the default
/// scene clip prompt (scene pills only).
const suggestions = [
  Suggestion(
    'Hug your pet cat.',
    chatMessage: 'Hug your pet cat. Snuggle him close to your chest, and give him a kiss on the head.',
  ),
  Suggestion(
    'Show me a dance move.',
    chatMessage: 'Show me a dance move. Give me something playful with a twirl.',
  ),
  Suggestion(
    'Give me a rose please.',
    chatMessage: 'Give me a rose please. I will take the rose from your hand.',
  ),
];
