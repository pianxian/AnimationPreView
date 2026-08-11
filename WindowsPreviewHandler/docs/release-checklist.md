# Windows Preview Handler Release Checklist

This checklist is for the first real Windows-side validation pass and any future release packaging.

## Before packaging

1. Build `BandianPreviewHandler.dll` on Windows in `Release x64`.
2. Confirm the DLL exports `DllGetClassObject` and `DllCanUnloadNow`.
3. Confirm `WebView2Loader.dll` sits next to `BandianPreviewHandler.dll`.
4. Confirm `web/` includes all three preview pages, `vap-config-parser.js`, `shared-bridge.js`, and every file under `vendor/`.
5. Confirm the installer script points at the expected DLL output path.
6. Confirm `ThirdPartyNotices.md` and `Tencent-VAP-LICENSE.txt` are in the staged package.

## Install validation

1. Run `installer/register-preview-handler.ps1 -WhatIf`.
2. Run the same script elevated without `-WhatIf`.
3. Verify registry keys described in `docs/registration.md`.
4. Confirm the Evergreen WebView2 Runtime is installed if the machine is not already using it.
5. Restart Explorer or `prevhost.exe` if Preview Pane state looks cached.

## Functional validation

1. Test at least one valid `.svga` file in Explorer Preview Pane and confirm the animation starts automatically.
2. Test at least one valid `.pag` file in Explorer Preview Pane and confirm the animation starts automatically.
3. Test a Tencent VAP `.mp4` and confirm WebGL shows the alpha-composited output, not the split source video.
4. Test an ordinary `.mp4` and confirm standard video fallback works.
5. Confirm the red metrics chips show size, frame rate, and estimated memory.
6. Test one malformed file for each extension and capture the failure behavior.
7. Confirm Preview Pane failure does not hang Explorer.

## Uninstall validation

1. Run `installer/register-preview-handler.ps1 -Unregister`.
2. Confirm the ProgID, CLSID, PreviewHandlers catalog entry, and extension bindings are removed.
3. Confirm Explorer no longer attempts to host the custom Preview Handler.

## Known risk to carry in release notes

- The current repo state was organized on macOS and was not locally verified on Windows.
- Explorer Preview Handlers run in a sensitive shell-hosted environment, so crash behavior must be validated before release.
