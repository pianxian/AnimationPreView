# Windows Preview Handler Release Checklist

This checklist is for the first real Windows-side validation pass and any future release packaging.

## Before packaging

1. Build `BandianPreviewHandler.dll` on Windows in `Release x64`.
2. Confirm the DLL exports `DllGetClassObject` and `DllCanUnloadNow`.
3. Confirm all required runtime assets are collected in `dist/package/`.
4. Confirm the installer script points at the expected DLL output path.

## Install validation

1. Run `installer/register-preview-handler.ps1 -WhatIf`.
2. Run the same script elevated without `-WhatIf`.
3. Verify registry keys described in `docs/registration.md`.
4. Restart Explorer or `prevhost.exe` if Preview Pane state looks cached.

## Functional validation

1. Test at least one valid `.svga` file in Explorer Preview Pane and confirm the static diagnostic preview appears.
2. Test at least one valid `.pag` file in Explorer Preview Pane and confirm the static diagnostic preview appears.
3. Test one malformed file for each extension and capture the failure behavior.
4. Confirm Preview Pane failure does not hang Explorer.

## Uninstall validation

1. Run `installer/register-preview-handler.ps1 -Unregister`.
2. Confirm the ProgID, CLSID, PreviewHandlers catalog entry, and extension bindings are removed.
3. Confirm Explorer no longer attempts to host the custom Preview Handler.

## Known risk to carry in release notes

- The current repo state was organized on macOS and was not locally verified on Windows.
- The current DLL displays static diagnostics only; animation playback still needs renderer integration.
- Explorer Preview Handlers run in a sensitive shell-hosted environment, so crash behavior must be validated before release.
