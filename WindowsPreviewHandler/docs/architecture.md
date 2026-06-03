# Windows Preview Handler Architecture

## Goal

Provide Explorer Preview Pane support for:

- `.svga`
- `.pag`

The current goal of this folder is narrower than a full implementation: make the Windows workstream handoffable, with the right installer and documentation boundaries, without pretending the preview experience is already validated.

## Runtime layers

1. Explorer hosts the Preview Handler in `prevhost.exe`.
2. The in-proc COM DLL accepts a stream or file payload.
3. The handler identifies whether the asset is `.svga` or `.pag`.
4. A renderer host displays the animation or a meaningful fallback state.
5. Installer and release packaging provide deployment and rollback steps.

## Current repository state

- `src/Bandian.PreviewHandler/` contains a native DLL scaffold.
- `PreviewHandler.cpp` only performs extension-based format detection today.
- `dllmain.cpp` is minimal and does not expose the full COM lifecycle required by Explorer.
- `web/` is still a planned host surface, not an implemented runtime dependency.

## Planned rendering strategy

- `.svga`
  A WebView2-hosted HTML renderer is acceptable if startup time and crash isolation are good enough.
- `.pag`
  Long term, a native Windows `libpag` path is preferable for compatibility and rendering stability.

## Packaging boundary

The Windows deliverable should eventually include:

- `BandianPreviewHandler.dll`
- any runtime renderer assets used by the DLL
- install and uninstall scripts
- release notes describing dependencies and known limitations

The placeholder `dist/` directory now reserves that boundary so Windows packaging does not need to be rediscovered later.

## Known implementation gaps

- placeholder GUIDs instead of release GUIDs
- no `DllGetClassObject` or `DllCanUnloadNow`
- no working `IClassFactory`
- no `IPreviewHandler`, `IInitializeWithStream`, `IObjectWithSite`, or `IOleWindow` implementation
- no renderer bridge for `.svga`
- no renderer bridge for `.pag`
- no Windows-side validation logs or screenshots checked into the repo

## Verification expectation

A Windows developer should treat this folder as a structured handoff, not as a verified shipping module. The next concrete milestone is to build the DLL on Windows, validate install and uninstall, then capture Explorer Preview Pane behavior for both file types.
