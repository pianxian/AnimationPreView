# Windows Preview Handler

This directory is the Windows Explorer Preview Handler handoff package for:

- `.svga`
- `.pag`
- Tencent VAP `.mp4`

It includes a native COM Preview Handler that hosts bundled WebView2 renderers for all three formats, plus install and package scripts that deploy the renderer assets with the DLL. The implementation still has one honest limitation: it has **not been verified inside Explorer on a real Windows machine from this macOS workspace**.

## Delivery status

- Native DLL COM Preview Handler exists under `src/Bandian.PreviewHandler/`.
- The handler now creates a WebView2 child surface inside Explorer Preview Pane.
- `.svga` uses the bundled Web SVGA player.
- `.pag` uses the bundled `libpag` web runtime and local wasm asset.
- Tencent VAP `.mp4` extracts embedded `vapc` metadata and uses Tencent's bundled WebGL player; ordinary MP4 falls back to standard video playback.
- Registration and uninstall script exists under `installer/`.
- Registration, architecture, and packaging notes exist under `docs/`.
- Release packaging script now stages the DLL, source files, `web/` assets, and `WebView2Loader.dll`.
- Explorer Preview Handler wiring for `.svga`, `.pag`, and `.mp4` is documented consistently and uses stable GUIDs.
- A vendored WebView2 SDK slice is checked in under `Vendor/WebView2Sdk/` so Windows builds do not need to rediscover headers and loader binaries.

## Honest current limitations

- No Windows build or Explorer validation was performed from this workspace.
- The playback implementation now exists, but it still needs a real Windows build and Explorer smoke test before it can be called production-verified.
- The install script validates the payload layout and points Explorer at the DLL, but Windows validation is still required.

## Folder layout

- `src/`
  Native COM Preview Handler source.
- `installer/`
  PowerShell install and uninstall script for Preview Handler registry wiring.
- `docs/`
  Registration, architecture, and packaging notes.
- `dist/`
  Release layout used by the packaging script.
- `web/`
  Actual WebView2 renderer pages, bridge code, styling, and bundled player runtimes.

## Expected Windows dependencies

- Windows 10 or Windows 11
- Explorer Preview Pane enabled
- Visual Studio 2022 with Desktop development with C++
- Windows SDK
- CMake 3.24+
- PowerShell 5.1+ or PowerShell 7+
- WebView2 Runtime for the hosted renderer
- Administrator rights for install and uninstall

## Intended build flow on Windows

1. Easiest path: just double-click [install-preview-handler.cmd](/Users/bandian/nawa/svgapreView/WindowsPreviewHandler/install-preview-handler.cmd)

That launcher will:

- request Administrator permission automatically
- install missing Visual Studio Build Tools when needed
- install missing Evergreen WebView2 Runtime when needed
- download a local WebView2 SDK copy when the `Vendor/` folder is not present
- build the DLL from source
- register the Preview Handler
- keep the console window open so any error stays visible

2. PowerShell one-shot path if you prefer commands:

```powershell
powershell -ExecutionPolicy Bypass -File .\installer\register-preview-handler.ps1 `
  -InstallDependencies `
  -BuildFromSource
```

Run that command from inside the `WindowsPreviewHandler` directory in an elevated PowerShell. The script will:

- install Visual Studio Build Tools when missing
- install Evergreen WebView2 Runtime when missing
- locate CMake
- configure and build the DLL
- register the Preview Handler

The Build Tools step now runs in `passive` mode so Windows can show the official installer progress and any blocking error instead of failing silently.

3. Manual build path if the environment is already prepared:

Configure the native project:

```powershell
cmake -S WindowsPreviewHandler -B WindowsPreviewHandler/build -G "Visual Studio 17 2022" -A x64
```

4. Build the DLL:

```powershell
cmake --build WindowsPreviewHandler/build --config Release
```

5. Build copies `web/` and `WebView2Loader.dll` next to the DLL automatically. Dry-run registration first:

```powershell
pwsh WindowsPreviewHandler/installer/register-preview-handler.ps1 `
  -InstallRoot "$PWD/WindowsPreviewHandler/build/Release" `
  -PreviewHandlerDll "$PWD/WindowsPreviewHandler/build/Release/BandianPreviewHandler.dll" `
  -WhatIf
```

6. Install for real from an elevated PowerShell:

```powershell
pwsh WindowsPreviewHandler/installer/register-preview-handler.ps1 `
  -InstallRoot "$PWD/WindowsPreviewHandler/build/Release" `
  -PreviewHandlerDll "$PWD/WindowsPreviewHandler/build/Release/BandianPreviewHandler.dll"
```

7. Open Explorer, enable the Preview Pane, then test `.svga`, `.pag`, and Tencent VAP `.mp4`.
8. If Explorer shows a blank preview, install the Evergreen WebView2 Runtime and restart Explorer.

## Uninstall flow

Fastest path: double-click [uninstall-preview-handler.cmd](/Users/bandian/nawa/svgapreView/WindowsPreviewHandler/uninstall-preview-handler.cmd)

Or run from an elevated PowerShell:

```powershell
pwsh WindowsPreviewHandler/installer/register-preview-handler.ps1 -Unregister
```

If Explorer continues to show cached state, restart Explorer or `prevhost.exe` and test again.

## What the installer currently does

- creates direct Preview Handler `ShellEx` mappings for `.svga`, `.pag`, and `.mp4`
- creates an optional shared ProgID `Bandian.PreviewHandler`
- can install missing Visual Studio Build Tools and Evergreen WebView2 Runtime through `-InstallDependencies`
- can download a local WebView2 SDK copy for standalone installs
- can configure and build the DLL through `-BuildFromSource`
- writes the `CLSID` and `InprocServer32` registry entries
- binds the handler CLSID to the system `Prevhost.exe` AppID
- adds the handler name to the system Preview Handlers catalog
- supports dry-run output through `-WhatIf`
- supports uninstall through `-Unregister`

## What it still does not prove yet

- that the DLL builds cleanly on a real Windows compiler from end to end
- that Explorer can instantiate the handler on this macOS machine
- that the Preview Pane remains stable across malformed files and process restarts

## Shareable package

If you want to hand the Windows preview tool to someone else before you have a prebuilt DLL, package the whole `WindowsPreviewHandler` folder or run `installer/prepare-release.ps1` after a Windows build. The staged package now keeps:

- `CMakeLists.txt`
- `src/`
- `installer/`
- `web/`
- `install-preview-handler.cmd`
- `uninstall-preview-handler.cmd`

That means the recipient can still double-click install and let the script build locally.

## Recommended Windows verification checklist

1. Build `BandianPreviewHandler.dll` for `x64`.
2. Confirm the DLL exports `DllGetClassObject` and `DllCanUnloadNow`.
3. Run the install script as Administrator.
4. Verify the expected registry keys from `docs/registration.md`.
5. In Explorer Preview Pane, select one `.svga` file and confirm the animation starts automatically.
6. In Explorer Preview Pane, select one `.pag` file and confirm the animation starts automatically.
7. Select one Tencent VAP `.mp4` and confirm the composed transparent animation appears instead of the split RGB/alpha source video.
8. Select one ordinary `.mp4` and confirm standard video fallback works.
9. If Explorer still reports that the file cannot be previewed, inspect `%LOCALAPPDATA%\BandianPreviewHandler\BandianPreviewHandler.log`.
10. Run uninstall and confirm the registry entries are removed cleanly.

## Handoff files

- `docs/architecture.md`
- `docs/registration.md`
- `docs/release-checklist.md`
- `installer/register-preview-handler.ps1`
- `dist/README.md`
- `web/README.md`
