# Windows Preview Handler Dist Layout

This directory is a placeholder packaging root for future Windows deliverables.

## Intended contents

- `package/BandianPreviewHandler.dll`
- `package/install.ps1`
- `package/uninstall.ps1`
- `package/README.txt` or release notes
- any renderer assets needed by the final implementation

## Current state

- No Windows binaries are checked in.
- No package has been built from this macOS workspace.
- This directory exists so packaging paths can be agreed on before Windows validation happens.

## Suggested flow

1. Build the DLL on Windows.
2. Copy the DLL and any runtime assets into `dist/package/`.
3. Copy `installer/register-preview-handler.ps1` into the package as both install and uninstall entrypoint documentation.
4. Attach the verification notes from `docs/release-checklist.md`.
