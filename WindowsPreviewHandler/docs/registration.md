# Windows Preview Handler Registration

This document describes the registry state required for Explorer Preview Pane to discover a custom Preview Handler for `.svga`, `.pag`, and `.mp4`.

## Scope

- shared ProgID: `Bandian.PreviewHandler`
- supported extensions: `.svga`, `.pag`, `.mp4`
- current CLSID in repo: `{D5875B64-6C54-4841-A5F8-CF5A68320019}`
- host AppID in repo: `{6D2B5079-2F0B-48DD-AB7F-97CEC514D30B}` (`Prevhost.exe`)

## Registry mapping overview

Explorer Preview Handlers are discovered through four registry families:

1. extension to Preview Handler shell binding
2. optional ProgID to Preview Handler shell binding
3. CLSID to in-proc COM server
4. machine-level Preview Handlers catalog

## Required keys

### 1. File extension Preview Handler binding

The installer writes direct ShellEx bindings under `HKLM\SOFTWARE\Classes`, which is the machine-level physical location behind the merged `HKCR` view:

- `HKLM\SOFTWARE\Classes\.svga\ShellEx\{8895B1C6-B41F-4C1C-A562-0D564250836F}` default = `{D5875B64-6C54-4841-A5F8-CF5A68320019}`
- `HKLM\SOFTWARE\Classes\.pag\ShellEx\{8895B1C6-B41F-4C1C-A562-0D564250836F}` default = `{D5875B64-6C54-4841-A5F8-CF5A68320019}`
- `HKLM\SOFTWARE\Classes\.mp4\ShellEx\{8895B1C6-B41F-4C1C-A562-0D564250836F}` default = `{D5875B64-6C54-4841-A5F8-CF5A68320019}`

### 2. ProgID to Preview Handler binding

The Preview Pane shell extension slot is:

- `{8895B1C6-B41F-4C1C-A562-0D564250836F}`

Required keys:

- `HKLM\SOFTWARE\Classes\Bandian.PreviewHandler`
- `HKLM\SOFTWARE\Classes\Bandian.PreviewHandler\ShellEx\{8895B1C6-B41F-4C1C-A562-0D564250836F}`

Expected values:

- `HKLM\SOFTWARE\Classes\Bandian.PreviewHandler` default = `Bandian Preview Handler`
- `HKLM\SOFTWARE\Classes\Bandian.PreviewHandler\ShellEx\{8895B1C6-B41F-4C1C-A562-0D564250836F}` default = `{PreviewHandlerCLSID}`

### 3. CLSID to in-proc server

Required keys:

- `HKLM\SOFTWARE\Classes\CLSID\{PreviewHandlerCLSID}`
- `HKLM\SOFTWARE\Classes\CLSID\{PreviewHandlerCLSID}\InprocServer32`

Expected values:

- `HKLM\SOFTWARE\Classes\CLSID\{PreviewHandlerCLSID}` default = `Bandian Preview Handler`
- `HKLM\SOFTWARE\Classes\CLSID\{PreviewHandlerCLSID}\AppID` = `{6D2B5079-2F0B-48DD-AB7F-97CEC514D30B}`
- `HKLM\SOFTWARE\Classes\CLSID\{PreviewHandlerCLSID}\DisableLowILProcessIsolation` = `1`
- `HKLM\SOFTWARE\Classes\CLSID\{PreviewHandlerCLSID}\InprocServer32` default = full path to `BandianPreviewHandler.dll`
- `HKLM\SOFTWARE\Classes\CLSID\{PreviewHandlerCLSID}\InprocServer32\ThreadingModel` = `Apartment`

### 5. Preview Handlers catalog entry

Required key:

- `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\PreviewHandlers`

Expected value:

- name = `{PreviewHandlerCLSID}`
- value = `Bandian Preview Handler`

## Install script responsibilities

`installer/register-preview-handler.ps1` currently aims to:

- require Administrator rights
- optionally install missing Visual Studio Build Tools and Evergreen WebView2 Runtime
- optionally download a local WebView2 SDK copy when `Vendor/WebView2Sdk` is absent
- optionally build `BandianPreviewHandler.dll` from source
- verify the DLL path exists for install mode
- verify `web/` renderer assets exist for install mode
- verify `WebView2Loader.dll` exists next to the DLL
- write the registry keys for `.svga`, `.pag`, and `.mp4`
- bind the CLSID to the system `Prevhost.exe` AppID
- remove those keys in uninstall mode
- support dry-run logging through `-WhatIf`
- remind the operator that WebView2 Runtime may still need to be installed machine-wide

## Install command

Fastest path from Explorer:

- double-click `install-preview-handler.cmd`

One-shot install from an elevated PowerShell inside `WindowsPreviewHandler/`:

```powershell
powershell -ExecutionPolicy Bypass -File .\installer\register-preview-handler.ps1 `
  -InstallDependencies `
  -BuildFromSource
```

If Visual Studio Build Tools cannot be installed, the script now prints the newest `dd_*` setup logs from `%TEMP%` so the machine-specific installer failure can be diagnosed quickly.

Direct register command after a manual build:

```powershell
pwsh WindowsPreviewHandler/installer/register-preview-handler.ps1 `
  -InstallRoot "$PWD/WindowsPreviewHandler/build/Release" `
  -PreviewHandlerDll "$PWD/WindowsPreviewHandler/build/Release/BandianPreviewHandler.dll"
```

## Dry-run command

```powershell
pwsh WindowsPreviewHandler/installer/register-preview-handler.ps1 `
  -InstallRoot "$PWD/WindowsPreviewHandler/build/Release" `
  -PreviewHandlerDll "$PWD/WindowsPreviewHandler/build/Release/BandianPreviewHandler.dll" `
  -WhatIf
```

## Uninstall command

Double-click from Explorer:

- `uninstall-preview-handler.cmd`

```powershell
pwsh WindowsPreviewHandler/installer/register-preview-handler.ps1 -Unregister
```

## Verification checklist on Windows

1. Confirm the registry values above exist after install.
2. Open Explorer and enable the Preview Pane.
3. Select a `.svga` file and confirm the animation preview appears.
4. Select a `.pag` file and confirm the animation preview appears.
5. Select a Tencent VAP `.mp4` and confirm the alpha-composited animation preview appears.
6. Select an ordinary `.mp4` and confirm standard video fallback appears.
7. If Preview Pane still says it cannot preview the file, inspect `%LOCALAPPDATA%\BandianPreviewHandler\BandianPreviewHandler.log`.
8. If Preview Pane state looks stale, restart Explorer or `prevhost.exe`.
9. Run uninstall and confirm all extension bindings and CLSID entries are removed.

## Known limitations

- This repository has not verified the install flow on a real Windows machine yet.
- The current COM implementation now depends on the bundled `web/` directory and `WebView2Loader.dll`.
- The installer does not replace each extension's default file association, but `.mp4` Preview Handler registration supersedes the existing preview provider. The standard-video fallback must be validated before broad rollout.
