import assert from "node:assert/strict";
import test from "node:test";
import { createHandler } from "./index.ts";

const question = { question: "Planet terdekat dari Matahari?", options: { A: "Merkurius", B: "Venus", C: "Bumi", D: "Mars" }, correct_key: "A" };
const body = { room_code: "RM-TEST", category: "Sains", difficulty: "mudah", count: 1 };
function setup(options: { auth?: number; claim?: boolean | number; provider?: number; text?: string; env?: Record<string, string>; providerResponses?: (Response | Error)[]; now?: () => number } = {}) {
  const calls: { url: string; init?: RequestInit }[] = [];
  const values: Record<string, string> = { SUPABASE_URL: "https://example.supabase.co", SUPABASE_ANON_KEY: "public-test-key", GEMINI_API_KEY: "provider-test-key", ...options.env };
  const providerResponses = [...(options.providerResponses ?? [])];
  const handler = createHandler({ now: options.now, env: (name) => values[name], fetch: (async (url, init) => {
    calls.push({ url: String(url), init });
    if (String(url).includes("/auth/v1/user")) return Response.json({ id: "host-id" }, { status: options.auth ?? 200 });
    if (String(url).includes("/rpc/")) {
      return Response.json(options.claim ?? true, { status: typeof options.claim === "number" ? options.claim : 200 });
    }
    const queued = providerResponses.shift();
    if (queued instanceof Error) throw queued;
    if (queued) return queued;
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

const pool = { GEMINI_API_KEYS: JSON.stringify(["test-key-one", "test-key-two", "test-key-three"]) };
const providerCalls = (calls: { url: string; init?: RequestInit }[]) => calls.filter((call) => call.url.includes("generativelanguage.googleapis.com"));
const keyOf = (call: { init?: RequestInit }) => new Headers(call.init?.headers).get("x-goog-api-key");

test("Multi-key JSON takes precedence over the legacy single key and rotates across requests", async () => {
  const { handler, calls } = setup({ env: pool });
  for (let i = 0; i < 4; i++) assert.equal((await handler(request())).status, 200);
  assert.deepEqual(providerCalls(calls).map(keyOf), ["test-key-one", "test-key-two", "test-key-three", "test-key-one"]);
});
test("Invalid multi-key configuration fails closed without using the old single key", async () => {
  for (const value of ["", "not-json", "{}", "[]", '[" "]', '[1]', '["key with spaces"]', '["line\\nbreak"]', JSON.stringify(Array(51).fill("key"))]) {
    const { handler, calls } = setup({ env: { GEMINI_API_KEYS: value } });
    assert.equal((await handler(request())).status, 503, value);
    assert.equal(calls.length, 0);
  }
});
test("Keys are trimmed and deduplicated, and never attempted twice per request", async () => {
  const { handler, calls } = setup({ env: { GEMINI_API_KEYS: '[" test-key-one ","test-key-one","test-key-two"]' }, provider: 429 });
  assert.equal((await handler(request())).status, 502);
  assert.deepEqual(providerCalls(calls).map(keyOf), ["test-key-one", "test-key-two"]);
  assert.equal(calls.filter((call) => call.url.includes("/rpc/")).length, 1);
});
test("Host and quota checks still stop every key in the pool", async () => {
  for (const option of [{ auth: 401 }, { claim: 403 }, { claim: false }]) {
    const { handler, calls } = setup({ ...option, env: pool });
    assert.notEqual((await handler(request())).status, 200);
    assert.equal(providerCalls(calls).length, 0);
  }
});
test("Authorization, quota, and transient provider failures move to the next key", async () => {
  for (const status of [401, 403, 429, 500, 503]) {
    const { handler, calls } = setup({ env: pool, providerResponses: [Response.json({ private: "do-not-expose" }, { status })] });
    const response = await handler(request());
    assert.equal(response.status, 200);
    assert.deepEqual(providerCalls(calls).map(keyOf), ["test-key-one", "test-key-two"]);
    const text = await response.text();
    for (const value of ["test-key-one", "test-key-two", "do-not-expose"]) assert(!text.includes(value));
  }
});
test("Google API_KEY_INVALID and API_KEY_EXPIRED 400 errors use the next key", async () => {
  for (const reason of ["API_KEY_INVALID", "API_KEY_EXPIRED"]) {
    const { handler, calls } = setup({ env: pool, providerResponses: [Response.json({ error: { details: [{ reason }] } }, { status: 400 })] });
    assert.equal((await handler(request())).status, 200);
    assert.equal(providerCalls(calls).length, 2);
  }
});
test("Unrelated invalid requests and missing models do not spend attempts on every key", async () => {
  for (const status of [400, 404, 422]) {
    const { handler, calls } = setup({ env: pool, provider: status });
    assert.equal((await handler(request())).status, 502);
    assert.equal(providerCalls(calls).length, 1);
  }
});
test("Network failures and timeouts use the next key without leaking error details", async () => {
  for (const error of [new Error("test-key-one private network error"), new DOMException("private timeout", "TimeoutError")]) {
    const { handler, calls } = setup({ env: pool, providerResponses: [error] });
    const response = await handler(request());
    assert.equal(response.status, 200);
    assert.equal(providerCalls(calls).length, 2);
    assert(!(await response.text()).includes("private"));
  }
});
test("A successful response with malformed JSON or questions does not retry paid generation", async () => {
  for (const response of [new Response("not json", { status: 200 }), Response.json({ candidates: [{ content: { parts: [{ text: "[]" }] } }] })]) {
    const { handler, calls } = setup({ env: pool, providerResponses: [response] });
    assert.equal((await handler(request())).status, 502);
    assert.equal(providerCalls(calls).length, 1);
  }
});
test("Exhausted keys return a generic error and only one database claim", async () => {
  const { handler, calls } = setup({ env: pool, provider: 503 });
  const response = await handler(request());
  assert.equal(response.status, 502);
  assert.equal(providerCalls(calls).length, 3);
  assert.equal(calls.filter((call) => call.url.includes("/rpc/")).length, 1);
  assert(!(await response.text()).includes("test-key"));
});
test("All retries share a 45-second budget instead of multiplying timeout by key count", async () => {
  let clock = 0;
  const { handler, calls } = setup({ env: pool, provider: 503, now: () => { const current = clock; clock += 23000; return current; } });
  assert.equal((await handler(request())).status, 502);
  assert.equal(providerCalls(calls).length, 1);
});

test("A 13-key pool can reach the final key after twelve quick failures", async () => {
  const keys = Array.from({ length: 13 }, (_, i) => `test-pool-key-${i + 1}`);
  const { handler, calls } = setup({ env: { GEMINI_API_KEYS: JSON.stringify(keys) },
    providerResponses: Array.from({ length: 12 }, () => Response.json({}, { status: 403 })) });
  assert.equal((await handler(request())).status, 200);
  assert.deepEqual(providerCalls(calls).map(keyOf), keys);
});
