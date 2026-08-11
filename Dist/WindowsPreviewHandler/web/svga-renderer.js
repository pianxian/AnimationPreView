import { estimateSVGABytes } from "./memory-estimator.js";

(async function() {
  const bridge = window.BandianPreviewBridge;
  const canvas = document.getElementById("canvas");

  try {
    bridge.sendState("startPreview");
    const bootstrap = await bridge.waitForBootstrap();
    bridge.setTitle(bootstrap.fileName, "Windows Explorer SVGA 预览，选中文件即可自动播放。");
    bridge.setMeta("正在解析 SVGA...");
    bridge.setProgress("0%");

    const svgaModule = window.SVGA || window.svga;
    if (!svgaModule) {
      throw new Error("SVGA Web 播放器未正确加载");
    }
    bridge.sendState("module-loaded");

    const parser = new svgaModule.Parser({
      isDisableWebWorker: true,
      isDisableImageBitmapShim: true
    });
    const player = new svgaModule.Player({
      container: canvas,
      loop: 0,
      fillMode: "forwards"
    });

    player.onStart = () => {
      bridge.sendState("player-started");
    };

    player.onProcess = () => {
      const totalFrames = player.totalFrames > 0 ? player.totalFrames : 1;
      const percentage = Math.round(((player.currentFrame + 1) / totalFrames) * 100);
      bridge.setProgress(`${percentage}%`);
    };

    player.onEnd = () => {
      bridge.setProgress("100%");
      bridge.sendState("player-ended");
    };

    const bytes = bridge.decodeBase64(bootstrap.payloadBase64);
    bridge.sendState(`decoded-${bytes.length}`);

    const blob = new Blob([bytes], { type: "application/octet-stream" });
    const sourceURL = URL.createObjectURL(blob);

    try {
      const video = await parser.load(sourceURL);
      await player.mount(video);
      bridge.updateMetrics({
        ...video,
        estimatedMemoryBytes: estimateSVGABytes({
          width: video && video.size ? video.size.width : 0,
          height: video && video.size ? video.size.height : 0,
          fps: video && video.fps ? video.fps : 0,
          frames: video && video.frames ? video.frames : 0,
          payloadBytes: bytes.length
        })
      });
      bridge.setMeta(`${video.size.width}×${video.size.height} · ${video.fps} FPS · ${video.frames} 帧`);
      player.start();
    } finally {
      URL.revokeObjectURL(sourceURL);
    }
  } catch (error) {
    bridge.showError(error);
  }
})();
