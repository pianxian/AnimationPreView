# Windows Web Preview Surface

This directory contains the actual WebView2 renderer surface hosted by the Windows Preview Handler.

## Included files

- `svga-preview.html`
- `pag-preview.html`
- `vap-preview.html`
- `shared-bridge.js`
- `shared-metrics.css`
- `svga-renderer.js`
- `pag-renderer.js`
- `vap-renderer.js`
- `vap-config-parser.js`
- `vendor/svga.min.js`
- `vendor/libpag.min.js`
- `vendor/libpag.wasm`
- `vendor/vap.min.js`

## Intended responsibilities

- receive a file payload from the native Preview Handler
- render `.svga` content
- render `.pag` content
- extract `vapc` metadata and render Tencent VAP `.mp4` content
- fall back to standard video playback for ordinary `.mp4` files
- show useful metadata and error states
- surface renderer state and renderer errors back to the native host

## Dependencies and limits

- The renderer depends on WebView2 Runtime being present on Windows.
- The Preview Handler maps this folder into a virtual host name and loads the entry page from there.
- `.pag` may still move to a native `libpag` integration in the future if stability demands it.

## Current state

The folder now ships with its runtime assets so the Preview Handler can be packaged and installed without any extra download step beyond the Windows-side build itself.
