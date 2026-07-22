#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
WEB_ROOT="$ROOT_DIR/WindowsPreviewHandler/web"

required_files=(
  "$WEB_ROOT/vap-preview.html"
  "$WEB_ROOT/vap-renderer.js"
  "$WEB_ROOT/vap-config-parser.js"
  "$WEB_ROOT/vendor/vap.min.js"
  "$ROOT_DIR/Licenses/Tencent-VAP-LICENSE.txt"
)

for required_file in "${required_files[@]}"; do
  [[ -f "$required_file" ]] || { echo "FAIL: missing $required_file" >&2; exit 1; }
done

/usr/bin/cmp \
  "$ROOT_DIR/QuickLookExtension/Resources/vap-config-parser.js" \
  "$WEB_ROOT/vap-config-parser.js"

expected_runtime_hash="c4df5cc2854ed8a2f030a099b0910160550703c2e18a3bcbf4a4af6fc204e56c"
for runtime in \
  "$ROOT_DIR/QuickLookExtension/Resources/vap.min.js" \
  "$WEB_ROOT/vendor/vap.min.js"; do
  actual_runtime_hash="$(/usr/bin/shasum -a 256 "$runtime" | /usr/bin/awk '{print $1}')"
  [[ "$actual_runtime_hash" == "$expected_runtime_hash" ]] || {
    echo "FAIL: unexpected Tencent VAP runtime hash for $runtime" >&2
    exit 1
  }
done

/usr/bin/grep -q 'ends_with(L".mp4")' \
  "$ROOT_DIR/WindowsPreviewHandler/src/Bandian.PreviewHandler/PreviewHandler.cpp"
/usr/bin/grep -q 'formatKey != L"vap"' \
  "$ROOT_DIR/WindowsPreviewHandler/src/Bandian.PreviewHandler/PreviewAssetResolver.cpp"
/usr/bin/grep -q '@(".svga", ".pag", ".mp4")' \
  "$ROOT_DIR/WindowsPreviewHandler/installer/register-preview-handler.ps1"
/usr/bin/grep -q 'vap-preview.html' \
  "$ROOT_DIR/WindowsPreviewHandler/installer/register-preview-handler.ps1"
/usr/bin/grep -q 'resolvedLicenseRoot' \
  "$ROOT_DIR/WindowsPreviewHandler/installer/prepare-release.ps1"
/usr/bin/grep -q 'vap-config-parser.js' "$WEB_ROOT/vap-preview.html"
/usr/bin/grep -q 'vendor/vap.min.js' "$WEB_ROOT/vap-preview.html"
/usr/bin/grep -q 'loop: true' "$WEB_ROOT/vap-renderer.js"
/usr/bin/grep -q 'accurate: true' "$WEB_ROOT/vap-renderer.js"
/usr/bin/grep -q 'showPlaybackWarning' "$WEB_ROOT/vap-renderer.js"
/usr/bin/grep -q 'role="alert"' "$WEB_ROOT/vap-preview.html"
/usr/bin/grep -q '.playback-warning' "$WEB_ROOT/shared-metrics.css"

node --input-type=module --check < "$WEB_ROOT/vap-renderer.js"
node "$ROOT_DIR/Scripts/tests/test-vap-mp4-parser.mjs" \
  "$ROOT_DIR/Tests/Fixtures/vapx-h264.mp4"

echo "PASS: Windows Tencent VAP preview wiring"
