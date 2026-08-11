(function() {
  const state = {
    bootstrap: null,
    resolveBootstrap: null,
    rejectBootstrap: null,
    statusHydrated: false
  };

  const refs = {};

  function ensureDomReferences() {
    if (!refs.title) {
      initDomReferences();
    }
  }

  function parseIncomingMessage(data) {
    if (typeof data === "string") {
      try {
        return JSON.parse(data);
      } catch (_) {
        return null;
      }
    }

    if (data && typeof data === "object") {
      return data;
    }

    return null;
  }

  function initDomReferences() {
    refs.title = document.getElementById("title");
    refs.subtitle = document.getElementById("subtitle");
    refs.meta = document.getElementById("meta");
    refs.progress = document.getElementById("progress");
    refs.metricSize = document.getElementById("metricSize");
    refs.metricFPS = document.getElementById("metricFPS");
    refs.metricMemory = document.getElementById("metricMemory");
    refs.playbackWarning = document.getElementById("playbackWarning");
    refs.playbackWarningMessage = document.getElementById("playbackWarningMessage");
  }

  function decodeBase64(base64) {
    const binary = atob(base64);
    const bytes = new Uint8Array(binary.length);
    for (let index = 0; index < binary.length; index += 1) {
      bytes[index] = binary.charCodeAt(index);
    }
    return bytes;
  }

  function formatBytes(bytes) {
    const units = ["B", "KB", "MB", "GB"];
    let value = bytes;
    let unitIndex = 0;

    while (value >= 1024 && unitIndex < units.length - 1) {
      value /= 1024;
      unitIndex += 1;
    }

    const precision = value >= 10 || unitIndex === 0 ? 0 : 1;
    return `${value.toFixed(precision)} ${units[unitIndex]}`;
  }

  function updateMetrics(video) {
    ensureDomReferences();
    const width = video && video.size ? video.size.width : 0;
    const height = video && video.size ? video.size.height : 0;
    const fps = video && video.fps ? video.fps : 0;
    const frames = video && video.frames ? video.frames : 0;
    const estimatedRuntimeBytes =
      video && typeof video.estimatedMemoryBytes === "number"
        ? Math.max(0, Math.round(video.estimatedMemoryBytes))
        : 0;

    refs.metricSize.textContent = `尺寸: ${width}×${height}`;
    refs.metricFPS.textContent = `帧率: ${fps} FPS / ${frames} 帧`;
    refs.metricMemory.textContent =
      estimatedRuntimeBytes > 0
        ? `预估内存: ${formatBytes(estimatedRuntimeBytes)}`
        : "预估内存: 解析中";
  }

  function setTitle(title, subtitle) {
    ensureDomReferences();
    refs.title.textContent = title;
    refs.subtitle.textContent = subtitle;
    state.statusHydrated = true;
  }

  function setMeta(message) {
    ensureDomReferences();
    refs.meta.textContent = message;
    state.statusHydrated = true;
  }

  function setProgress(message) {
    ensureDomReferences();
    refs.progress.textContent = message;
    state.statusHydrated = true;
  }

  function clearErrorState() {
    ensureDomReferences();
    refs.meta.classList.remove("is-error");
    refs.progress.classList.remove("is-error");
    refs.meta.classList.remove("is-warning");
    refs.progress.classList.remove("is-warning");
    if (refs.playbackWarning) {
      refs.playbackWarning.hidden = true;
    }
  }

  function sendNative(message) {
    if (
      typeof window !== "undefined" &&
      window.chrome &&
      window.chrome.webview &&
      typeof window.chrome.webview.postMessage === "function"
    ) {
      window.chrome.webview.postMessage(message);
    }
  }

  function showError(error) {
    ensureDomReferences();
    const detail =
      error && error.message ? error.message : String(error || "未知错误");
    refs.meta.textContent = "预览失败";
    refs.progress.textContent = detail;
    refs.meta.classList.add("is-error");
    refs.progress.classList.add("is-error");
    sendNative(`error:${detail}`);
  }

  function showPlaybackWarning(error) {
    ensureDomReferences();
    const stage = document.getElementById("stage");
    if (stage && stage.classList.contains("has-playback-warning")) {
      return;
    }

    const detail =
      error && error.message ? error.message : String(error || "未知错误");
    if (stage) {
      stage.classList.add("has-playback-warning");
    }
    if (refs.playbackWarning && refs.playbackWarningMessage) {
      refs.playbackWarningMessage.textContent =
        `文件可能已损坏、编码不受支持，或 VAP 元数据无效。错误详情：${detail}`;
      refs.playbackWarning.hidden = false;
    }
    refs.meta.textContent = "MP4 播放警告";
    refs.progress.textContent = "无法播放";
    refs.meta.classList.add("is-warning");
    refs.progress.classList.add("is-warning");
    sendNative(`error:MP4 playback failed: ${detail}`);
  }

  function handleBootstrap(bootstrap) {
    if (!bootstrap || bootstrap.type !== "preview-bootstrap") {
      return;
    }

    state.bootstrap = bootstrap;
    if (state.resolveBootstrap) {
      state.resolveBootstrap(bootstrap);
      state.resolveBootstrap = null;
      state.rejectBootstrap = null;
    }
  }

  function waitForBootstrap() {
    if (state.bootstrap) {
      return Promise.resolve(state.bootstrap);
    }

    return new Promise((resolve, reject) => {
      state.resolveBootstrap = resolve;
      state.rejectBootstrap = reject;

      window.setTimeout(() => {
        if (!state.bootstrap && state.rejectBootstrap) {
          state.rejectBootstrap(new Error("Native preview payload timed out."));
          state.resolveBootstrap = null;
          state.rejectBootstrap = null;
        }
      }, 10000);
    });
  }

  window.addEventListener("error", (event) => {
    const line = event && event.lineno ? ` line:${event.lineno}` : "";
    const column = event && event.colno ? ` col:${event.colno}` : "";
    const message = event && event.message ? `${event.message}${line}${column}` : "未知脚本错误";
    if (document.getElementById("playbackWarning")) {
      showPlaybackWarning(event.error || message);
    } else {
      showError(event.error || message);
    }
  });

  window.addEventListener("unhandledrejection", (event) => {
    if (document.getElementById("playbackWarning")) {
      showPlaybackWarning(event.reason || "Promise 未处理异常");
    } else {
      showError(event.reason || "Promise 未处理异常");
    }
  });

  document.addEventListener("DOMContentLoaded", () => {
    initDomReferences();
    clearErrorState();
    if (!state.statusHydrated) {
      setMeta("等待原生宿主传入文件...");
      setProgress("0%");
      state.statusHydrated = false;
    }
  });

  if (
    typeof window !== "undefined" &&
    window.chrome &&
    window.chrome.webview &&
    typeof window.chrome.webview.addEventListener === "function"
  ) {
    window.chrome.webview.addEventListener("message", (event) => {
      handleBootstrap(parseIncomingMessage(event.data));
    });
  }

  window.BandianPreviewBridge = {
    decodeBase64,
    updateMetrics,
    waitForBootstrap,
    setTitle,
    setMeta,
    setProgress,
    clearErrorState,
    showError,
    showPlaybackWarning,
    sendState(message) {
      sendNative(`state:${message}`);
    }
  };

  sendNative("state:bridge-ready");
})();
