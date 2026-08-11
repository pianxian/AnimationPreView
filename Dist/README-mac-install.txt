svgapreView macOS Quick Look plugin install notes

Package:
- svgapreView-mac-quicklook-release.zip

What it installs:
- A macOS app that bundles the Finder Quick Look preview extension for `.svga` and `.pag`.

How to install:
1. Unzip `svgapreView-mac-quicklook-release.zip`.
2. Drag `svgapreView.app` into `/Applications`.
3. Open `svgapreView.app` once.
4. Open System Settings > General > Login Items & Extensions > Quick Look.
5. Enable `SVGA Preview` if it is disabled.
6. Go back to Finder, select a `.svga` or `.pag` file, and press the Space key.

If Finder still shows no preview:
1. Confirm that only one copy of `svgapreView.app` is installed.
2. Quit Finder and open it again.
3. Run `qlmanage -r` and `qlmanage -r cache` in Terminal.
4. Try the Space preview again.

Important note about distribution:
- This build is exported from a local environment and is not notarized with an Apple Developer ID.
- On another Mac, Gatekeeper may show an "unidentified developer" warning.
- If that happens, the recipient can right-click the app and choose Open, or remove quarantine manually if they trust the source.

Verified in this build:
- `.svga` Quick Look playback works.
- `.pag` Quick Look playback works.
- The preview shows size, frame rate, and estimated memory in red.
