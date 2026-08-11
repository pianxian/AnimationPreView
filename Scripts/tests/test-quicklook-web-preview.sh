#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
ASSET_ROOT="${ASSET_ROOT:-$HOME/Downloads/assets}"
BUILD_DIR="$(mktemp -d /tmp/svgapreview-web-preview.XXXXXX)"

cleanup() {
  rm -rf "$BUILD_DIR"
}
trap cleanup EXIT

SVGA_SAMPLE="${1:-$(find "$ASSET_ROOT" -type f -iname '*.svga' | sort | head -1)}"
PAG_SAMPLE="${2:-$(find "$ASSET_ROOT" -type f -iname '*.pag' | sort | head -1)}"
VAP_SAMPLE="${3:-$ROOT_DIR/Tests/Fixtures/vapx-h264.mp4}"
STANDARD_MP4_SAMPLE="$BUILD_DIR/standard-mp4-fallback.mp4"
INVALID_MP4_SAMPLE="$BUILD_DIR/invalid-standard-mp4.mp4"

if [[ -z "$SVGA_SAMPLE" || ! -f "$SVGA_SAMPLE" ]]; then
  echo "FAIL: no .svga sample found under $ASSET_ROOT" >&2
  exit 1
fi

if [[ -z "$PAG_SAMPLE" || ! -f "$PAG_SAMPLE" ]]; then
  echo "FAIL: no .pag sample found under $ASSET_ROOT" >&2
  exit 1
fi

if [[ -z "$VAP_SAMPLE" || ! -f "$VAP_SAMPLE" ]]; then
  echo "FAIL: no Tencent VAP .mp4 sample found" >&2
  exit 1
fi

cp "$ROOT_DIR/QuickLookExtension/Resources/index.min.js" "$BUILD_DIR/index.min.js"
cp "$ROOT_DIR/QuickLookExtension/Resources/libpag.min.js" "$BUILD_DIR/libpag.min.js"
cp "$ROOT_DIR/QuickLookExtension/Resources/libpag.wasm" "$BUILD_DIR/libpag.wasm"
cp "$ROOT_DIR/QuickLookExtension/Resources/vap-config-parser.js" "$BUILD_DIR/vap-config-parser.js"
cp "$ROOT_DIR/QuickLookExtension/Resources/vap.min.js" "$BUILD_DIR/vap.min.js"

VAP_SOURCE="$VAP_SAMPLE" STANDARD_DEST="$STANDARD_MP4_SAMPLE" node -e '
  const fs = require("node:fs");
  const bytes = fs.readFileSync(process.env.VAP_SOURCE);
  const offset = bytes.indexOf(Buffer.from("vapc"));
  if (offset < 0) throw new Error("VAP fixture does not contain vapc");
  Buffer.from("free").copy(bytes, offset);
  fs.writeFileSync(process.env.STANDARD_DEST, bytes);
'

INVALID_DEST="$INVALID_MP4_SAMPLE" node -e '
  const fs = require("node:fs");
  fs.writeFileSync(process.env.INVALID_DEST, Buffer.from([0, 0, 0, 8, 0x66, 0x72, 0x65, 0x65]));
'

swiftc \
  "$ROOT_DIR/QuickLookExtension/PreviewFormat.swift" \
  "$ROOT_DIR/QuickLookExtension/SVGAQuickLookError.swift" \
  "$ROOT_DIR/QuickLookExtension/SVGAQuickLookHTMLBuilder.swift" \
  "$ROOT_DIR/QuickLookExtension/PreviewWKWebViewBridge.swift" \
  "$ROOT_DIR/Tests/QuickLookWebPreviewHarness.swift" \
  -o "$BUILD_DIR/QuickLookWebPreviewHarness"

"$BUILD_DIR/QuickLookWebPreviewHarness" \
  "$SVGA_SAMPLE" \
  "$PAG_SAMPLE" \
  "$VAP_SAMPLE" \
  "$STANDARD_MP4_SAMPLE"

EXPECT_MP4_WARNING=1 "$BUILD_DIR/QuickLookWebPreviewHarness" "$INVALID_MP4_SAMPLE"
