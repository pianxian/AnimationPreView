# Windows Preview Handler

This directory is the Windows Explorer Preview Handler handoff package for:

- `.svga`
- `.pag`

It is organized to be deliverable to a Windows developer now, while being explicit that the implementation has **not been verified on this macOS machine**. The native handler now includes a minimal COM Preview Handler that can display a static status surface; real animation rendering still needs Windows-side integration.

## Delivery status

- Native DLL COM Preview Handler scaffold exists under `src/Bandian.PreviewHandler/`.
- Registration and uninstall script exists under `installer/`.
- Registration, architecture, and packaging notes exist under `docs/`.
- Placeholder release packaging structure exists under `dist/`.
- Explorer Preview Handler wiring for `.svga` and `.pag` is documented consistently and uses stable GUIDs.

## Honest current limitations

- No Windows build or Explorer validation was performed from this workspace.
- No WebView2-based SVGA renderer or native Windows libpag renderer is checked in yet.
- The current DLL is intended to show a static red diagnostic preview, not play animations.
- The install script configures registry state and points Explorer at the DLL, but Windows validation is still required.

## Folder layout

- `src/`
  Native COM Preview Handler source.
- `installer/`
  PowerShell install and uninstall script for Preview Handler registry wiring.
- `docs/`
  Registration, architecture, and packaging notes.
- `dist/`
  Placeholder release layout for a future Windows zip or installer payload.
- `web/`
  Reserved renderer surface for a future WebView2 host.

## Expected Windows dependencies

- Windows 10 or Windows 11
- Explorer Preview Pane enabled
- Visual Studio 2022 with Desktop development with C++
- Windows SDK
- CMake 3.24+
- PowerShell 5.1+ or PowerShell 7+
- WebView2 Runtime for any future HTML-hosted renderer
- Administrator rights for install and uninstall

## Intended build flow on Windows

1. Configure the native project:

```powershell
cmake -S WindowsPreviewHandler -B WindowsPreviewHandler/build -G "Visual Studio 17 2022" -A x64
```

2. Build the DLL:

```powershell
cmake --build WindowsPreviewHandler/build --config Release
```

3. Dry-run registration first:

```powershell
pwsh WindowsPreviewHandler/installer/register-preview-handler.ps1 `
  -InstallRoot "$PWD/WindowsPreviewHandler/build/Release" `
  -PreviewHandlerDll "$PWD/WindowsPreviewHandler/build/Release/BandianPreviewHandler.dll" `
  -WhatIf
```

4. Install for real from an elevated PowerShell:

```powershell
pwsh WindowsPreviewHandler/installer/register-preview-handler.ps1 `
  -InstallRoot "$PWD/WindowsPreviewHandler/build/Release" `
  -PreviewHandlerDll "$PWD/WindowsPreviewHandler/build/Release/BandianPreviewHandler.dll"
```

5. Open Explorer, enable the Preview Pane, then test both `.svga` and `.pag`.

## Uninstall flow

Run from an elevated PowerShell:

```powershell
pwsh WindowsPreviewHandler/installer/register-preview-handler.ps1 -Unregister
```

If Explorer continues to show cached state, restart Explorer or `prevhost.exe` and test again.

## What the installer currently does

- creates direct Preview Handler `ShellEx` mappings for `.svga` and `.pag`
- creates an optional shared ProgID `Bandian.PreviewHandler`
- writes the `CLSID` and `InprocServer32` registry entries
- writes the `AppID` registry entry
- adds the handler name to the system Preview Handlers catalog
- supports dry-run output through `-WhatIf`
- supports uninstall through `-Unregister`

## What it does not do yet

- register additional renderer dependencies such as WebView2 assets
- deploy runtime files beyond the DLL path you provide
- prove Explorer can instantiate the handler on this macOS machine

## Recommended Windows verification checklist

1. Build `BandianPreviewHandler.dll` for `x64`.
2. Confirm the DLL exports `DllGetClassObject` and `DllCanUnloadNow`.
3. Run the install script as Administrator.
4. Verify the expected registry keys from `docs/registration.md`.
5. In Explorer Preview Pane, select one `.svga` file and one `.pag` file.
6. Confirm expected behavior, or capture the Explorer / `prevhost.exe` failure mode.
7. Run uninstall and confirm the registry entries are removed cleanly.

## Handoff files

- `docs/architecture.md`
- `docs/registration.md`
- `docs/release-checklist.md`
- `installer/register-preview-handler.ps1`
- `dist/README.md`
- `web/README.md`
