# Windows Preview Handler

This directory contains the Windows Explorer Preview Handler workstream for:

- `.svga`
- `.pag`

The current repository does not include a Windows-built binary, because this workspace is running on macOS. What it does include is a clearer handoff package so another developer can build and wire the handler on Windows without reverse-engineering the intended layout.

## Current status

- Native Preview Handler DLL structure is scaffolded under `src/Bandian.PreviewHandler/`.
- Format detection placeholders for `.svga` and `.pag` are in place.
- Registration, installer, and browser-host pieces are documented but not yet fully implemented.

This means the Windows side is **not production-ready yet**, but it is now organized as a concrete implementation backlog instead of a vague placeholder.

## Planned architecture

- `src/Bandian.PreviewHandler/`
  Native in-proc COM DLL hosted by Explorer Preview Pane / `prevhost.exe`.
- `installer/`
  PowerShell registration and unregistration scripts.
- `web/`
  Shared HTML / JavaScript preview surface for `WebView2`-based rendering.
- `docs/`
  Architecture notes, registration mapping, and verification checklist.

## Recommended Windows build environment

- Windows 11
- Visual Studio 2022 with:
  - Desktop development with C++
  - Windows 10/11 SDK
- CMake 3.24+
- PowerShell 7+ or Windows PowerShell 5.1
- WebView2 Runtime

## Intended build flow

1. Configure the native DLL:

```powershell
cmake -S WindowsPreviewHandler -B WindowsPreviewHandler/build -G "Visual Studio 17 2022" -A x64
```

2. Build the DLL:

```powershell
cmake --build WindowsPreviewHandler/build --config Release
```

3. Register the Preview Handler on Windows:

```powershell
pwsh WindowsPreviewHandler/installer/register-preview-handler.ps1 `
  -InstallRoot "$PWD/WindowsPreviewHandler/build/Release" `
  -PreviewHandlerDll "$PWD/WindowsPreviewHandler/build/Release/BandianPreviewHandler.dll"
```

4. Open Explorer, enable the Preview Pane, and test `.svga` / `.pag`.

## What is still missing in code

- Real COM exports such as `DllGetClassObject` and `DllCanUnloadNow`
- `IClassFactory` implementation
- `IPreviewHandler`, `IInitializeWithStream`, `IObjectWithSite`, `IOleWindow` implementations
- A rendering host, likely `WebView2`
- A real preview surface for both `.svga` and `.pag`
- A Windows-built distributable

## Handoff checklist

Use the files below as the source of truth for the next Windows implementation step:

- `docs/architecture.md`
- `docs/registration.md`
- `installer/register-preview-handler.ps1`
- `web/README.md`

## Validation checklist on Windows

- `BandianPreviewHandler.dll` builds for `x64`
- COM registration succeeds without manual registry edits
- `.svga` files open in Explorer Preview Pane
- `.pag` files open in Explorer Preview Pane
- Unregister script removes Preview Handler bindings cleanly
