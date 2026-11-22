import assert from "node:assert/strict";
import test from "node:test";
import { createHandler } from "./index.ts";

const question = { question: "Planet terdekat dari Matahari?", options: { A: "Merkurius", B: "Venus", C: "Bumi", D: "Mars" }, correct_key: "A" };
const body = { room_code: "RM-TEST", category: "Sains", difficulty: "mudah", count: 1 };
function setup(options: { auth?: number; claim?: boolean | number; provider?: number; text?: string; env?: Record<string, string> } = {}) {
  const calls: { url: string; init?: RequestInit }[] = [];
  const values: Record<string, string> = { SUPABASE_URL: "https://example.supabase.co", SUPABASE_ANON_KEY: "public-test-key", GEMINI_API_KEY: "provider-test-key", ...options.env };
  const handler = createHandler({ env: (name) => values[name], fetch: (async (url, init) => {
    calls.push({ url: String(url), init });
    if (String(url).includes("/auth/v1/user")) return Response.json({ id: "host-id" }, { status: options.auth ?? 200 });
    if (String(url).includes("/rpc/")) {
      return Response.json(options.claim ?? true, { status: typeof options.claim === "number" ? options.claim : 200 });
    }
    return Response.json({ candidates: [{ content: { parts: [{ text: options.text ?? JSON.stringify([question]) }] } }],
      upstream_private_detail: "never-return-this" }, { status: options.provider ?? 200 });
  }) as typeof fetch });
  return { handler, calls };
}
const request = (data: unknown = body, authenticated = true) => new Request("https://example.supabase.co/functions/v1/quiz-proxy", {
  method: "POST", headers: { "content-type": "application/json", ...(authenticated ? { authorization: "Bearer user-test-token" } : {}) }, body: JSON.stringify(data),
});

test("Missing authentication never contacts the provider", async () => {
  const { handler, calls } = setup();
  assert.equal((await handler(request(body, false))).status, 401); assert.equal(calls.length, 0);
});
test("Invalid Supabase session stops before the claim or provider", async () => {
  const { handler, calls } = setup({ auth: 401 });
  assert.equal((await handler(request())).status, 401); assert.equal(calls.length, 1);
});
test("Non-host is rejected by the host-only RPC", async () => {
  const { handler, calls } = setup({ claim: 403 });
  assert.equal((await handler(request())).status, 403); assert.equal(calls.length, 2);
});
test("A denied quota claim never contacts Gemini", async () => {
  const { handler, calls } = setup({ claim: false });
  assert.equal((await handler(request())).status, 429); assert.equal(calls.length, 2);
});
test("Invalid and oversized inputs are rejected before paid requests", async () => {
  const { handler, calls } = setup();
  for (const count of [0, -1, 6, 1.5]) assert.equal((await handler(request({ ...body, count }))).status, 400);
  assert.equal((await handler(request({ ...body, category: "x".repeat(9000) }))).status, 413);
  assert.equal(calls.length, 0);
});
test("Valid request returns only normalized questions, with the key confined to the upstream header", async () => {
  const { handler, calls } = setup(); const response = await handler(request());
  assert.equal(response.status, 200); assert.deepEqual(await response.json(), { questions: [question] });
  assert.equal(new Headers(calls[2].init?.headers).get("x-goog-api-key"), "provider-test-key");
  assert(!calls[2].url.includes("provider-test-key"));
  assert.equal(response.headers.get("cache-control"), "no-store");
});
test("Provider errors do not expose the provider body or key", async () => {
  const { handler } = setup({ provider: 403 }); const response = await handler(request());
  assert.equal(response.status, 502); const text = await response.text();
  assert(!text.includes("provider-test-key")); assert(!text.includes("never-return-this"));
});
test("Malformed AI JSON and invalid answer keys are rejected", async () => {
  for (const text of ["invalid", JSON.stringify([{ ...question, correct_key: "Z" }]), "[]"]) {
    const { handler } = setup({ text }); assert.equal((await handler(request())).status, 502);
  }
});
test("CORS preflight needs no session; non-allowed browser origins are rejected", async () => {
  const { handler, calls } = setup({ env: { ALLOWED_ORIGINS: "https://game.example" } });
  const response = await handler(new Request("https://example.supabase.co/functions/v1/quiz-proxy", { method: "OPTIONS", headers: { origin: "https://game.example" } }));
  assert.equal(response.status, 204); assert.equal(response.headers.get("access-control-allow-origin"), "https://game.example");
  const denied = await handler(new Request("https://example.supabase.co/functions/v1/quiz-proxy", { method: "OPTIONS", headers: { origin: "https://other.example" } }));
  assert.equal(denied.status, 403); assert.equal(calls.length, 0);
});
