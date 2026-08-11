# SVGA & PAG PreView

## Project documentation

- [Project knowledge base](Docs/KNOWLEDGE_BASE.md)
- [Code and task index](Docs/INDEX.md)

## macOS

This project builds a macOS Quick Look preview plugin for `.svga`, `.pag`, and Tencent VAP `.mp4` files.

### Build a distributable package

Run:

```bash
./Scripts/package-macos-plugin.sh
```

The packaging script requires a valid `Developer ID Application` or `Apple
Development` code-signing identity. To select one explicitly:

```bash
MACOS_SIGNING_IDENTITY="certificate name or SHA-1" ./Scripts/package-macos-plugin.sh
```

The script rejects ad-hoc signatures because macOS may stop loading an ad-hoc
Quick Look extension after login or reboot.

After the build finishes, the distributable package is generated at:

```bash
./Dist/svgapreView-macOS.zip
```

### Install on another Mac

1. Unzip `svgapreView-macOS.zip`
2. Move `SVGA & PAG PreView.app` to `/Applications`
3. Remove any older copy from `~/Applications`; only one installed copy should remain
4. Open the app once to let macOS register the Quick Look extension
5. Open System Settings > General > Login Items & Extensions > Quick Look
6. Enable `SVGA & PAG PreView Quick Look` if it is disabled
7. In Finder, select a `.svga`, `.pag`, or Tencent VAP `.mp4` file and press the Space key

If Finder still shows an old preview, run:

```bash
qlmanage -r
qlmanage -r cache
```

### Distribution note

For other people's computers, a fully trusted public distribution should use:

- a paid Apple Developer certificate
- Developer ID signing
- notarization

The current package is suitable for local/manual installation and internal testing.

## Windows

The repository also contains a native C++ Explorer Preview Handler under `WindowsPreviewHandler/`. It hosts local SVGA, PAG, and Tencent VAP Web renderers in WebView2 and registers `.svga`, `.pag`, and `.mp4` Preview Pane bindings.

Build and install from an elevated PowerShell on x64 Windows:

```powershell
powershell -ExecutionPolicy Bypass -File .\WindowsPreviewHandler\installer\register-preview-handler.ps1 `
  -InstallDependencies `
  -BuildFromSource
```

Tencent VAP MP4 files are WebGL-composited from their embedded `vapc` metadata. Ordinary MP4 files without VAP metadata fall back to standard video playback. See `WindowsPreviewHandler/README.md` for build, registration, and validation details.
