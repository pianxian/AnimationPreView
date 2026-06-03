# Windows Preview Handler Registration

This document describes the registry families that must exist for Explorer Preview Pane to discover the handler.

## Handler identity

- ProgID: `Bandian.PreviewHandler`
- CLSID: placeholder today, must be replaced with a real GUID before shipping
- Formats:
  - `.svga`
  - `.pag`

## Registry families

### 1. File extension to ProgID

Each extension should resolve to the same ProgID:

- `HKCR\.svga` -> default = `Bandian.PreviewHandler`
- `HKCR\.pag` -> default = `Bandian.PreviewHandler`

### 2. ProgID to Preview Handler shell binding

- `HKCR\Bandian.PreviewHandler`
- `HKCR\Bandian.PreviewHandler\ShellEx\{8895B1C6-B41F-4C1C-A562-0D564250836F}`

That `ShellEx` value should point to the Preview Handler CLSID.

### 3. CLSID to in-proc server

- `HKCR\CLSID\{PreviewHandlerCLSID}`
- `HKCR\CLSID\{PreviewHandlerCLSID}\InprocServer32`

Expected values:

- default = full path to `BandianPreviewHandler.dll`
- `ThreadingModel` = `Apartment`

### 4. PreviewHandlers catalog entry

- `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\PreviewHandlers`

Add:

- name = `{PreviewHandlerCLSID}`
- value = `Bandian Preview Handler`

## Expected registration script responsibilities

The installer script should:

- verify that the DLL exists
- register all required registry keys
- support `-WhatIf` style dry run output
- support uninstall / cleanup
- print verification steps

## Expected verification steps

After registration:

1. Open Explorer.
2. Enable Preview Pane.
3. Select a `.svga` file.
4. Select a `.pag` file.
5. Confirm the Preview Pane hosts the custom handler instead of showing a blank area or generic error.

## Important note

The current repo still uses placeholder GUID values in `src/Bandian.PreviewHandler/Guids.h`. Those values must be replaced before any real registration is attempted.
