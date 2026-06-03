import Foundation

struct SVGAQuickLookHTMLBuilder {
    let assetLoader: SVGAQuickLookAssetLoader

    func makePreviewHTML(for fileURL: URL) throws -> Data {
        let fileData = try Data(contentsOf: fileURL)
        let encodedData = fileData.base64EncodedString()
        let escapedName = fileURL.lastPathComponent
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "'", with: "\\'")

        let html = """
        <!doctype html>
        <html lang="zh-CN">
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
          </style>
        </head>
        <body>
          <div class="layout">
            <div class="header">
              <h1 class="title">\(escapedName)</h1>
              <p class="subtitle">Quick Look SVGA 预览，空格即可查看动画。</p>
            </div>
            <div class="stage-wrap">
              <div class="stage">
                <canvas id="canvas"></canvas>
              </div>
            </div>
            <div class="footer">
              <div class="pill" id="meta">正在解析…</div>
              <div class="pill" id="progress">0%</div>
            </div>
          </div>
          <script src="index.min.js"></script>
          <script>
            const payload = '\(encodedData)';
            const canvas = document.getElementById('canvas');
            const meta = document.getElementById('meta');
            const progress = document.getElementById('progress');
            const parser = new svga.Parser({
              isDisableWebWorker: true,
              isDisableImageBitmapShim: true
            });
            const player = new svga.Player({
              container: canvas,
              loop: 0,
              fillMode: 'forwards'
            });

            function decodeBase64(base64) {
              const binary = atob(base64);
              const bytes = new Uint8Array(binary.length);
              for (let index = 0; index < binary.length; index += 1) {
                bytes[index] = binary.charCodeAt(index);
              }
              return bytes;
            }

            player.onProcess = () => {
              const percentage = player.totalFrames > 0 ? Math.round(((player.currentFrame + 1) / player.totalFrames) * 100) : 0;
              progress.textContent = `${percentage}%`;
            };

            player.onEnd = () => {
              progress.textContent = '100%';
            };

            (async () => {
              try {
                const bytes = decodeBase64(payload);
                const blob = new Blob([bytes], { type: 'application/octet-stream' });
                const blobURL = URL.createObjectURL(blob);
                const video = await parser.load(blobURL);
                await player.mount(video);
                meta.textContent = `${video.size.width}×${video.size.height} · ${video.fps} FPS · ${video.frames} 帧`;
                player.start();
                URL.revokeObjectURL(blobURL);
              } catch (error) {
                meta.textContent = '预览失败';
                progress.textContent = String(error);
              }
            })();
          </script>
        </body>
        </html>
        """

        guard let data = html.data(using: .utf8) else {
            throw SVGAQuickLookError.htmlEncodingFailed
        }
        return data
    }
}
