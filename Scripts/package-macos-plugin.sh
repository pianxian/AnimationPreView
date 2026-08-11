#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DERIVED_DATA_DIR="${DERIVED_DATA_DIR:-/tmp/svgapreview-release-derived}"
BUILD_CONFIGURATION="${BUILD_CONFIGURATION:-Release}"
APP_NAME="SVGA & PAG PreView.app"
PRODUCT_PATH="$DERIVED_DATA_DIR/Build/Products/$BUILD_CONFIGURATION/$APP_NAME"
DIST_DIR="$ROOT_DIR/Dist"
PACKAGE_DIR="$DIST_DIR/svgapreView-macOS"
ZIP_PATH="$DIST_DIR/svgapreView-macOS.zip"
README_PATH="$PACKAGE_DIR/INSTALL.txt"
SIGNATURE_VALIDATOR="$ROOT_DIR/Scripts/validate-macos-signature.sh"

if [[ -n "${MACOS_SIGNING_IDENTITY:-}" ]]; then
  SIGNING_IDENTITY="$MACOS_SIGNING_IDENTITY"
else
  # Prefer a distribution identity when present, otherwise use a local
  # development identity so login/reboot keeps the extension eligible.
  SIGNING_IDENTITY="$(security find-identity -v -p codesigning \
    | awk '/"Developer ID Application:|"Apple Development:/{print $2; exit}')"
fi

if [[ -z "$SIGNING_IDENTITY" ]]; then
  echo "No Developer ID Application or Apple Development signing identity is available." >&2
  echo "Set MACOS_SIGNING_IDENTITY to a valid code-signing identity and retry." >&2
  exit 1
fi

echo "Building macOS Quick Look preview app..."
xcodebuild \
  -project "$ROOT_DIR/svgapreView.xcodeproj" \
  -scheme "svgapreView" \
  -configuration "$BUILD_CONFIGURATION" \
  -destination "platform=macOS,arch=arm64" \
  -derivedDataPath "$DERIVED_DATA_DIR" \
  CODE_SIGN_IDENTITY="$SIGNING_IDENTITY" \
  CODE_SIGN_STYLE=Manual \
  AD_HOC_CODE_SIGNING_ALLOWED=NO \
  build

"$SIGNATURE_VALIDATOR" "$PRODUCT_PATH"
"$SIGNATURE_VALIDATOR" "$PRODUCT_PATH/Contents/PlugIns/SVGAPreviewExtension.appex"

rm -rf "$PACKAGE_DIR" "$ZIP_PATH"
mkdir -p "$PACKAGE_DIR"
cp -R "$PRODUCT_PATH" "$PACKAGE_DIR/$APP_NAME"

cat > "$README_PATH" <<'EOF'
SVGA & PAG PreView macOS Installation

1. Drag `SVGA & PAG PreView.app` into `/Applications`.
2. Remove any older copy from `~/Applications`; keep only the `/Applications` copy.
3. Open the app once.
4. If macOS blocks it, open System Settings > Privacy & Security and allow the app.
5. Open System Settings > General > Login Items & Extensions > Quick Look.
6. Enable `SVGA & PAG PreView Quick Look` if it is disabled.
7. In Finder, select any `.svga`, `.pag`, or Tencent VAP `.mp4` file and press the Space key to preview it.

If Quick Look does not refresh immediately, run:
qlmanage -r
qlmanage -r cache
EOF

cd "$DIST_DIR"
/usr/bin/zip -qry "$(basename "$ZIP_PATH")" "$(basename "$PACKAGE_DIR")"

echo "Packaged artifact:"
echo "  $ZIP_PATH"
