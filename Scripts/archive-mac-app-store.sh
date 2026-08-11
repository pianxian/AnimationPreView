#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
ARCHIVE_PATH="${ARCHIVE_PATH:-$ROOT_DIR/build/svgapreView-AppStore.xcarchive}"
TEAM_ID="${DEVELOPMENT_TEAM:-}"

if [[ -z "$TEAM_ID" ]]; then
  echo "Set DEVELOPMENT_TEAM to the App Store Connect team ID." >&2
  exit 1
fi

xcodebuild \
  -project "$ROOT_DIR/svgapreView.xcodeproj" \
  -scheme svgapreView \
  -configuration Release \
  -destination "generic/platform=macOS" \
  -archivePath "$ARCHIVE_PATH" \
  DEVELOPMENT_TEAM="$TEAM_ID" \
  CODE_SIGN_STYLE=Automatic \
  archive

APP_PATH="$ARCHIVE_PATH/Products/Applications/SVGA & PAG PreView.app"
EXTENSION_PATH="$APP_PATH/Contents/PlugIns/SVGAPreviewExtension.appex"
LIBPAG_BINARY="$EXTENSION_PATH/Contents/Frameworks/libpag.framework/Versions/A/libpag"

"$ROOT_DIR/Scripts/ensure-libpag-dsym.sh" "$LIBPAG_BINARY" "$ARCHIVE_PATH/dSYMs"

# App Store distribution signatures must keep the sandbox and remove the
# development-only debugger entitlement from every executable bundle.
for bundle in "$APP_PATH" "$EXTENSION_PATH"; do
  codesign --verify --deep --strict --verbose=2 "$bundle"
  # Xcode 26 signs DER entitlements; the old `:-` XML output reports a false
  # invalid-blob warning. The textual key listing remains stable for checks.
  ENTITLEMENTS="$(codesign -d --entitlements - "$bundle" 2>&1)"
  if [[ "$ENTITLEMENTS" != *"com.apple.security.app-sandbox"* ]]; then
    echo "Archive validation failed: sandbox entitlement missing from $bundle" >&2
    exit 1
  fi
  if [[ "$ENTITLEMENTS" == *"com.apple.security.get-task-allow"* ]]; then
    echo "Archive validation failed: get-task-allow is enabled in $bundle" >&2
    exit 1
  fi
done

"$ROOT_DIR/Scripts/tests/test-archive-dsyms.sh" "$ARCHIVE_PATH"

echo "Validated App Store archive: $ARCHIVE_PATH"
echo "Upload with Xcode Organizer or xcodebuild -exportArchive using Config/ExportOptions-AppStore.plist."
