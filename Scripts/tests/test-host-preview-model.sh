#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
BUILD_DIR="$(mktemp -d /tmp/svgapreview-host-model.XXXXXX)"
export SWIFT_MODULECACHE_PATH="$BUILD_DIR/SwiftModuleCache"
export CLANG_MODULE_CACHE_PATH="$BUILD_DIR/ClangModuleCache"

cleanup() {
  rm -rf "$BUILD_DIR"
}
trap cleanup EXIT

if /usr/bin/grep -q 'runModal()' "$ROOT_DIR/HostApp/HostPreviewModel.swift"; then
  echo "FAIL: file picker must not block the SwiftUI main event loop" >&2
  exit 1
fi

/usr/bin/grep -q 'panel.beginSheetModal' "$ROOT_DIR/HostApp/HostPreviewModel.swift"

# macOS 26 can leave SwiftUI WindowGroup startup waiting on an invalid restored
# window. The host owns one explicit AppKit window so launch and Dock reopen are deterministic.
/usr/bin/grep -q 'final class HostWindowController: NSWindowController' "$ROOT_DIR/HostApp/SVGAPreviewHostApp.swift"
/usr/bin/grep -q 'applicationShouldHandleReopen' "$ROOT_DIR/HostApp/SVGAPreviewHostApp.swift"
/usr/bin/grep -q 'HostStrings.windowMenu' "$ROOT_DIR/HostApp/SVGAPreviewHostApp.swift"
/usr/bin/grep -q 'HostStrings.showMainWindow' "$ROOT_DIR/HostApp/SVGAPreviewHostApp.swift"
/usr/bin/grep -q 'showMainWindowMenuItem' "$ROOT_DIR/HostApp/SVGAPreviewHostApp.swift"
/usr/bin/grep -q 'HostPreviewModel()' "$ROOT_DIR/HostApp/SVGAPreviewHostApp.swift"
/usr/bin/grep -q 'static func main()' "$ROOT_DIR/HostApp/SVGAPreviewHostApp.swift"
/usr/bin/grep -q 'application.delegate = delegate' "$ROOT_DIR/HostApp/SVGAPreviewHostApp.swift"
/usr/bin/grep -q 'NSApplicationMain' "$ROOT_DIR/HostApp/SVGAPreviewHostApp.swift"
/usr/bin/grep -A1 -q '<key>NSPrincipalClass</key>' "$ROOT_DIR/HostApp/Info.plist"
if /usr/bin/grep -q 'NSApplicationDelegateAdaptor' "$ROOT_DIR/HostApp/SVGAPreviewHostApp.swift"; then
  echo "FAIL: the delegate must be installed before AppKit restores windows" >&2
  exit 1
fi
if /usr/bin/grep -q '\.onOpenURL' "$ROOT_DIR/HostApp/SVGAPreviewHostView.swift"; then
  echo "FAIL: AppKit lifecycle must receive Finder open events through its delegate" >&2
  exit 1
fi
/usr/bin/grep -q 'init(model: HostPreviewModel)' "$ROOT_DIR/HostApp/SVGAPreviewHostView.swift"

swiftc \
  "$ROOT_DIR/HostApp/HostStrings.swift" \
  "$ROOT_DIR/HostApp/PreviewDocument.swift" \
  "$ROOT_DIR/Tests/HostPreviewModelTests.swift" \
  -o "$BUILD_DIR/HostPreviewModelTests"

"$BUILD_DIR/HostPreviewModelTests"
