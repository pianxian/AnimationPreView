import Foundation

struct SVGAQuickLookHTMLBuilder {
    func makePreviewHTML(for fileURL: URL, format: PreviewFormat) throws -> String {
        // Embed the archive directly in HTML so the bundled Web player can parse it without extra file coordination.
        let fileData = try Data(contentsOf: fileURL)
        let encodedData = fileData.base64EncodedString()
        let escapedName = htmlEscaped(fileURL.lastPathComponent)
        let subtitle = format == .svga
            ? QuickLookStrings.svgaSubtitle
            : QuickLookStrings.pagSubtitle
        let localizedValues = [
            "estimatedMemory": QuickLookStrings.estimatedMemory,
            "frameRate": QuickLookStrings.frameRate,
            "frames": QuickLookStrings.frames,
            "pagParseFailed": QuickLookStrings.pagParseFailed,
            "pagRuntimeUnavailable": QuickLookStrings.pagRuntimeUnavailable,
            "parsing": QuickLookStrings.parsing,
            "playing": QuickLookStrings.playing,
            "previewFailed": QuickLookStrings.previewFailed,
            "size": QuickLookStrings.size,
            "svgaRuntimeUnavailable": QuickLookStrings.svgaRuntimeUnavailable,
            "unhandledPromise": QuickLookStrings.unhandledPromise,
            "unknownScriptError": QuickLookStrings.unknownScriptError
        ]
        let localizedData = try JSONSerialization.data(withJSONObject: localizedValues, options: [.sortedKeys])
        let localizedJSON = String(decoding: localizedData, as: UTF8.self)
        let languageCode = Bundle.main.preferredLocalizations.first ?? "en"
        let runtimeScriptTag = try runtimeScriptTag(for: format)
        let bootstrapScript = bootstrapScript(for: format)

        let html = """
        <!doctype html>
        <html lang="\(htmlEscaped(languageCode))">
        <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width, initial-scale=1">
          <title>\(escapedName)</title>
          <style>
            html, body {
              margin: 0;
              width: 100%;
              height: 100%;
              overflow: hidden;
              background:
                radial-gradient(circle at top, rgba(112, 196, 255, 0.16), transparent 36%),
                linear-gradient(180deg, #0d1220 0%, #162131 100%);
              color: white;
              font-family: -apple-system, BlinkMacSystemFont, sans-serif;
            }
            .layout {
              display: grid;
              grid-template-rows: auto 1fr auto;
              width: 100%;
              height: 100%;
            }
            .header {
              padding: 22px 28px 10px;
            }
            .title {
              font-size: 26px;
              font-weight: 700;
              margin: 0;
            }
            .subtitle {
              margin: 8px 0 0;
              opacity: 0.72;
              font-size: 13px;
            }
            .metrics {
              display: flex;
              flex-wrap: wrap;
              gap: 10px;
              margin-top: 14px;
            }
            .metric {
              padding: 8px 12px;
              border-radius: 999px;
              background: rgba(255, 99, 99, 0.12);
              border: 1px solid rgba(255, 99, 99, 0.28);
              color: #ff6b6b;
              font-size: 12px;
              font-weight: 700;
              letter-spacing: 0.01em;
            }
            .stage-wrap {
              padding: 18px 28px;
            }
            .stage {
              width: 100%;
              height: 100%;
              border-radius: 24px;
              background: rgba(255,255,255,0.06);
              border: 1px solid rgba(255,255,255,0.08);
              display: flex;
              align-items: center;
              justify-content: center;
              overflow: hidden;
            }
            canvas {
              width: 100%;
              height: 100%;
            }
            .footer {
              display: flex;
              justify-content: space-between;
              padding: 10px 28px 24px;
              font-size: 12px;
              opacity: 0.8;
            }
            .pill {
              padding: 8px 12px;
              border-radius: 999px;
              background: rgba(255,255,255,0.08);
            }
            .pill.is-error {
              background: rgba(255, 94, 94, 0.18);
              color: #ffd3d3;
            }
          </style>
        </head>
        <body>
          <div class="layout">
            <div class="header">
              <h1 class="title">\(escapedName)</h1>
              <p class="subtitle">\(htmlEscaped(subtitle))</p>
              <div class="metrics">
                <div class="metric" id="metricSize">\(htmlEscaped("\(QuickLookStrings.size): \(QuickLookStrings.parsing)"))</div>
                <div class="metric" id="metricFPS">\(htmlEscaped("\(QuickLookStrings.frameRate): \(QuickLookStrings.parsing)"))</div>
                <div class="metric" id="metricMemory">\(htmlEscaped("\(QuickLookStrings.estimatedMemory): \(QuickLookStrings.parsing)"))</div>
              </div>
            </div>
            <div class="stage-wrap">
              <div class="stage">
                <canvas id="canvas"></canvas>
              </div>
            </div>
            <div class="footer">
              <div class="pill" id="meta">\(htmlEscaped(QuickLookStrings.parsing))</div>
              <div class="pill" id="progress">0%</div>
            </div>
          </div>
          \(runtimeScriptTag)
          <script>
            const strings = \(localizedJSON);
            const payload = '\(encodedData)';
            const canvas = document.getElementById('canvas');
            const meta = document.getElementById('meta');
            const progress = document.getElementById('progress');
            const metricSize = document.getElementById('metricSize');
            const metricFPS = document.getElementById('metricFPS');
            const metricMemory = document.getElementById('metricMemory');
            const consoleProxy = window.console || {
              log() {},
              info() {},
              warn() {},
              error() {}
            };

            window.console = consoleProxy;
            const payloadBytes = decodeBase64(payload);

            function decodeBase64(base64) {
              const binary = atob(base64);
              const bytes = new Uint8Array(binary.length);
              for (let index = 0; index < binary.length; index += 1) {
                bytes[index] = binary.charCodeAt(index);
              }
              return bytes;
            }

            function formatBytes(bytes) {
              const units = ['B', 'KB', 'MB', 'GB'];
              let value = bytes;
              let unitIndex = 0;
              while (value >= 1024 && unitIndex < units.length - 1) {
                value /= 1024;
                unitIndex += 1;
              }
              const precision = value >= 10 || unitIndex === 0 ? 0 : 1;
              return `${value.toFixed(precision)} ${units[unitIndex]}`;
            }

            function estimateSVGABytes({ width = 0, height = 0, frames = 0, fps = 0, payloadBytes = 0 }) {
              const pixelCount = Math.max(width, 0) * Math.max(height, 0);
              const surfaceBytes = pixelCount * 4;
              const liveSurfaceBytes = surfaceBytes * 3;
              const frameCacheWindow = Math.max(1, Math.min(12, fps > 0 ? Math.ceil(fps / 4) : 4));
              const averageFrameCoverage = frames > 0 ? Math.min(0.42, 0.12 + Math.log2(frames + 1) / 20) : 0.18;
              const frameCacheBytes = surfaceBytes * frameCacheWindow * averageFrameCoverage;
              const decodedPayloadBytes = payloadBytes * 2.2;
              const imageDecodeBytes = surfaceBytes * Math.min(1.6, 0.55 + frames / 120);
              return Math.round(liveSurfaceBytes + frameCacheBytes + decodedPayloadBytes + imageDecodeBytes);
            }

            function estimatePAGBytes({ width = 0, height = 0, graphicsMemoryBytes = 0, payloadBytes = 0, hasVideo = false }) {
              const pixelCount = Math.max(width, 0) * Math.max(height, 0);
              const surfaceBytes = pixelCount * 4;

              if (graphicsMemoryBytes > 0) {
                const residentOverheadBytes = surfaceBytes * (hasVideo ? 2.6 : 1.8);
                const decodedPayloadBytes = payloadBytes * 1.35;
                return Math.round(graphicsMemoryBytes + residentOverheadBytes + decodedPayloadBytes);
              }

              const fallbackSurfaceBytes = surfaceBytes * (hasVideo ? 4.6 : 3.2);
              const decodedPayloadBytes = payloadBytes * (hasVideo ? 2.1 : 1.5);
              return Math.round(fallbackSurfaceBytes + decodedPayloadBytes);
            }

            function updateMetrics({ width = 0, height = 0, fps = 0, frames = 0, estimatedRuntimeBytes = 0 }) {
              const safeWidth = Number(width) || 0;
              const safeHeight = Number(height) || 0;
              const safeFPS = Number(fps) || 0;
              const safeFrames = Number(frames) || 0;

              metricSize.textContent = `${strings.size}: ${safeWidth}×${safeHeight}`;
              metricFPS.textContent = `${strings.frameRate}: ${safeFPS} FPS / ${safeFrames} ${strings.frames}`;
              metricMemory.textContent = `${strings.estimatedMemory}: ${formatBytes(estimatedRuntimeBytes)}`;
            }

            function bridgeCall(method, message = '') {
              try {
                if (typeof window !== 'undefined'
                  && window.webkit
                  && window.webkit.messageHandlers) {
                  const handlerMap = {
                    ready: 'previewReady',
                    state: 'previewState',
                    error: 'previewError',
                    console: 'previewConsole'
                  };
                  const handlerName = handlerMap[method];
                  const handler = handlerName ? window.webkit.messageHandlers[handlerName] : null;
                  if (handler && typeof handler.postMessage === 'function') {
                    handler.postMessage(String(message));
                    return true;
                  }
                }

                if (typeof previewBridge !== 'undefined') {
                  if (typeof previewBridge[method] === 'function') {
                    previewBridge[method](String(message));
                    return true;
                  }

                  if (previewBridge.native && typeof previewBridge.native[method] === 'function') {
                    previewBridge.native[method](String(message));
                    return true;
                  }
                }

                return false;
              } catch (_) {
                return false;
              }
            }

            function sendState(type, message = '') {
              if (type === 'ready') {
                bridgeCall('ready', message);
              } else if (type === 'error') {
                bridgeCall('error', message);
              } else {
                bridgeCall('state', message);
              }
            }

            ['log', 'info', 'warn', 'error'].forEach(function(level) {
              const original = consoleProxy[level];
              console[level] = function() {
                try {
                  const text = Array.prototype.slice.call(arguments).map(function(item) {
                    if (typeof item === 'string') return item;
                    try { return JSON.stringify(item); } catch (_) { return String(item); }
                  }).join(' ');
                  bridgeCall('console', '[' + level + '] ' + text);
                } catch (_) {}
                if (original) {
                  original.apply(console, arguments);
                }
              };
            });

            function showError(error) {
              var detail = error && error.message ? error.message : String(error);
              if (error && error.stack) {
                detail += ' | ' + String(error.stack);
              }
              meta.textContent = strings.previewFailed;
              progress.textContent = detail;
              meta.classList.add('is-error');
              progress.classList.add('is-error');
              sendState('error', detail);
            }

            window.addEventListener('error', (event) => {
              const line = event && event.lineno ? ' line:' + event.lineno : '';
              const column = event && event.colno ? ' col:' + event.colno : '';
              const message = event && event.message ? event.message + line + column : strings.unknownScriptError;
              showError(event.error || message);
            });

            window.addEventListener('unhandledrejection', (event) => {
              showError(event.reason || strings.unhandledPromise);
            });

            \(bootstrapScript)

            startPreview().catch(showError);
          </script>
        </body>
        </html>
        """
        return html
    }

    private func htmlEscaped(_ value: String) -> String {
        value
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&#39;")
    }

    private func runtimeScriptTag(for format: PreviewFormat) throws -> String {
        switch format {
        case .svga:
            return #"<script src="index.min.js"></script>"#
        case .pag:
            let runtimeURL = Bundle.main.resourceURL?.appendingPathComponent("libpag.min.js")
            let wasmURL = Bundle.main.resourceURL?.appendingPathComponent("libpag.wasm")

            guard
                let runtimeURL,
                let wasmURL
            else {
                throw SVGAQuickLookError.missingJavaScript
            }

            let runtimeBase64 = try Data(contentsOf: runtimeURL).base64EncodedString()
            let wasmBase64 = try Data(contentsOf: wasmURL).base64EncodedString()

            // libpag contains import.meta, so bootstrap must load this data URL as an ES module.
            return """
            <script>
            window.__bandianPagRuntimeURL = 'data:text/javascript;base64,\(runtimeBase64)';
            window.__bandianPagWasmBase64 = '\(wasmBase64)';
            </script>
            """
        }
    }

    private func bootstrapScript(for format: PreviewFormat) -> String {
        switch format {
        case .svga:
            return svgaBootstrapScript()
        case .pag:
            return pagBootstrapScript()
        }
    }

    private func svgaBootstrapScript() -> String {
        """
        async function startPreview() {
          sendState('state', 'startPreview');
          const svgaModule = window.SVGA || window.svga;
          if (!svgaModule) {
            throw new Error(strings.svgaRuntimeUnavailable);
          }
          sendState('state', 'module-loaded');

          const parser = new svgaModule.Parser({
            isDisableWebWorker: true,
            isDisableImageBitmapShim: true
          });
          const player = new svgaModule.Player({
            container: canvas,
            loop: 0,
            fillMode: 'forwards'
          });
          sendState('state', 'player-created');
          let hasReportedFirstFrame = false;

          player.onStart = () => {
            sendState('state', 'player-started');
          };

          player.onProcess = () => {
            const percentage = player.totalFrames > 0 ? Math.round(((player.currentFrame + 1) / player.totalFrames) * 100) : 0;
            progress.textContent = `${percentage}%`;
            if (!hasReportedFirstFrame) {
              hasReportedFirstFrame = true;
              sendState('state', `first-frame-${player.currentFrame}`);
            }
          };

          player.onEnd = () => {
            progress.textContent = '100%';
            sendState('state', 'player-ended');
          };

          const bytes = decodeBase64(payload);
          sendState('state', `decoded-${bytes.length}`);
          const canUseBlobURL = typeof Blob !== 'undefined'
            && typeof URL !== 'undefined'
            && typeof URL.createObjectURL === 'function';
          const blob = canUseBlobURL ? new Blob([bytes], { type: 'application/octet-stream' }) : null;
          const sourceURL = canUseBlobURL
            ? URL.createObjectURL(blob)
            : `data:application/octet-stream;base64,${payload}`;
          sendState('state', canUseBlobURL ? 'blob-url' : 'data-url');

          try {
            sendState('state', 'parser-load');
            const video = await parser.load(sourceURL);
            sendState('state', 'parser-loaded');
            await player.mount(video);
            sendState('state', 'player-mounted');
            updateMetrics({
              width: video.size.width,
              height: video.size.height,
              fps: video.fps,
              frames: video.frames,
              estimatedRuntimeBytes: estimateSVGABytes({
                width: video.size.width,
                height: video.size.height,
                fps: video.fps,
                frames: video.frames,
                payloadBytes: payloadBytes.length
              })
            });
            meta.textContent = `${video.size.width}×${video.size.height} · ${video.fps} FPS · ${video.frames} ${strings.frames}`;
            player.start();
            sendState('ready', 'mounted');
          } finally {
            if (canUseBlobURL && typeof URL.revokeObjectURL === 'function') {
              URL.revokeObjectURL(sourceURL);
            }
          }
        }
        """
    }

    private func pagBootstrapScript() -> String {
        """
        async function startPreview() {
          sendState('state', 'startPreview');
          await import(window.__bandianPagRuntimeURL);
          const pagModule = globalThis.libpag || globalThis.PAG;
          if (!pagModule || typeof pagModule.PAGInit !== 'function') {
            throw new Error(strings.pagRuntimeUnavailable);
          }
          sendState('state', 'module-loaded');

          const bytes = decodeBase64(payload);
          sendState('state', `decoded-${bytes.length}`);
          const buffer = bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength);
          const wasmBinary = decodeBase64(window.__bandianPagWasmBase64 || '').buffer;
          sendState('state', 'pag-init-start');
          const PAG = await pagModule.PAGInit({
            wasmBinary: wasmBinary,
            locateFile: function() {
              return 'libpag.wasm';
            }
          });
          sendState('state', 'pag-init-ready');

          sendState('state', 'pag-load-start');
          const pagFile = await PAG.PAGFile.load(buffer);
          if (!pagFile) {
            throw new Error(strings.pagParseFailed);
          }
          sendState('state', 'pag-loaded');

          const width = pagFile.width();
          const height = pagFile.height();
          const duration = typeof pagFile.duration === 'function' ? pagFile.duration() : 0;
          const frameRate = typeof pagFile.frameRate === 'function' ? pagFile.frameRate() : 0;
          const frames = frameRate > 0 && duration > 0 ? Math.round(duration / 1_000_000 * frameRate) : 0;
          const hasVideo = typeof pagFile.numVideos === 'function' ? pagFile.numVideos() > 0 : false;
          sendState('state', `pag-metrics-${width}x${height}-${frameRate}-${frames}`);

          canvas.width = width;
          canvas.height = height;

          sendState('state', 'pag-view-init-start');
          const pagView = await PAG.PAGView.init(pagFile, canvas, { useScale: false });
          sendState('state', 'player-mounted');
          updateMetrics({
            width: width,
            height: height,
            fps: frameRate,
            frames: frames,
            estimatedRuntimeBytes: estimatePAGBytes({
              width: width,
              height: height,
              graphicsMemoryBytes: 0,
              payloadBytes: payloadBytes.length,
              hasVideo: hasVideo
            })
          });
          meta.textContent = `${width}×${height} · ${frameRate} FPS · ${frames} ${strings.frames}`;
          progress.textContent = strings.playing;

          sendState('state', 'pag-play-start');
          await pagView.play();
          sendState('state', 'player-started');
          sendState('state', 'first-frame-0');
          sendState('ready', 'mounted');
        }
        """
    }
}
