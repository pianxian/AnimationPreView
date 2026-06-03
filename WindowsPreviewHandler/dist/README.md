# Windows Preview Handler Dist Layout

This directory is the packaging root for Windows Preview Handler deliverables.

## Intended contents

- `package/BandianPreviewHandler.dll`
- `package/WebView2Loader.dll`
- `package/web/...`
- `package/install-or-uninstall.ps1`
- `package/README.md`
- `package/release-checklist.md`
- `package/registration.md`

## Current state

- No Windows binaries are checked in.
- The packaging script can stage everything except the built DLL from this macOS workspace.
- Final Explorer validation still has to happen on Windows.

## Suggested flow

1. Build the DLL on Windows.
2. Run `installer/prepare-release.ps1`.
3. Confirm the package contains the DLL, `WebView2Loader.dll`, and `web/`.
4. Attach the verification notes from `docs/release-checklist.md`.
