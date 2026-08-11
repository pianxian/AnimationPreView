#!/usr/bin/env node
import fs from "node:fs/promises";
import path from "node:path";
import { createRequire } from "node:module";
import { fileURLToPath } from "node:url";

const __filename = fileURLToPath(import.meta.url);
const require = createRequire(import.meta.url);
const { chromium } = require("playwright");
const rootDir = path.resolve(path.dirname(__filename), "..");
const outDir = path.join(rootDir, "Dist", "AppStoreScreenshots");
const iconPath = path.join(rootDir, "HostApp", "Assets.xcassets", "AppIcon.appiconset", "icon_512x512@2x.png");
const chromePath = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";
const WIDTH = 2880;
const HEIGHT = 1800;

const samples = {
  svga: {
    name: "achievement_trophy.svga",
    format: "SVGA",
    size: "3.2 MB",
    fps: "24 FPS",
    frames: "96 frames",
    updated: "Today, 10:42 AM",
    colorA: "#28C76F",
    colorB: "#FFCC4D",
  },
  pag: {
    name: "charm_top1_anim.pag",
    format: "PAG",
    size: "392 KB",
    fps: "30 FPS",
    frames: "120 frames",
    updated: "Today, 11:18 AM",
    colorA: "#8B5CF6",
    colorB: "#06B6D4",
  },
  vap: {
    name: "celebration_vap.mp4",
    format: "VAP MP4",
    size: "1.8 MB",
    fps: "30 FPS",
    frames: "90 frames",
    updated: "Today, 11:36 AM",
    colorA: "#F43F5E",
    colorB: "#22C55E",
  },
};

const screenshotSpecs = [
  {
    file: "01-animation-format-preview.png",
    title: "Preview SVGA, PAG & VAP animations",
    subtitle: "Open animation assets on macOS without importing them into a project.",
    mode: "app",
    primary: samples.pag,
    accent: "#3B82F6",
  },
  {
    file: "02-finder-quick-look.png",
    title: "Use Quick Look directly from Finder",
    subtitle: "Select a .svga, .pag, or VAP .mp4 file and review it in place.",
    mode: "finder",
    primary: samples.svga,
    accent: "#10B981",
  },
  {
    file: "03-drag-drop-review.png",
    title: "Drag, drop, and inspect files",
    subtitle: "Check format, file size, and modification details while previewing.",
    mode: "drop",
    primary: samples.svga,
    accent: "#F59E0B",
  },
  {
    file: "04-mixed-format-workflow.png",
    title: "Built for mixed animation libraries",
    subtitle: "Review SVGA, PAG, and VAP assets in one lightweight macOS workflow.",
    mode: "library",
    primary: samples.pag,
    accent: "#EC4899",
  },
  {
    file: "05-local-macos-utility.png",
    title: "A focused local preview utility",
    subtitle: "Designed for designers and developers who need fast asset checks.",
    mode: "utility",
    primary: samples.pag,
    accent: "#14B8A6",
  },
];

await fs.mkdir(outDir, { recursive: true });
const iconData = await fs.readFile(iconPath, "base64");

function escapeHtml(value) {
  return String(value)
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;");
}

function metric(label, value) {
  return `<div class="metric"><span>${escapeHtml(label)}</span><strong>${escapeHtml(value)}</strong></div>`;
}

function previewStage(sample, variant = "full") {
  const compact = variant === "compact";
  return `
    <div class="stage ${compact ? "compact" : ""}" style="--asset-a:${sample.colorA};--asset-b:${sample.colorB};">
      <div class="stage-grid"></div>
      <div class="animation-mark">
        <div class="orb orb-a"></div>
        <div class="orb orb-b"></div>
        <div class="ring"></div>
        <div class="spark s1"></div>
        <div class="spark s2"></div>
        <div class="spark s3"></div>
        <div class="format-chip">${escapeHtml(sample.format)}</div>
      </div>
      <div class="timeline">
        <div class="timeline-fill"></div>
      </div>
    </div>
  `;
}

function appWindow(sample, options = {}) {
  const drop = options.drop ?? false;
  const library = options.library ?? false;
  return `
    <section class="mac-window app-window ${drop ? "is-drop" : ""}">
      <div class="titlebar">
        <div class="traffic"><span></span><span></span><span></span></div>
        <div class="titlebar-title">SVGA &amp; PAG PreView</div>
        <div class="toolbar-icons">
          <div class="tool-icon folder"></div>
          <div class="tool-icon reveal"></div>
          <div class="tool-icon close"></div>
        </div>
      </div>
      <div class="app-body">
        <aside class="inspector">
          <div class="brand-row">
            <img src="data:image/png;base64,${iconData}" alt="">
            <div>
              <h3>SVGA &amp; PAG PreView</h3>
              <p>SVGA + PAG + VAP MP4</p>
            </div>
          </div>
          ${metric("Format", sample.format)}
          ${metric("Size", sample.size)}
          ${metric("Frame Rate", sample.fps)}
          ${metric("Modified", sample.updated)}
          <div class="file-name">${escapeHtml(sample.name)}</div>
        </aside>
        <main class="workspace">
          ${library ? assetLibrary() : previewStage(sample)}
          ${drop ? `<div class="drop-ring"><span>Drop animation file</span></div>` : ""}
        </main>
      </div>
    </section>
  `;
}

function finderWindow(sample) {
  const files = [
    ["achievement_trophy.svga", "SVGA"],
    ["lucky_bag_open.svga", "SVGA"],
    ["charm_top1_anim.pag", "PAG"],
    ["loot_box_banner.pag", "PAG"],
    ["room_music_card.pag", "PAG"],
    ["celebration_vap.mp4", "VAP"],
    ["live.svga", "SVGA"],
  ];

  return `
    <section class="finder-wrap">
      <div class="mac-window finder">
        <div class="titlebar">
          <div class="traffic"><span></span><span></span><span></span></div>
          <div class="titlebar-title">Assets</div>
        </div>
        <div class="finder-body">
          <aside class="finder-sidebar">
            <span class="side-active">Animations</span>
            <span>Downloads</span>
            <span>Projects</span>
          </aside>
          <div class="file-grid">
            ${files.map(([name, format], index) => `
              <div class="file-card ${index === 0 ? "selected" : ""}">
                <div class="file-icon ${format.toLowerCase()}">${format}</div>
                <span>${escapeHtml(name)}</span>
              </div>
            `).join("")}
          </div>
        </div>
      </div>
      <div class="mac-window quicklook">
        <div class="titlebar">
          <div class="titlebar-title">${escapeHtml(sample.name)}</div>
        </div>
        <div class="quicklook-body">
          ${previewStage(sample, "compact")}
          <div class="quicklook-meta">
            <strong>${escapeHtml(sample.name)}</strong>
            <span>${sample.format} animation · ${sample.size}</span>
          </div>
        </div>
      </div>
    </section>
  `;
}

function assetLibrary() {
  const rows = [
    ["achievement_trophy.svga", "SVGA", "3.2 MB", "#28C76F"],
    ["charm_top1_anim.pag", "PAG", "392 KB", "#8B5CF6"],
    ["loot_box_banner.pag", "PAG", "80 KB", "#06B6D4"],
    ["celebration_vap.mp4", "VAP MP4", "1.8 MB", "#F43F5E"],
    ["lucky_bag_open.svga", "SVGA", "328 KB", "#F59E0B"],
  ];

  return `
    <div class="library">
      <div class="library-preview">${previewStage(samples.pag, "compact")}</div>
      <div class="asset-list">
        ${rows.map(([name, format, size, color], index) => `
          <div class="asset-row ${index === 1 ? "active" : ""}" style="--row-color:${color};">
            <div class="mini-icon">${format}</div>
            <div class="asset-text">
              <strong>${escapeHtml(name)}</strong>
              <span>${format} · ${size}</span>
            </div>
            <div class="status-dot"></div>
          </div>
        `).join("")}
      </div>
    </div>
  `;
}

function utilityPanel(sample) {
  return `
    <div class="utility-layout">
      ${appWindow(sample)}
      <div class="feature-strip">
        <div><strong>.svga</strong><span>Vector animation assets</span></div>
        <div><strong>.pag</strong><span>PAG motion files</span></div>
        <div><strong>Quick Look</strong><span>Finder preview extension</span></div>
      </div>
    </div>
  `;
}

function scene(spec) {
  const body = spec.mode === "finder"
    ? finderWindow(spec.primary)
    : spec.mode === "utility"
      ? utilityPanel(spec.primary)
      : appWindow(spec.primary, {
          drop: spec.mode === "drop",
          library: spec.mode === "library",
        });

  return `
    <!doctype html>
    <html lang="en">
    <head>
      <meta charset="utf-8">
      <meta name="viewport" content="width=${WIDTH}, initial-scale=1">
      <style>
        :root {
          color-scheme: light;
          --accent: ${spec.accent};
          --ink: #111827;
          --muted: #64748B;
          --line: rgba(15, 23, 42, 0.11);
          --panel: rgba(255, 255, 255, 0.82);
          font-family: -apple-system, BlinkMacSystemFont, "SF Pro Display", "Helvetica Neue", Arial, sans-serif;
        }
        * { box-sizing: border-box; }
        html, body {
          margin: 0;
          width: ${WIDTH}px;
          height: ${HEIGHT}px;
          overflow: hidden;
          background: #F7F8FA;
        }
        body {
          display: flex;
          align-items: stretch;
          justify-content: center;
          letter-spacing: 0;
        }
        .canvas {
          position: relative;
          width: ${WIDTH}px;
          height: ${HEIGHT}px;
          padding: 118px 150px 110px;
          background:
            linear-gradient(135deg, rgba(255,255,255,0.96) 0%, rgba(242,246,251,0.96) 48%, rgba(236,242,248,0.98) 100%);
        }
        .canvas::before {
          content: "";
          position: absolute;
          inset: 0;
          background:
            linear-gradient(rgba(15,23,42,0.035) 1px, transparent 1px),
            linear-gradient(90deg, rgba(15,23,42,0.035) 1px, transparent 1px);
          background-size: 64px 64px;
          mask-image: linear-gradient(180deg, rgba(0,0,0,0.72), transparent 82%);
        }
        .canvas::after {
          content: "";
          position: absolute;
          left: 0;
          right: 0;
          bottom: 0;
          height: 340px;
          background: linear-gradient(180deg, transparent, rgba(255,255,255,0.78));
        }
        .top-copy {
          position: relative;
          z-index: 2;
          display: grid;
          grid-template-columns: minmax(0, 1fr) auto;
          gap: 60px;
          align-items: end;
          margin-bottom: 58px;
        }
        h1 {
          margin: 0;
          max-width: 1340px;
          color: var(--ink);
          font-size: 92px;
          line-height: 1.02;
          font-weight: 780;
        }
        .subtitle {
          margin: 24px 0 0;
          max-width: 980px;
          color: #475569;
          font-size: 34px;
          line-height: 1.28;
          font-weight: 460;
        }
        .app-badge {
          display: flex;
          align-items: center;
          gap: 20px;
          padding: 20px 26px 20px 20px;
          border: 1px solid var(--line);
          border-radius: 28px;
          background: rgba(255,255,255,0.78);
          box-shadow: 0 18px 48px rgba(15,23,42,0.10);
        }
        .app-badge img {
          width: 78px;
          height: 78px;
          border-radius: 18px;
        }
        .app-badge strong {
          display: block;
          color: var(--ink);
          font-size: 28px;
          line-height: 1.1;
        }
        .app-badge span {
          display: block;
          margin-top: 6px;
          color: var(--muted);
          font-size: 20px;
        }
        .stage-area {
          position: relative;
          z-index: 2;
          height: 1130px;
        }
        .mac-window {
          border: 1px solid rgba(15,23,42,0.12);
          border-radius: 24px;
          background: rgba(255,255,255,0.9);
          box-shadow:
            0 48px 110px rgba(15,23,42,0.18),
            0 10px 26px rgba(15,23,42,0.10);
          overflow: hidden;
        }
        .titlebar {
          height: 70px;
          display: grid;
          grid-template-columns: 132px minmax(0, 1fr) 132px;
          align-items: center;
          padding: 0 24px;
          border-bottom: 1px solid rgba(15,23,42,0.09);
          background: rgba(250,251,252,0.9);
        }
        .traffic {
          display: flex;
          gap: 13px;
        }
        .traffic span {
          width: 17px;
          height: 17px;
          border-radius: 50%;
          background: #FF5F57;
        }
        .traffic span:nth-child(2) { background: #FFBD2E; }
        .traffic span:nth-child(3) { background: #28C840; }
        .titlebar-title {
          text-align: center;
          color: #475569;
          font-size: 20px;
          font-weight: 620;
          white-space: nowrap;
          overflow: hidden;
          text-overflow: ellipsis;
        }
        .toolbar-icons {
          display: flex;
          justify-content: flex-end;
          gap: 12px;
        }
        .tool-icon {
          width: 34px;
          height: 34px;
          border-radius: 9px;
          background: #E9EEF5;
          position: relative;
        }
        .tool-icon::after {
          content: "";
          position: absolute;
          inset: 9px;
          border: 2px solid #64748B;
          border-radius: 4px;
        }
        .app-window {
          width: 1980px;
          height: 1090px;
          margin: 0 auto;
        }
        .app-body {
          display: grid;
          grid-template-columns: 360px minmax(0, 1fr);
          height: calc(100% - 70px);
        }
        .inspector {
          padding: 36px 30px;
          border-right: 1px solid rgba(15,23,42,0.10);
          background: rgba(247,249,252,0.88);
        }
        .brand-row {
          display: flex;
          gap: 18px;
          align-items: center;
          margin-bottom: 34px;
        }
        .brand-row img {
          width: 74px;
          height: 74px;
          border-radius: 17px;
        }
        .brand-row h3 {
          margin: 0;
          color: var(--ink);
          font-size: 27px;
          line-height: 1.1;
        }
        .brand-row p {
          margin: 6px 0 0;
          color: var(--muted);
          font-size: 18px;
        }
        .metric {
          padding: 22px 0;
          border-top: 1px solid rgba(15,23,42,0.08);
        }
        .metric span {
          display: block;
          color: var(--muted);
          font-size: 17px;
          margin-bottom: 8px;
        }
        .metric strong {
          display: block;
          color: var(--ink);
          font-size: 23px;
          font-weight: 650;
        }
        .file-name {
          margin-top: 26px;
          padding: 22px;
          border-radius: 16px;
          background: #FFFFFF;
          color: #334155;
          font-size: 21px;
          line-height: 1.28;
          word-break: break-word;
          box-shadow: inset 0 0 0 1px rgba(15,23,42,0.08);
        }
        .workspace {
          position: relative;
          padding: 38px;
          background: #F8FAFC;
        }
        .stage {
          position: relative;
          height: 100%;
          min-height: 360px;
          border-radius: 22px;
          overflow: hidden;
          background:
            radial-gradient(circle at 38% 28%, color-mix(in srgb, var(--asset-a) 28%, transparent), transparent 34%),
            linear-gradient(145deg, #111827 0%, #1E293B 100%);
          box-shadow: inset 0 0 0 1px rgba(255,255,255,0.10);
        }
        .stage.compact {
          min-height: 520px;
        }
        .stage-grid {
          position: absolute;
          inset: 0;
          background:
            linear-gradient(rgba(255,255,255,0.06) 1px, transparent 1px),
            linear-gradient(90deg, rgba(255,255,255,0.06) 1px, transparent 1px);
          background-size: 56px 56px;
          opacity: 0.5;
        }
        .animation-mark {
          position: absolute;
          left: 50%;
          top: 48%;
          width: 560px;
          height: 560px;
          transform: translate(-50%, -50%);
        }
        .orb {
          position: absolute;
          border-radius: 36%;
          filter: drop-shadow(0 24px 42px rgba(0,0,0,0.25));
        }
        .orb-a {
          left: 120px;
          top: 84px;
          width: 300px;
          height: 300px;
          background: linear-gradient(135deg, var(--asset-a), color-mix(in srgb, var(--asset-a) 58%, #FFFFFF));
          transform: rotate(18deg);
        }
        .orb-b {
          right: 56px;
          bottom: 112px;
          width: 230px;
          height: 230px;
          background: linear-gradient(135deg, var(--asset-b), color-mix(in srgb, var(--asset-b) 55%, #FFFFFF));
          transform: rotate(-24deg);
        }
        .ring {
          position: absolute;
          left: 58px;
          bottom: 58px;
          width: 420px;
          height: 420px;
          border-radius: 50%;
          border: 26px solid rgba(255,255,255,0.22);
        }
        .spark {
          position: absolute;
          width: 46px;
          height: 46px;
          border-radius: 14px;
          background: rgba(255,255,255,0.82);
        }
        .s1 { left: 50px; top: 90px; transform: rotate(28deg); }
        .s2 { right: 24px; top: 70px; transform: rotate(-12deg); }
        .s3 { left: 90px; bottom: 32px; transform: rotate(42deg); }
        .format-chip {
          position: absolute;
          left: 50%;
          top: 50%;
          transform: translate(-50%, -50%);
          padding: 18px 26px;
          border-radius: 18px;
          color: #0F172A;
          background: rgba(255,255,255,0.92);
          font-size: 34px;
          font-weight: 760;
          box-shadow: 0 22px 52px rgba(0,0,0,0.22);
        }
        .timeline {
          position: absolute;
          left: 44px;
          right: 44px;
          bottom: 38px;
          height: 16px;
          border-radius: 99px;
          background: rgba(255,255,255,0.18);
          overflow: hidden;
        }
        .timeline-fill {
          width: 68%;
          height: 100%;
          border-radius: inherit;
          background: linear-gradient(90deg, var(--asset-a), var(--asset-b));
        }
        .drop-ring {
          position: absolute;
          inset: 32px;
          border: 5px dashed color-mix(in srgb, var(--accent) 70%, #FFFFFF);
          border-radius: 30px;
          display: flex;
          align-items: center;
          justify-content: center;
          pointer-events: none;
        }
        .drop-ring span {
          padding: 22px 34px;
          border-radius: 18px;
          background: rgba(255,255,255,0.92);
          color: #1E293B;
          font-size: 32px;
          font-weight: 700;
          box-shadow: 0 24px 54px rgba(15,23,42,0.18);
        }
        .finder-wrap {
          position: relative;
          width: 2180px;
          height: 1090px;
          margin: 0 auto;
        }
        .finder {
          position: absolute;
          left: 0;
          top: 80px;
          width: 1340px;
          height: 880px;
        }
        .finder-body {
          display: grid;
          grid-template-columns: 250px 1fr;
          height: calc(100% - 70px);
        }
        .finder-sidebar {
          display: flex;
          flex-direction: column;
          gap: 14px;
          padding: 34px 26px;
          background: rgba(244,247,251,0.9);
          border-right: 1px solid rgba(15,23,42,0.08);
        }
        .finder-sidebar span {
          padding: 14px 16px;
          border-radius: 12px;
          color: #475569;
          font-size: 21px;
        }
        .finder-sidebar .side-active {
          color: #0F172A;
          background: rgba(15,23,42,0.08);
          font-weight: 650;
        }
        .file-grid {
          display: grid;
          grid-template-columns: repeat(3, 1fr);
          gap: 30px;
          padding: 42px;
          align-content: start;
        }
        .file-card {
          min-height: 210px;
          padding: 24px 18px;
          border-radius: 18px;
          display: flex;
          flex-direction: column;
          align-items: center;
          justify-content: center;
          gap: 18px;
          color: #334155;
          font-size: 18px;
          text-align: center;
          line-height: 1.22;
        }
        .file-card.selected {
          background: rgba(59,130,246,0.12);
          box-shadow: inset 0 0 0 2px rgba(59,130,246,0.35);
        }
        .file-icon {
          width: 92px;
          height: 112px;
          border-radius: 15px;
          display: grid;
          place-items: end center;
          padding-bottom: 15px;
          color: white;
          font-size: 20px;
          font-weight: 760;
          background: linear-gradient(150deg, #34D399, #059669);
          box-shadow: 0 16px 34px rgba(15,23,42,0.18);
        }
        .file-icon.pag {
          background: linear-gradient(150deg, #8B5CF6, #06B6D4);
        }
        .quicklook {
          position: absolute;
          right: 0;
          top: 0;
          width: 1050px;
          height: 1060px;
        }
        .quicklook-body {
          padding: 34px;
          height: calc(100% - 70px);
          background: #F8FAFC;
        }
        .quicklook-body .stage {
          height: 790px;
        }
        .quicklook-meta {
          display: flex;
          justify-content: space-between;
          align-items: center;
          margin-top: 26px;
          color: #475569;
          font-size: 23px;
        }
        .quicklook-meta strong {
          color: #111827;
          font-size: 26px;
        }
        .library {
          height: 100%;
          display: grid;
          grid-template-columns: 1.25fr 0.75fr;
          gap: 30px;
        }
        .library-preview {
          min-width: 0;
        }
        .library-preview .stage {
          height: 100%;
        }
        .asset-list {
          display: flex;
          flex-direction: column;
          gap: 18px;
          padding: 26px;
          border-radius: 24px;
          background: white;
          box-shadow: inset 0 0 0 1px rgba(15,23,42,0.08);
        }
        .asset-row {
          display: grid;
          grid-template-columns: 68px 1fr 18px;
          gap: 18px;
          align-items: center;
          padding: 18px;
          border-radius: 16px;
          background: #F8FAFC;
        }
        .asset-row.active {
          background: color-mix(in srgb, var(--row-color) 12%, #FFFFFF);
          box-shadow: inset 0 0 0 2px color-mix(in srgb, var(--row-color) 42%, #FFFFFF);
        }
        .mini-icon {
          width: 68px;
          height: 68px;
          border-radius: 15px;
          display: grid;
          place-items: center;
          color: white;
          font-size: 18px;
          font-weight: 760;
          background: var(--row-color);
        }
        .asset-text strong {
          display: block;
          color: #0F172A;
          font-size: 21px;
          line-height: 1.15;
        }
        .asset-text span {
          display: block;
          margin-top: 8px;
          color: #64748B;
          font-size: 18px;
        }
        .status-dot {
          width: 15px;
          height: 15px;
          border-radius: 50%;
          background: var(--row-color);
        }
        .utility-layout {
          position: relative;
          width: 2140px;
          margin: 0 auto;
        }
        .utility-layout .app-window {
          width: 1780px;
          margin-left: 0;
        }
        .feature-strip {
          position: absolute;
          right: 0;
          bottom: -18px;
          width: 650px;
          display: grid;
          gap: 18px;
        }
        .feature-strip div {
          padding: 30px 34px;
          border-radius: 22px;
          background: rgba(255,255,255,0.94);
          box-shadow: 0 24px 64px rgba(15,23,42,0.14);
          border: 1px solid rgba(15,23,42,0.08);
        }
        .feature-strip strong {
          display: block;
          color: #0F172A;
          font-size: 28px;
        }
        .feature-strip span {
          display: block;
          margin-top: 8px;
          color: #64748B;
          font-size: 21px;
        }
      </style>
    </head>
    <body>
      <div class="canvas">
        <div class="top-copy">
          <div>
            <h1>${escapeHtml(spec.title)}</h1>
            <p class="subtitle">${escapeHtml(spec.subtitle)}</p>
          </div>
          <div class="app-badge">
            <img src="data:image/png;base64,${iconData}" alt="">
            <div>
              <strong>SVGA &amp; PAG PreView</strong>
              <span>macOS · SVGA + PAG + VAP MP4</span>
            </div>
          </div>
        </div>
        <div class="stage-area">
          ${body}
        </div>
      </div>
    </body>
    </html>
  `;
}

const launchOptions = {};
try {
  await fs.access(chromePath);
  launchOptions.executablePath = chromePath;
} catch {
  // Fall back to the Playwright-managed browser when it is installed.
}

const browser = await chromium.launch({ headless: true, ...launchOptions });
const page = await browser.newPage({
  viewport: { width: WIDTH, height: HEIGHT },
  deviceScaleFactor: 1,
});

for (const spec of screenshotSpecs) {
  await page.setContent(scene(spec), { waitUntil: "networkidle" });
  const targetPath = path.join(outDir, spec.file);
  await page.screenshot({ path: targetPath, fullPage: false });
  console.log(`Wrote ${path.relative(rootDir, targetPath)}`);
}

await browser.close();
