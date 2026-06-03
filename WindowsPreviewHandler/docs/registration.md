# Windows Preview Handler Registration

This document describes the registry state required for Explorer Preview Pane to discover a custom Preview Handler for both `.svga` and `.pag`.

## Scope

- shared ProgID: `Bandian.PreviewHandler`
- supported extensions: `.svga`, `.pag`
- current CLSID in repo: `{00000000-0000-0000-0000-000000000001}`

The CLSID above is a placeholder from the scaffold and should be replaced before any real release.

## Registry mapping overview

Explorer Preview Handlers are discovered through four registry families:

1. extension to ProgID
2. ProgID to Preview Handler shell binding
3. CLSID to in-proc COM server
4. machine-level Preview Handlers catalog

## Required keys

### 1. File extension to ProgID

Both extensions should point to the same ProgID:

- `HKCR\.svga` default = `Bandian.PreviewHandler`
- `HKCR\.pag` default = `Bandian.PreviewHandler`

### 2. ProgID to Preview Handler binding

The Preview Pane shell extension slot is:

- `{8895B1C6-B41F-4C1C-A562-0D564250836F}`

Required keys:

- `HKCR\Bandian.PreviewHandler`
- `HKCR\Bandian.PreviewHandler\ShellEx\{8895B1C6-B41F-4C1C-A562-0D564250836F}`

Expected values:

- `HKCR\Bandian.PreviewHandler` default = `Bandian Preview Handler`
- `HKCR\Bandian.PreviewHandler\ShellEx\{8895B1C6-B41F-4C1C-A562-0D564250836F}` default = `{PreviewHandlerCLSID}`

### 3. CLSID to in-proc server

Required keys:

- `HKCR\CLSID\{PreviewHandlerCLSID}`
- `HKCR\CLSID\{PreviewHandlerCLSID}\InprocServer32`

Expected values:

- `HKCR\CLSID\{PreviewHandlerCLSID}` default = `Bandian Preview Handler`
- `HKCR\CLSID\{PreviewHandlerCLSID}\InprocServer32` default = full path to `BandianPreviewHandler.dll`
- `HKCR\CLSID\{PreviewHandlerCLSID}\InprocServer32\ThreadingModel` = `Apartment`

### 4. Preview Handlers catalog entry

Required key:

- `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\PreviewHandlers`

Expected value:

- name = `{PreviewHandlerCLSID}`
- value = `Bandian Preview Handler`

## Install script responsibilities

`installer/register-preview-handler.ps1` currently aims to:

- require Administrator rights
- verify the DLL path exists for install mode
- write the registry keys for both `.svga` and `.pag`
- remove those keys in uninstall mode
- support dry-run logging through `-WhatIf`
- keep the implementation honest by stating that the current DLL is still incomplete

## Install command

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

```powershell
pwsh WindowsPreviewHandler/installer/register-preview-handler.ps1 -Unregister
```

## Verification checklist on Windows

1. Confirm the registry values above exist after install.
2. Open Explorer and enable the Preview Pane.
3. Select a `.svga` file and observe whether Explorer attempts to host the custom handler.
4. Select a `.pag` file and observe whether Explorer attempts to host the custom handler.
5. If Preview Pane state looks stale, restart Explorer or `prevhost.exe`.
6. Run uninstall and confirm both extension bindings and CLSID entries are removed.

## Known limitations

- This repository has not verified the install flow on a real Windows machine yet.
- A correct registry layout is necessary but not sufficient; Explorer still requires a valid COM Preview Handler implementation.
- Overwriting `HKCR\.svga` or `HKCR\.pag` can replace an existing app association, so validate team expectations before broad rollout.
