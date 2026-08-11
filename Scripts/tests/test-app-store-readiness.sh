#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT_DIR"

required_files=(
  "HostApp/svgapreView.entitlements"
  "QuickLookExtension/SVGAPreviewExtension.entitlements"
  "SharedPreviewResources/PrivacyInfo.xcprivacy"
  "HostApp/Assets.xcassets/AppIcon.appiconset/Contents.json"
  "HostApp/Localizable.xcstrings"
  "QuickLookExtension/Localizable.xcstrings"
  "Scripts/archive-mac-app-store.sh"
  "Scripts/ensure-libpag-dsym.sh"
  "Config/ExportOptions-AppStore.plist"
  "ThirdPartyNotices.md"
  "Licenses/libpag-LICENSE.txt"
  "Licenses/SVGAPlayer-Web-LICENSE.txt"
  "Licenses/Tencent-VAP-LICENSE.txt"
  "QuickLookExtension/Resources/vap-config-parser.js"
  "QuickLookExtension/Resources/vap.min.js"
  "Tests/Fixtures/vapx-h264.mp4"
  "Scripts/tests/test-archive-dsyms.sh"
)

for path in "${required_files[@]}"; do
  [[ -f "$path" ]] || { echo "FAIL: missing $path" >&2; exit 1; }
done

for catalog in HostApp/Localizable.xcstrings QuickLookExtension/Localizable.xcstrings; do
  /usr/bin/jq -e '
    .sourceLanguage == "en" and
    .version == "1.0" and
    ([.strings[].localizations | keys == ["en"]] | all)
  ' "$catalog" >/dev/null || {
    echo "FAIL: $catalog must contain English-only localizations" >&2
    exit 1
  }
done

if [[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleDisplayName' HostApp/Info.plist)" != "SVGA & PAG PreView" ]]; then
  echo "FAIL: installed app name must exactly match App Store Connect" >&2
  exit 1
fi

if [[ "$(/usr/bin/grep -c 'PRODUCT_NAME = "SVGA & PAG PreView";' svgapreView.xcodeproj/project.pbxproj)" -ne 2 ]]; then
  echo "FAIL: host target product name must be canonical in Debug and Release" >&2
  exit 1
fi

if /usr/bin/grep -q '"zh-Hans",' svgapreView.xcodeproj/project.pbxproj; then
  echo "FAIL: Xcode project must not declare Simplified Chinese localization" >&2
  exit 1
fi

if [[ "$(/usr/bin/grep -c 'Localizable.xcstrings in Resources \*/,$' svgapreView.xcodeproj/project.pbxproj)" -ne 2 ]]; then
  echo "FAIL: both localization catalogs must be included in target resources" >&2
  exit 1
fi

if /usr/bin/grep -R -q 'Animation Preview' HostApp QuickLookExtension Scripts/generate-app-store-screenshots.mjs; then
  echo "FAIL: stale user-visible app name remains in source or marketing screenshots" >&2
  exit 1
fi

for resource in vap-config-parser.js vap.min.js; do
  if ! /usr/bin/grep -q "$resource in Resources" svgapreView.xcodeproj/project.pbxproj; then
    echo "FAIL: $resource is not included in the Quick Look extension resources" >&2
    exit 1
  fi
done

for license in libpag-LICENSE.txt SVGAPlayer-Web-LICENSE.txt Tencent-VAP-LICENSE.txt; do
  if ! /usr/bin/grep -q "$license in Resources" svgapreView.xcodeproj/project.pbxproj; then
    echo "FAIL: $license is not included in the app resources" >&2
    exit 1
  fi
done

/usr/bin/grep -q '\$(MARKETING_VERSION)' HostApp/Info.plist
/usr/bin/grep -q '\$(CURRENT_PROJECT_VERSION)' HostApp/Info.plist
/usr/bin/grep -q '\$(MARKETING_VERSION)' QuickLookExtension/Info.plist
/usr/bin/grep -q '\$(CURRENT_PROJECT_VERSION)' QuickLookExtension/Info.plist

/usr/bin/grep -q 'PRODUCT_BUNDLE_IDENTIFIER = com.svgapag.preView;' svgapreView.xcodeproj/project.pbxproj
/usr/bin/grep -q 'PRODUCT_BUNDLE_IDENTIFIER = com.svgapag.preView.exten;' svgapreView.xcodeproj/project.pbxproj

if /usr/bin/grep -R -q 'Logger(subsystem: "com.bandian.svgapreview"' HostApp QuickLookExtension; then
  echo "FAIL: source logging still uses the retired bundle identifier" >&2
  exit 1
fi

if /usr/bin/grep -q 'UTExportedTypeDeclarations' HostApp/Info.plist || \
   ! /usr/bin/grep -q 'UTImportedTypeDeclarations' HostApp/Info.plist; then
  echo "FAIL: third-party SVGA/PAG file types must be imported, not exported" >&2
  exit 1
fi

if [[ "$(/usr/bin/grep -c '<key>CFBundleTypeRole</key>' HostApp/Info.plist)" -ne 3 ]] || \
   [[ "$(/usr/bin/grep -c '<string>Viewer</string>' HostApp/Info.plist)" -ne 3 ]]; then
  echo "FAIL: every SVGA/PAG/VAP document type must declare the Viewer role" >&2
  exit 1
fi

if ! /usr/bin/grep -q 'ENABLE_OUTGOING_NETWORK_CONNECTIONS = YES' svgapreView.xcodeproj/project.pbxproj; then
  echo "FAIL: Quick Look extension must allow WKWebView subprocess communication" >&2
  exit 1
fi

if /usr/bin/grep -q 'developerExtrasEnabled\|forKey: "drawsBackground"' QuickLookExtension/PreviewWKWebViewBridge.swift; then
  echo "FAIL: release source still uses private WebKit KVC" >&2
  exit 1
fi

if /usr/bin/grep -q -- '--entitlements :-' Scripts/archive-mac-app-store.sh; then
  echo "FAIL: archive validation uses the deprecated codesign entitlement output syntax" >&2
  exit 1
fi

if ! /usr/bin/grep -q 'ensure-libpag-dsym.sh' Scripts/archive-mac-app-store.sh || \
   ! /usr/bin/grep -q 'test-archive-dsyms.sh' Scripts/archive-mac-app-store.sh || \
   ! /usr/bin/grep -q 'Prepare libpag dSYM' svgapreView.xcodeproj/project.pbxproj; then
  echo "FAIL: archive flow must prepare and verify the vendored libpag dSYM" >&2
  exit 1
fi

if [[ "$(/usr/bin/grep -o 'CURRENT_PROJECT_VERSION = [0-9]*;' svgapreView.xcodeproj/project.pbxproj | /usr/bin/sort -u | /usr/bin/wc -l | /usr/bin/tr -d ' ')" -ne 1 ]]; then
  echo "FAIL: host app and Quick Look extension CFBundleVersion values must match" >&2
  exit 1
fi

if [[ -f QuickLookExtension/PreviewLegacyWebViewBridge.swift ]] || \
   /usr/bin/grep -q 'PreviewLegacyWebViewBridge.swift' svgapreView.xcodeproj/project.pbxproj; then
  echo "FAIL: release target still includes deprecated Legacy WebView" >&2
  exit 1
fi

# The vendored libpag binary is arm64-only, despite its legacy XCFramework
# folder name. Declaring the real architecture prevents broken x86_64 archives.
if ! /usr/bin/grep -q 'ARCHS = arm64;' svgapreView.xcodeproj/project.pbxproj; then
  echo "FAIL: project architecture does not match the arm64-only libpag binary" >&2
  exit 1
fi

for entitlements in HostApp/svgapreView.entitlements QuickLookExtension/SVGAPreviewExtension.entitlements; do
  [[ "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.security.app-sandbox' "$entitlements")" == "true" ]]
done

if /usr/libexec/PlistBuddy -c 'Print :com.apple.security.network.client' HostApp/svgapreView.entitlements >/dev/null 2>&1; then
  echo "FAIL: host app includes unnecessary network access" >&2
  exit 1
fi

# WKWebView launches sandboxed WebContent and Networking processes even when
# every preview asset is local. Without network.client, PAG previews stay blank.
[[ "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.security.network.client' QuickLookExtension/SVGAPreviewExtension.entitlements)" == "true" ]]

[[ "$(/usr/bin/plutil -extract NSPrivacyTracking raw -o - SharedPreviewResources/PrivacyInfo.xcprivacy)" == "false" ]]

echo "PASS: App Store readiness configuration"
