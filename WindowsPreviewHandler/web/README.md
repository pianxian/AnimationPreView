# Windows Web Preview Surface

This directory is reserved for a future shared renderer that the Windows Preview Handler may host through `WebView2`.

## Intended files

- `svga-preview.html`
- `pag-preview.html`
- `shared-bridge.js`
- `shared-metrics.css`

## Intended responsibilities

- receive a file payload from the native Preview Handler
- render `.svga` content
- render `.pag` content, if the team chooses an HTML-hosted strategy for that format
- show useful metadata and error states
- surface renderer errors back to the native host

## Dependencies and limits

- Any HTML-hosted implementation will depend on WebView2 Runtime being present on Windows.
- This folder does not yet contain a production renderer.
- `.pag` may still move to a native `libpag` integration instead of WebView2 if stability demands it.

## Current state

The folder is intentionally empty of runtime assets today. It exists to keep the delivery boundary explicit while the native Preview Handler remains unverified on Windows.
