#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
VALIDATOR="$ROOT_DIR/Scripts/validate-macos-signature.sh"
FIXTURE_DIR="$(mktemp -d /tmp/svgapreview-signature-test.XXXXXX)"
APP_PATH="$FIXTURE_DIR/Fixture.app"
EXECUTABLE_PATH="$APP_PATH/Contents/MacOS/Fixture"

cleanup() {
  rm -rf "$FIXTURE_DIR"
}
trap cleanup EXIT

if [[ ! -x "$VALIDATOR" ]]; then
  echo "FAIL: signature validator is missing or is not executable" >&2
  exit 1
fi

mkdir -p "${EXECUTABLE_PATH:h}"
cp /usr/bin/true "$EXECUTABLE_PATH"
cat > "$APP_PATH/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>Fixture</string>
    <key>CFBundleIdentifier</key>
    <string>com.bandian.svgapreview.signature-fixture</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
</dict>
</plist>
PLIST

codesign --force --sign - "$APP_PATH"
if "$VALIDATOR" "$APP_PATH" >"$FIXTURE_DIR/adhoc.log" 2>&1; then
  echo "FAIL: ad-hoc signed app passed release validation" >&2
  exit 1
fi
/usr/bin/grep -q "ad-hoc" "$FIXTURE_DIR/adhoc.log"

# A local development identity proves that the validator accepts a real Team ID.
IDENTITY="$(security find-identity -v -p codesigning | awk '/"Apple Development:|"Developer ID Application:/{print $2; exit}')"
if [[ -n "$IDENTITY" ]]; then
  codesign --force --sign "$IDENTITY" --timestamp=none "$APP_PATH"
  "$VALIDATOR" "$APP_PATH"
fi

echo "PASS: macOS release signature validation"
