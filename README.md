# SVGA Preview Plugin

## Project documentation

- [Project knowledge base](Docs/KNOWLEDGE_BASE.md)
- [Code and task index](Docs/INDEX.md)

## macOS

This project builds a macOS Quick Look preview plugin for `.svga` files.

### Build a distributable package

Run:

```bash
./Scripts/package-macos-plugin.sh
```

After the build finishes, the distributable package is generated at:

```bash
./Dist/svgapreView-macOS.zip
```

### Install on another Mac

1. Unzip `svgapreView-macOS.zip`
2. Move `svgapreView.app` to `/Applications` or `~/Applications`
3. Open the app once to let macOS register the Quick Look extension
4. In Finder, select a `.svga` file and press the Space key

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

Windows cannot use the macOS Quick Look extension from this repository.

To support `.svga` preview on Windows, we need a separate implementation based on a Windows Explorer Preview Handler. That is a different codebase and toolchain from Xcode.

Recommended Windows delivery path:

1. Build a Preview Handler in C# or C++
2. Register `.svga` with the handler
3. Ship an installer, usually `MSIX` or `Inno Setup`

If you want, I can continue next and create the Windows version project structure for you.
