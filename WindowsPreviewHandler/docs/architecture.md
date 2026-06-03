# Windows Preview Handler Architecture

## Goal

Provide Explorer Preview Pane support for:

- `.svga`
- `.pag`

## Layers

1. COM Preview Handler shell
2. File format detection and stream ingestion
3. Native or embedded web renderer per format
4. Installer and registry registration

## Planned Rendering Strategy

- `SVGA`: shared HTML preview surface is acceptable
- `PAG`: prefer native libpag on Windows for long-term stability
- Keep shared resources in `SharedPreviewResources/`
