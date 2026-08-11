#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
ARCHIVE_PATH="${1:-$ROOT_DIR/build/svgapreView-AppStore.xcarchive}"
DSYM_DIR="$ARCHIVE_PATH/dSYMs"

fail() {
  echo "FAIL: $1" >&2
  exit 1
}

[[ -d "$ARCHIVE_PATH" ]] || fail "archive not found at $ARCHIVE_PATH"
[[ -d "$DSYM_DIR" ]] || fail "archive dSYMs folder not found at $DSYM_DIR"

dsyms=("$DSYM_DIR"/*.dSYM(N))
(( ${#dsyms[@]} > 0 )) || fail "archive dSYMs folder is empty"

ACTUAL_UUIDS_FILE="$(/usr/bin/mktemp "${TMPDIR:-/tmp}/archive-dsym-uuids.XXXXXX")"
trap '/bin/rm -f "$ACTUAL_UUIDS_FILE"' EXIT

for dsym in "${dsyms[@]}"; do
  /usr/bin/dwarfdump --uuid "$dsym" | /usr/bin/awk '{print $2}' >> "$ACTUAL_UUIDS_FILE"
done

expected_binaries=(
  "$ARCHIVE_PATH/Products/Applications/SVGA & PAG PreView.app/Contents/MacOS/SVGA & PAG PreView"
  "$ARCHIVE_PATH/Products/Applications/SVGA & PAG PreView.app/Contents/PlugIns/SVGAPreviewExtension.appex/Contents/MacOS/SVGAPreviewExtension"
  "$ARCHIVE_PATH/Products/Applications/SVGA & PAG PreView.app/Contents/PlugIns/SVGAPreviewExtension.appex/Contents/Frameworks/libpag.framework/Versions/A/libpag"
)

for binary in "${expected_binaries[@]}"; do
  [[ -f "$binary" ]] || fail "expected binary not found at $binary"

  expected_uuids="$(/usr/bin/dwarfdump --uuid "$binary" | /usr/bin/awk '{print $2}')"
  [[ -n "$expected_uuids" ]] || fail "no UUIDs found in $binary"

  while IFS= read -r uuid; do
    [[ -z "$uuid" ]] && continue
    if ! /usr/bin/grep -qx "$uuid" "$ACTUAL_UUIDS_FILE"; then
      fail "archive is missing dSYM UUID $uuid for $binary"
    fi
  done <<< "$expected_uuids"
done

echo "PASS: archive dSYMs include expected UUIDs"
