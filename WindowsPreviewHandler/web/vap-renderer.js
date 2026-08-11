import { estimateVAPBytes } from "./memory-estimator.js";

(async function() {
  const bridge = window.BandianPreviewBridge;
  const stage = document.getElementById("stage");
  let player = null;
  let sourceURL = null;

  function dispose() {
    if (player && typeof player.destroy === "function") {
      player.destroy();
    }
    player = null;
    if (sourceURL) {
      URL.revokeObjectURL(sourceURL);
      sourceURL = null;
    }
  }

  window.addEventListener("beforeunload", dispose, { once: true });

  async function playStandardMP4(bytes, fileName) {
    sourceURL = URL.createObjectURL(new Blob([bytes], { type: "video/mp4" }));
    const video = document.createElement("video");
    video.autoplay = true;
    video.controls = true;
    video.loop = true;
    video.muted = true;
    video.playsInline = true;
    const loaded = new Promise((resolve, reject) => {
      video.addEventListener("loadeddata", resolve, { once: true });
      video.addEventListener("error", () => reject(new Error("MP4 视频解码失败")), { once: true });
    });
    video.src = sourceURL;
    stage.appendChild(video);
    await loaded;

    const width = Number(video.videoWidth) || 0;
    const height = Number(video.videoHeight) || 0;
    bridge.setTitle(fileName, "标准 MP4 视频预览（未检测到 Tencent VAP 配置）。");
    bridge.updateMetrics({
      size: { width, height },
      fps: 0,
      frames: 0,
      estimatedMemoryBytes: estimateVAPBytes({
        width,
        height,
        videoWidth: width,
        videoHeight: height,
        payloadBytes: bytes.length
      })
    });
    bridge.setMeta(`${width}×${height} · 标准 MP4`);
    bridge.setProgress("播放中");
    bridge.sendState("standard-mp4-first-frame");
    await video.play();
  }

  try {
    bridge.sendState("startPreview");
    const bootstrap = await bridge.waitForBootstrap();
    bridge.setTitle(bootstrap.fileName, "Windows Explorer Tencent VAP MP4 预览。");
    bridge.setMeta("正在解析 VAP MP4...");
    bridge.setProgress("0%");

    const vapConstructor = window.Vap && window.Vap.default;
    const configParser = window.BandianVAPConfig;
    if (typeof vapConstructor !== "function" || !configParser) {
      throw new Error("Tencent VAP Web 运行时未正确加载");
    }
    bridge.sendState("module-loaded");

    const bytes = bridge.decodeBase64(bootstrap.payloadBase64);
    let config;
    try {
      config = configParser.extractConfiguration(bytes);
    } catch (error) {
      if (error && error.code === "VAP_CONFIG_NOT_FOUND") {
        await playStandardMP4(bytes, bootstrap.fileName);
        return;
      }
      throw error;
    }
    const info = config.info;
    bridge.sendState(`vapc-${info.w}x${info.h}-${info.fps}`);

    sourceURL = URL.createObjectURL(new Blob([bytes], { type: "video/mp4" }));
    let reportedFirstFrame = false;
    const resourceOptions = configParser.makeResourceOptions(config);

    player = new vapConstructor();
    player.play({
      ...resourceOptions,
      container: stage,
      src: sourceURL,
      config,
      width: Number(info.w),
      height: Number(info.h),
      fps: Number(info.fps),
      loop: true,
      mute: true,
      accurate: true,
      type: 1,
      onLoadError(error) {
        dispose();
        bridge.showPlaybackWarning(error || new Error("VAP MP4 视频解码失败"));
      }
    });

    player.on("playing", () => {
      bridge.sendState("player-started");
    });
    player.on("frame", (frameIndex) => {
      const frame = Math.max(0, Number(frameIndex) || 0);
      const totalFrames = Math.max(1, Number(info.f) || 1);
      bridge.setProgress(`${Math.min(100, Math.round((frame / totalFrames) * 100))}%`);
      if (!reportedFirstFrame) {
        reportedFirstFrame = true;
        bridge.sendState("first-frame");
      }
    });
    player.on("ended", () => {
      bridge.setProgress("100%");
    });

    bridge.updateMetrics({
      size: { width: Number(info.w), height: Number(info.h) },
      fps: Number(info.fps),
      frames: Number(info.f),
      estimatedMemoryBytes: estimateVAPBytes({
        width: Number(info.w),
        height: Number(info.h),
        videoWidth: Number(info.videoW),
        videoHeight: Number(info.videoH),
        payloadBytes: bytes.length,
        resources: config.src.length
      })
    });
    bridge.setMeta(`${info.w}×${info.h} · ${info.fps} FPS · ${info.f} 帧`);
    bridge.setProgress("播放中");
  } catch (error) {
    dispose();
    bridge.showPlaybackWarning(error);
  }
})();
