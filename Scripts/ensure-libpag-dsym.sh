#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DEFAULT_BINARY="$ROOT_DIR/Vendor/libpag.xcframework/macos-arm64_x86_64/libpag.framework/Versions/A/libpag"

BINARY_PATH="${1:-$DEFAULT_BINARY}"
OUTPUT_DIR="${2:-${DWARF_DSYM_FOLDER_PATH:-$ROOT_DIR/build/dSYMs}}"
DSYM_NAME="${3:-libpag.framework.dSYM}"
TARGET_DSYM="$OUTPUT_DIR/$DSYM_NAME"

if [[ ! -f "$BINARY_PATH" ]]; then
  echo "FAIL: libpag binary not found at $BINARY_PATH" >&2
  exit 1
fi

EXPECTED_UUIDS="$(/usr/bin/dwarfdump --uuid "$BINARY_PATH" | /usr/bin/awk '{print $2}')"
if [[ -z "$EXPECTED_UUIDS" ]]; then
  echo "FAIL: no UUIDs found in $BINARY_PATH" >&2
  exit 1
fi

dsym_matches_binary() {
  local dsym_path="$1"
  [[ -d "$dsym_path" ]] || return 1

  local dsym_uuids
  dsym_uuids="$(/usr/bin/dwarfdump --uuid "$dsym_path" 2>/dev/null | /usr/bin/awk '{print $2}' || true)"
  [[ -n "$dsym_uuids" ]] || return 1

  local uuid
  while IFS= read -r uuid; do
    [[ -z "$uuid" ]] && continue
    if ! /usr/bin/grep -qx "$uuid" <<< "$dsym_uuids"; then
      return 1
    fi
  done <<< "$EXPECTED_UUIDS"

  return 0
}

/bin/mkdir -p "$OUTPUT_DIR"

if dsym_matches_binary "$TARGET_DSYM"; then
  echo "Prepared libpag dSYM: $TARGET_DSYM"
  exit 0
fi

VENDORED_DSYMS=(
  "$ROOT_DIR/Vendor/libpag.xcframework/macos-arm64_x86_64/dSYMs/libpag.framework.dSYM"
  "$ROOT_DIR/Vendor/libpag.xcframework/macos-arm64_x86_64/libpag.framework.dSYM"
  "$ROOT_DIR/Vendor/libpag.framework.dSYM"
)

for vendored_dsym in "${VENDORED_DSYMS[@]}"; do
  if dsym_matches_binary "$vendored_dsym"; then
    /bin/rm -rf "$TARGET_DSYM"
    /usr/bin/ditto "$vendored_dsym" "$TARGET_DSYM"
    echo "Prepared libpag dSYM: $TARGET_DSYM"
    exit 0
  fi
done

TEMP_DIR="$(/usr/bin/mktemp -d "${TMPDIR:-/tmp}/libpag-dsym.XXXXXX")"
trap '/bin/rm -rf "$TEMP_DIR"' EXIT

GENERATED_DSYM="$TEMP_DIR/libpag.framework.dSYM"
DSYMUTIL_LOG="$TEMP_DIR/dsymutil.log"

if ! /usr/bin/dsymutil "$BINARY_PATH" -o "$GENERATED_DSYM" >"$DSYMUTIL_LOG" 2>&1; then
  echo "FAIL: dsymutil could not generate libpag.framework.dSYM" >&2
  /bin/cat "$DSYMUTIL_LOG" >&2
  exit 1
fi

if ! dsym_matches_binary "$GENERATED_DSYM"; then
  echo "FAIL: generated libpag.framework.dSYM does not match the libpag UUIDs" >&2
  /usr/bin/dwarfdump --uuid "$BINARY_PATH" >&2
  /usr/bin/dwarfdump --uuid "$GENERATED_DSYM" >&2 || true
  exit 1
fi

/bin/rm -rf "$TARGET_DSYM"
/usr/bin/ditto "$GENERATED_DSYM" "$TARGET_DSYM"

if /usr/bin/grep -q '^warning:' "$DSYMUTIL_LOG"; then
  echo "WARN: generated libpag dSYM has limited symbols because upstream object files are unavailable; use a vendor-provided dSYM for full symbolication." >&2
fi

echo "Prepared libpag dSYM: $TARGET_DSYM"
