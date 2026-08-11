import { estimatePAGBytes } from "./memory-estimator.js";

(async function() {
  const bridge = window.BandianPreviewBridge;
  const canvas = document.getElementById("canvas");

  try {
    bridge.sendState("startPreview");
    bridge.setMeta("等待原生宿主传入文件...");
    bridge.setProgress("0%");

    const bootstrap = await bridge.waitForBootstrap();
    bridge.setTitle(bootstrap.fileName, "Windows Explorer PAG 预览，选中文件即可自动播放。");
    bridge.setMeta("正在初始化 PAG 运行时...");
    bridge.setProgress("初始化");

    await import("./vendor/libpag.min.js");
    const pagModule =
      globalThis.libpag ||
      globalThis.PAG ||
      window.libpag ||
      window.PAG;

    if (!pagModule || typeof pagModule.PAGInit !== "function") {
      throw new Error("PAG Web 运行时未正确加载");
    }
    bridge.sendState("module-loaded");

    const wasmResponse = await fetch("./vendor/libpag.wasm");
    if (!wasmResponse.ok) {
      throw new Error("PAG wasm 加载失败");
    }
    const wasmBinary = await wasmResponse.arrayBuffer();

    bridge.sendState("wasm-loaded");
    const PAG = await pagModule.PAGInit({
      wasmBinary,
      locateFile() {
        return "./vendor/libpag.wasm";
      }
    });

    bridge.sendState("pag-runtime-ready");
    bridge.setMeta("正在解析 PAG...");

    const bytes = bridge.decodeBase64(bootstrap.payloadBase64);
    const buffer = bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength);
    const pagFile = typeof PAG.PAGFile.loadFromBuffer === "function"
      ? PAG.PAGFile.loadFromBuffer(buffer)
      : await PAG.PAGFile.load(buffer);

    if (!pagFile) {
      throw new Error("PAG 文件解析失败");
    }

    bridge.sendState("pag-file-ready");

    const width = pagFile.width();
    const height = pagFile.height();
    const duration = typeof pagFile.duration === "function" ? pagFile.duration() : 0;
    const frameRate = typeof pagFile.frameRate === "function" ? pagFile.frameRate() : 0;
    const frames = frameRate > 0 && duration > 0 ? Math.round((duration / 1000000) * frameRate) : 0;
    const hasVideo = typeof pagFile.numVideos === "function" ? pagFile.numVideos() > 0 : false;

    canvas.width = Math.max(width, 1);
    canvas.height = Math.max(height, 1);
    canvas.style.width = `${Math.max(width, 1)}px`;
    canvas.style.height = `${Math.max(height, 1)}px`;

    const pagView = await PAG.PAGView.init(pagFile, canvas, {
      useScale: false,
      useCanvas2D: true,
      firstFrame: true
    });

    bridge.sendState("pag-view-ready");
    bridge.updateMetrics({
      size: { width, height },
      fps: frameRate,
      frames,
      estimatedMemoryBytes: estimatePAGBytes({
        width,
        height,
        graphicsMemoryBytes: typeof pagView.player?.graphicsMemory === "function"
          ? Number(pagView.player.graphicsMemory()) || 0
          : 0,
        payloadBytes: bytes.length,
        hasVideo
      })
    });
    bridge.setMeta(`${width}×${height} · ${frameRate} FPS · ${frames} 帧`);
    bridge.setProgress("播放中");

    if (typeof pagView.setRepeatCount === "function") {
      pagView.setRepeatCount(0);
    }

    await pagView.play();
    bridge.sendState("player-started");
  } catch (error) {
    bridge.showError(error);
  }
})();
