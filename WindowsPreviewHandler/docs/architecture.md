# Windows Preview Handler Architecture

## Goal

Provide Explorer Preview Pane support for:

- `.svga`
- `.pag`

The current goal of this folder is narrower than a full animation implementation: make the Windows workstream handoffable, with a minimal COM Preview Handler, installer, and documentation boundaries, without pretending the animated preview experience is already validated.

## Runtime layers

1. Explorer hosts the Preview Handler in `prevhost.exe`.
2. The in-proc COM DLL accepts a stream or file payload.
3. The handler identifies whether the asset is `.svga` or `.pag`.
4. A renderer host displays the animation or a meaningful fallback state.
5. Installer and release packaging provide deployment and rollback steps.

## Current repository state

- `src/Bandian.PreviewHandler/` contains a native DLL COM Preview Handler scaffold.
- `dllmain.cpp` exports `DllGetClassObject` and `DllCanUnloadNow`.
- `ClassFactory.cpp` implements `IClassFactory`.
- `PreviewHandler.cpp` implements a minimal `IPreviewHandler` / `IInitializeWithFile` / `IObjectWithSite` / `IOleWindow` surface and draws static red diagnostic text.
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

- no renderer bridge for `.svga`
- no renderer bridge for `.pag`
- no Windows-side build verification in this macOS workspace
- no Windows-side validation logs or screenshots checked into the repo

## Verification expectation

A Windows developer should treat this folder as a structured handoff with a minimal static Preview Handler, not as a verified animated shipping module. The next concrete milestone is to build the DLL on Windows, validate install and uninstall, then capture Explorer Preview Pane behavior for both file types.
