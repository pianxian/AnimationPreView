#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DIST_DIR="$ROOT_DIR/Dist"
PACKAGE_DIR="$DIST_DIR/svgapreView-macOS"
DMG_PATH="$DIST_DIR/svgapreView-macOS.dmg"
VOLUME_NAME="svgapreView"
STAGING_DIR="$DIST_DIR/.dmg-staging"
SIGNATURE_VALIDATOR="$ROOT_DIR/Scripts/validate-macos-signature.sh"

if [[ ! -d "$PACKAGE_DIR/svgapreView.app" ]]; then
  echo "Missing packaged app under $PACKAGE_DIR. Run package-macos-plugin.sh first." >&2
  exit 1
fi

# Refuse to turn a stale ad-hoc app into a release-looking disk image.
"$SIGNATURE_VALIDATOR" "$PACKAGE_DIR/svgapreView.app"
"$SIGNATURE_VALIDATOR" "$PACKAGE_DIR/svgapreView.app/Contents/PlugIns/SVGAPreviewExtension.appex"

rm -rf "$STAGING_DIR" "$DMG_PATH"
mkdir -p "$STAGING_DIR"
cp -R "$PACKAGE_DIR/svgapreView.app" "$STAGING_DIR/svgapreView.app"
cp "$PACKAGE_DIR/INSTALL.txt" "$STAGING_DIR/INSTALL.txt"

hdiutil create \
  -volname "$VOLUME_NAME" \
  -srcfolder "$STAGING_DIR" \
  -ov \
  -format UDZO \
  "$DMG_PATH"

rm -rf "$STAGING_DIR"

echo "Packaged artifact:"
echo "  $DMG_PATH"
