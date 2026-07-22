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

if [[ -z "$SVGA_SAMPLE" || ! -f "$SVGA_SAMPLE" ]]; then
  echo "FAIL: no .svga sample found under $ASSET_ROOT" >&2
  exit 1
fi

if [[ -z "$PAG_SAMPLE" || ! -f "$PAG_SAMPLE" ]]; then
  echo "FAIL: no .pag sample found under $ASSET_ROOT" >&2
  exit 1
fi

cp "$ROOT_DIR/QuickLookExtension/Resources/index.min.js" "$BUILD_DIR/index.min.js"
cp "$ROOT_DIR/QuickLookExtension/Resources/libpag.min.js" "$BUILD_DIR/libpag.min.js"
cp "$ROOT_DIR/QuickLookExtension/Resources/libpag.wasm" "$BUILD_DIR/libpag.wasm"

swiftc \
  "$ROOT_DIR/QuickLookExtension/PreviewFormat.swift" \
  "$ROOT_DIR/QuickLookExtension/SVGAQuickLookError.swift" \
  "$ROOT_DIR/QuickLookExtension/SVGAQuickLookHTMLBuilder.swift" \
  "$ROOT_DIR/QuickLookExtension/PreviewWKWebViewBridge.swift" \
  "$ROOT_DIR/Tests/QuickLookWebPreviewHarness.swift" \
  -o "$BUILD_DIR/QuickLookWebPreviewHarness"

"$BUILD_DIR/QuickLookWebPreviewHarness" "$SVGA_SAMPLE" "$PAG_SAMPLE"
