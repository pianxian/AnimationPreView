# Windows Web Preview Surface

This directory is reserved for the shared renderer that a future Windows Preview Handler can host through `WebView2`.

## Planned files

- `svga-preview.html`
- `pag-preview.html`
- `shared-bridge.js`
- `shared-metrics.css`

## Expected responsibilities

- load a file payload supplied by the native Preview Handler
- render `.svga` and `.pag`
- display metrics:
  - size
  - frame rate
  - estimated memory usage
- surface errors back to the native host

## Why this folder exists

The macOS Quick Look extension already proved that a lightweight HTML renderer is a practical fit for animation previews. On Windows, the equivalent path is to host a small HTML surface inside `WebView2` rather than writing a custom GPU player UI from scratch.

## Current state

No actual renderer files are checked in yet. This folder is here to lock the intended responsibility boundary before the Windows implementation continues.
