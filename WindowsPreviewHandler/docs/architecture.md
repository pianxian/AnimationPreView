# Windows Preview Handler Architecture

## Goal

Provide Explorer Preview Pane support for:

- `.svga`
- `.pag`
- Tencent VAP `.mp4`

The implementation takes the WebView2 route for all three formats so the native COM DLL can stay small and reuse the browser-side renderers also used by macOS Quick Look.

## Runtime layers

1. Explorer hosts the Preview Handler in `prevhost.exe`.
2. The in-proc COM DLL accepts a file payload through `IInitializeWithFile`.
3. `PreviewHandler` creates a child window and hands control to `WebViewPreviewHost`.
4. `WebViewPreviewHost` creates the WebView2 environment and controller.
5. `PreviewAssetResolver` locates the installed `web/` directory and a writable WebView2 user-data directory.
6. The DLL posts the selected file bytes to the renderer page as a base64 bootstrap payload.
7. The renderer parses and plays `.svga`, `.pag`, or VAP `.mp4`, then reports state and errors back to the native host.
8. Installer and release packaging provide deployment and rollback steps.

## Current repository state

- `src/Bandian.PreviewHandler/` contains the native DLL COM Preview Handler.
- `dllmain.cpp` exports `DllGetClassObject` and `DllCanUnloadNow`.
- `ClassFactory.cpp` implements `IClassFactory`.
- `PreviewHandler.cpp` implements `IPreviewHandler` / `IInitializeWithFile` / `IObjectWithSite` / `IOleWindow` and owns the Preview Pane window.
- `WebViewPreviewHost.*` manages WebView2 lifecycle, resource mapping, and message bridging.
- `PreviewAssetResolver.*` resolves the install-time renderer files and WebView2 user data directory.
- `web/` contains the renderer pages, shared bridge, styling, VAP MP4 parser, SVGA/PAG/VAP runtimes, and PAG wasm asset.

## Rendering strategy

- `.svga`
  Hosted through WebView2 with the bundled SVGA web runtime.
- `.pag`
  Hosted through WebView2 with the bundled `libpag.min.js` and `libpag.wasm`.
- Tencent VAP `.mp4`
  `vap-config-parser.js` validates MP4 box bounds, extracts JSON from the embedded `vapc` box, and passes it with a Blob URL to Tencent's `video-animation-player`. MP4 files without `vapc` use standard `<video>` playback.

This keeps the Windows implementation aligned with the working Quick Look logic while staying flexible if a future native Windows `libpag` renderer becomes necessary.

## Packaging boundary

The Windows deliverable should eventually include:

- `BandianPreviewHandler.dll`
- `WebView2Loader.dll`
- the `web/` renderer directory
- install and uninstall scripts
- `ThirdPartyNotices.md` and `Tencent-VAP-LICENSE.txt`
- release notes describing dependencies and known limitations

The `dist/` directory now reflects that boundary directly.

## Known implementation gaps

- no Windows-side build verification in this macOS workspace
- no Windows-side validation logs or screenshots checked into the repo
- no native PAG fallback if WebView2 runtime is absent or restricted

## Verification expectation

A Windows developer should treat this folder as a near-shipping implementation that still needs the final Windows build and Explorer smoke test. Build the DLL on Windows, validate install and uninstall, then capture Explorer Preview Pane behavior for all three formats.
