# PAG Integration Notes

## Current Repository Direction

- `SVGA` preview is active on macOS Quick Look
- `PAG` preview entry points are now wired into the macOS app and extension metadata
- Official PAG web runtime assets are vendored under `SharedPreviewResources/pag/`

## Web Runtime Assets

- [libpag.min.js](/Users/bandian/nawa/svgapreView/SharedPreviewResources/pag/libpag.min.js)
- [libpag.wasm](/Users/bandian/nawa/svgapreView/SharedPreviewResources/pag/libpag.wasm)

## Recommended Product Direction

- macOS: prefer native libpag rendering for final production stability
- Windows: prefer native libpag rendering inside the Preview Handler host
- Shared HTML/Web runtime: useful for experimentation and format-layer reuse
