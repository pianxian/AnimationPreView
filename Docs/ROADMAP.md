# Preview Plugin Roadmap

## Current

- macOS SVGA Quick Look preview is implemented
- macOS distributable package is generated

## Next Targets

1. Windows `.svga` Explorer Preview Handler
2. macOS `.pag` Quick Look preview
3. Windows `.pag` Explorer Preview Handler

## Delivery Strategy

- Reuse a shared web preview layer whenever the format has a supported web runtime
- Keep macOS and Windows packaging independent
- Treat Explorer Preview Handler as a separate Windows product line
