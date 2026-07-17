#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DERIVED_DATA_DIR="${DERIVED_DATA_DIR:-/tmp/svgapreview-release-derived}"
BUILD_CONFIGURATION="${BUILD_CONFIGURATION:-Release}"
APP_NAME="svgapreView.app"
PRODUCT_PATH="$DERIVED_DATA_DIR/Build/Products/$BUILD_CONFIGURATION/$APP_NAME"
DIST_DIR="$ROOT_DIR/Dist"
PACKAGE_DIR="$DIST_DIR/svgapreView-macOS"
ZIP_PATH="$DIST_DIR/svgapreView-macOS.zip"
README_PATH="$PACKAGE_DIR/INSTALL.txt"

echo "Building macOS Quick Look preview app..."
xcodebuild \
  -project "$ROOT_DIR/svgapreView.xcodeproj" \
  -scheme "svgapreView" \
  -configuration "$BUILD_CONFIGURATION" \
  -destination "platform=macOS,arch=arm64" \
  -derivedDataPath "$DERIVED_DATA_DIR" \
  build

rm -rf "$PACKAGE_DIR" "$ZIP_PATH"
mkdir -p "$PACKAGE_DIR"
cp -R "$PRODUCT_PATH" "$PACKAGE_DIR/$APP_NAME"

cat > "$README_PATH" <<'EOF'
svgapreView macOS Installation

1. Drag `svgapreView.app` into `/Applications`.
2. Open the app once.
3. If macOS blocks it, open System Settings > Privacy & Security and allow the app.
4. Open System Settings > General > Login Items & Extensions > Quick Look.
5. Enable `SVGA Preview` if it is disabled.
6. In Finder, select any `.svga` or `.pag` file and press the Space key to preview it.

If Quick Look does not refresh immediately, run:
qlmanage -r
qlmanage -r cache
EOF

cd "$DIST_DIR"
/usr/bin/zip -qry "$(basename "$ZIP_PATH")" "$(basename "$PACKAGE_DIR")"

echo "Packaged artifact:"
echo "  $ZIP_PATH"
