import assert from "node:assert/strict";
import fs from "node:fs";
import vm from "node:vm";

const root = new URL("../..", import.meta.url);
const macParserURL = new URL("QuickLookExtension/Resources/vap-config-parser.js", root);
const windowsParserURL = new URL("WindowsPreviewHandler/web/vap-config-parser.js", root);

assert.deepEqual(fs.readFileSync(macParserURL), fs.readFileSync(windowsParserURL));
vm.runInThisContext(fs.readFileSync(macParserURL, "utf8"), { filename: macParserURL.pathname });

const parser = globalThis.BandianVAPConfig;
assert.ok(parser);

const config = {
  info: {
    v: 2,
    f: 30,
    w: 100,
    h: 200,
    videoW: 200,
    videoH: 200,
    fps: 25,
    aFrame: [100, 0, 100, 200],
    rgbFrame: [0, 0, 100, 200]
  },
  src: [{ srcId: "title", srcType: "txt", srcTag: "[title]" }],
  frame: []
};

function uint32(value) {
  const bytes = Buffer.alloc(4);
  bytes.writeUInt32BE(value);
  return bytes;
}

function uint64(value) {
  const bytes = Buffer.alloc(8);
  bytes.writeBigUInt64BE(BigInt(value));
  return bytes;
}

function box(type, payload, mode = "normal") {
  if (mode === "extended") {
    return Buffer.concat([uint32(1), Buffer.from(type), uint64(payload.length + 16), payload]);
  }
  if (mode === "to-end") {
    return Buffer.concat([uint32(0), Buffer.from(type), payload]);
  }
  return Buffer.concat([uint32(payload.length + 8), Buffer.from(type), payload]);
}

const json = Buffer.from(JSON.stringify(config));
const direct = box("vapc", json);
assert.equal(parser.extractConfiguration(direct).info.fps, 25);

const fullBoxVapc = box("vapc", Buffer.concat([Buffer.alloc(4), json]), "extended");
const nested = box("moov", fullBoxVapc);
assert.equal(parser.extractConfiguration(nested).info.w, 100);

const toEnd = box("vapc", json, "to-end");
assert.equal(parser.extractConfiguration(toEnd).info.h, 200);
assert.deepEqual(parser.makeResourceOptions(config), { title: "title" });

assert.throws(
  () => parser.extractConfiguration(Buffer.concat([uint32(64), Buffer.from("vapc"), json.subarray(0, 3)])),
  /exceeds its parent bounds/
);
assert.throws(
  () => parser.extractConfiguration(box("free", Buffer.alloc(0))),
  (error) => error.code === "VAP_CONFIG_NOT_FOUND"
);
assert.throws(() => parser.extractConfiguration(box("vapc", Buffer.from("not-json"))), /JSON was not found/);

const samplePath = process.argv[2];
if (samplePath) {
  const sample = fs.readFileSync(samplePath);
  const sampleConfig = parser.extractConfiguration(sample);
  assert.ok(sampleConfig.info.w > 0 && sampleConfig.info.h > 0);
}

console.log("PASS: VAP MP4 parser");
