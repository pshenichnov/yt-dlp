const assert = require("node:assert/strict");
const { webcrypto } = require("node:crypto");
const { readFileSync } = require("node:fs");
const { resolve } = require("node:path");
const test = require("node:test");
const { runInNewContext } = require("node:vm");

const app = readFileSync(resolve(__dirname,
  "../../src/Api/YouTubeProcessing.Api/wwwroot/app.js"), "utf8");

test("the video form and channel cards submit when randomUUID is unavailable", async () => {
  const elements = new Map();
  const requests = [];
  const context = {
    document: {
      querySelector(selector) {
        const element = {
          style: {},
          querySelector: () => ({}),
          addEventListener(event, listener) { this[event] = listener; }
        };
        elements.set(selector, element);
        return element;
      }
    },
    sessionStorage: { getItem: () => null, setItem() {} },
    window: { location: { search: "" }, addEventListener() {} },
    URLSearchParams,
    Headers,
    crypto: { getRandomValues: webcrypto.getRandomValues.bind(webcrypto) },
    async fetch(url, options) {
      requests.push({ url, ...options });
      return { ok: false, json: async () => ({ detail: "Fixture stops after submission." }) };
    }
  };
  runInNewContext(app, context, { filename: "app.js" });

  elements.get("#video").value = "example0001";
  elements.get("#api-key").value = "test-key";
  await elements.get("#analysis-form").submit({ preventDefault() {} });
  await context.processCatalogVideo({ video: { videoId: "example0002" } }, {}, {}, {}, "test-key");

  assert.equal(requests.length, 2);
  const keys = requests.map((request, index) => {
    assert.equal(request.url, "/api/v1/video-analyses");
    assert.equal(request.method, "POST");
    assert.equal(request.headers.get("X-Api-Key"), "test-key");
    assert.deepEqual(JSON.parse(request.body), {
      video: `example000${index + 1}`,
      preferredLanguage: "en",
      scenarios: ["summary"]
    });
    const key = request.headers.get("Idempotency-Key");
    assert.match(key, /^[0-9a-f]{32}$/);
    return key;
  });
  assert.notEqual(...keys);
});
