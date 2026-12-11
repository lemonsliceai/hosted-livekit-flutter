// The example backend: `../server/` served by a small Node server, like the web example's
// API routes. Your own backend replaces this file; `../server/` is the part you copy.
//
//   cd backend && npm install && npm run dev
//
// Settings: the key in `.env` (copy `.env.example`), everything else in `call-config.ts`.

import { createServer } from "node:http";
import { createAvatarVariantHandler, createRoomHandler } from "../server/index";
import {
  AGENT_IMAGE_URL,
  AGENT_OVERRIDES,
  CHARACTER_PROMPT,
  MODELS,
  REPLY_LANGUAGE,
  SUGGESTIONS,
  TRANSLATE_TO,
  VOICE_ID,
  VOICE_PIPELINE,
} from "./call-config";

const apiKey = process.env.LEMONSLICE_API_KEY ?? "";
const lemonSliceUrl = process.env.LEMONSLICE_API_URL || "https://lemonslice.com/api/liveai/rooms";
const port = Number(process.env.PORT || 4001);
const voicePipelinePicker = process.env.VOICE_PIPELINE_PICKER === "1";

const routes: Record<string, (request: Request) => Promise<Response>> = {
  // The app's part of call-config.ts: what the web example's page imports from it. Example
  // only; in your app these come from wherever your characters live.
  "/api/call-config": async () =>
    Response.json({
      agentImageUrl: AGENT_IMAGE_URL,
      models: MODELS,
      suggestions: SUGGESTIONS,
      voicePipelinePicker,
      voicePipeline: VOICE_PIPELINE,
      translateTo: TRANSLATE_TO,
      replyLanguage: REPLY_LANGUAGE,
    }),
  "/api/lemonslice/start-call": createRoomHandler({
    apiKey,
    lemonSliceUrl,
    room: {
      prompt: CHARACTER_PROMPT,
      voiceId: VOICE_ID,
      agentImageUrl: AGENT_IMAGE_URL,
      agentOverrides: AGENT_OVERRIDES,
      voicePipeline: VOICE_PIPELINE,
      subtitles: { translateTo: TRANSLATE_TO },
      replyLanguage: REPLY_LANGUAGE,
    },
    webhookUrl: process.env.WEBHOOK_URL,
    livekitAgentNameOverride: process.env.LEMONSLICE_LIVEKIT_AGENT_NAME,
    // Debug: accept the app's voice pipeline pick (its Debug menu).
    allowVoicePipelinePick: voicePipelinePicker,
    // Check your own user session here before letting a visitor start a call:
    // authorize: async (request) => { if (!(await getUser(request))) return new Response(null, { status: 401 }); },
  }),
  "/api/lemonslice/avatar-variant": createAvatarVariantHandler({
    apiKey,
    lemonSliceUrl,
    avatarVariantUrl: process.env.LEMONSLICE_AVATAR_VARIANT_URL,
  }),
};

createServer(async (req, res) => {
  const url = new URL(req.url ?? "/", `http://${req.headers.host ?? "localhost"}`);
  const handler = routes[url.pathname];
  if (!handler) {
    res.writeHead(404).end();
    return;
  }
  const chunks: Buffer[] = [];
  for await (const chunk of req) chunks.push(chunk as Buffer);
  const headers = new Headers();
  for (const [name, value] of Object.entries(req.headers)) {
    if (typeof value === "string") headers.set(name, value);
    else if (Array.isArray(value)) for (const item of value) headers.append(name, item);
  }
  const hasBody = req.method !== "GET" && req.method !== "HEAD";
  const response = await handler(
    new Request(url, { method: req.method, headers, body: hasBody ? Buffer.concat(chunks) : undefined }),
  ).catch((error: unknown) => {
    console.error(error);
    return Response.json({ error: "Server error" }, { status: 500 });
  });
  console.log(`${req.method} ${url.pathname} ${response.status}`);
  res.writeHead(response.status, Object.fromEntries(response.headers));
  res.end(Buffer.from(await response.arrayBuffer()));
}).listen(port, () => {
  console.log(`LemonSlice backend on http://localhost:${port}`);
  if (!apiKey) console.warn("LEMONSLICE_API_KEY is not set: copy .env.example to .env and fill it in.");
});
