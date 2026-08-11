(function(root) {
  "use strict";

  const CONTAINER_BOXES = new Map([
    ["moov", 0],
    ["trak", 0],
    ["mdia", 0],
    ["minf", 0],
    ["stbl", 0],
    ["edts", 0],
    ["udta", 0],
    ["meta", 4],
    ["ilst", 0],
    ["dinf", 0],
    ["mvex", 0],
    ["moof", 0],
    ["traf", 0]
  ]);
  const MAX_DEPTH = 16;
  const UINT32_RANGE = 0x100000000;

  function asBytes(input) {
    if (input instanceof Uint8Array) {
      return input;
    }
    if (input instanceof ArrayBuffer) {
      return new Uint8Array(input);
    }
    if (ArrayBuffer.isView(input)) {
      return new Uint8Array(input.buffer, input.byteOffset, input.byteLength);
    }
    throw new TypeError("VAP MP4 data must be an ArrayBuffer or Uint8Array");
  }

  function readType(bytes, offset) {
    return String.fromCharCode(
      bytes[offset],
      bytes[offset + 1],
      bytes[offset + 2],
      bytes[offset + 3]
    );
  }

  function readExtendedSize(view, offset) {
    const high = view.getUint32(offset, false);
    const low = view.getUint32(offset + 4, false);
    const value = high * UINT32_RANGE + low;
    if (!Number.isSafeInteger(value)) {
      throw new Error("VAP MP4 box size exceeds JavaScript's safe integer range");
    }
    return value;
  }

  function validateConfiguration(config) {
    if (!config || typeof config !== "object" || Array.isArray(config)) {
      throw new Error("VAP configuration root must be an object");
    }

    const info = config.info;
    if (!info || typeof info !== "object" || Array.isArray(info)) {
      throw new Error("VAP configuration is missing info metadata");
    }

    for (const key of ["w", "h", "videoW", "videoH", "fps"]) {
      if (!Number.isFinite(Number(info[key])) || Number(info[key]) <= 0) {
        throw new Error(`VAP configuration has an invalid info.${key}`);
      }
    }

    if (!Number.isFinite(Number(info.f)) || Number(info.f) < 0) {
      throw new Error("VAP configuration has an invalid info.f");
    }

    for (const key of ["aFrame", "rgbFrame"]) {
      const rect = info[key];
      if (!Array.isArray(rect) || rect.length < 4 || !rect.slice(0, 4).every(Number.isFinite)) {
        throw new Error(`VAP configuration has an invalid info.${key}`);
      }
    }

    if (!Array.isArray(config.src)) {
      config.src = [];
    }
    if (!Array.isArray(config.frame)) {
      config.frame = [];
    }

    for (const source of config.src) {
      if (source && typeof source === "object" && typeof source.srcTag !== "string") {
        source.srcTag = typeof source.srcId === "string" ? source.srcId : "resource";
      }
    }

    return config;
  }

  function decodeConfiguration(bytes, payloadStart, payloadEnd) {
    let jsonStart = payloadStart;
    if (bytes[jsonStart] !== 0x7b && payloadEnd - jsonStart >= 5 && bytes[jsonStart + 4] === 0x7b) {
      jsonStart += 4;
    }

    let text;
    try {
      text = new TextDecoder("utf-8", { fatal: true }).decode(bytes.subarray(jsonStart, payloadEnd));
    } catch (_) {
      throw new Error("VAP configuration is not valid UTF-8");
    }

    text = text.replace(/^\uFEFF/, "").replace(/[\u0000\s]+$/, "").trimStart();
    if (!text.startsWith("{")) {
      throw new Error("VAP configuration JSON was not found in the vapc box");
    }

    try {
      return validateConfiguration(JSON.parse(text));
    } catch (error) {
      if (error instanceof SyntaxError) {
        throw new Error(`VAP configuration JSON is invalid: ${error.message}`);
      }
      throw error;
    }
  }

  function findConfiguration(bytes, view, rangeStart, rangeEnd, depth) {
    if (depth > MAX_DEPTH) {
      throw new Error("VAP MP4 box nesting is too deep");
    }

    let cursor = rangeStart;
    while (cursor < rangeEnd) {
      if (rangeEnd - cursor < 8) {
        throw new Error(`VAP MP4 contains a truncated box header at byte ${cursor}`);
      }

      const size32 = view.getUint32(cursor, false);
      const type = readType(bytes, cursor + 4);
      let headerSize = 8;
      let boxSize = size32;

      if (size32 === 1) {
        if (rangeEnd - cursor < 16) {
          throw new Error(`VAP MP4 contains a truncated extended box header at byte ${cursor}`);
        }
        headerSize = 16;
        boxSize = readExtendedSize(view, cursor + 8);
      } else if (size32 === 0) {
        boxSize = rangeEnd - cursor;
      }

      if (boxSize < headerSize) {
        throw new Error(`VAP MP4 box ${type} has an invalid size at byte ${cursor}`);
      }

      const boxEnd = cursor + boxSize;
      if (!Number.isSafeInteger(boxEnd) || boxEnd > rangeEnd) {
        throw new Error(`VAP MP4 box ${type} exceeds its parent bounds at byte ${cursor}`);
      }

      const payloadStart = cursor + headerSize;
      if (type === "vapc") {
        return decodeConfiguration(bytes, payloadStart, boxEnd);
      }

      if (CONTAINER_BOXES.has(type)) {
        const childStart = payloadStart + CONTAINER_BOXES.get(type);
        if (childStart > boxEnd) {
          throw new Error(`VAP MP4 container ${type} has an invalid header`);
        }
        if (childStart < boxEnd) {
          const nested = findConfiguration(bytes, view, childStart, boxEnd, depth + 1);
          if (nested) {
            return nested;
          }
        }
      }

      cursor = boxEnd;
      if (size32 === 0) {
        break;
      }
    }

    return null;
  }

  function extractConfiguration(input) {
    const bytes = asBytes(input);
    if (bytes.byteLength < 8) {
      throw new Error("VAP MP4 is too small to contain a valid box");
    }

    const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
    const config = findConfiguration(bytes, view, 0, bytes.byteLength, 0);
    if (!config) {
      const error = new Error("This MP4 does not contain Tencent VAP metadata (vapc)");
      error.code = "VAP_CONFIG_NOT_FOUND";
      throw error;
    }
    return config;
  }

  function makeResourceOptions(config) {
    const options = {};
    for (const source of config.src || []) {
      if (!source || source.srcType !== "txt") {
        continue;
      }
      const rawTag = source.srcTag || source.srcId || "Text";
      const key = rawTag.replace(/^\[(.*)\]$/, "$1");
      options[key] = key || source.srcId || "Text";
    }
    return options;
  }

  root.BandianVAPConfig = Object.freeze({
    extractConfiguration,
    makeResourceOptions
  });
})(typeof globalThis !== "undefined" ? globalThis : window);
