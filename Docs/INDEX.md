# svgapreView 项目索引

<!-- 维护注释：本索引只覆盖自有源码、配置和操作文档；Vendor、Dist、build、压缩运行时、wasm、图片和发布包按依赖入口索引，不展开内部符号。 -->

最后扫描：2026-07-22

知识库入口：[KNOWLEDGE_BASE.md](KNOWLEDGE_BASE.md)

扫描范围：当前工作树，排除 `.git/`、`build/`、`Dist/`、`Vendor/`、二进制资源、压缩运行时。`svgapreView/`、`PAGMacPreview/`、`WindowsPreviewHandler/samples/` 为空目录或保留骨架。

## 1. 按任务查找

| 任务 | 首要入口 | 关联文件 |
| --- | --- | --- |
| 理解整体架构 | `Docs/KNOWLEDGE_BASE.md` | `README.md`、`WindowsPreviewHandler/docs/architecture.md` |
| 查看当前已知漂移/风险 | `Docs/KNOWLEDGE_BASE.md` | `project.yml`、`Scripts/tests/test-app-store-readiness.sh` |
| 修改 macOS 宿主启动/窗口 | `HostApp/SVGAPreviewHostApp.swift` | `SVGAPreviewHostView.swift`、`HostPreviewModel.swift` |
| 修改 macOS 宿主文件选择/拖放 | `HostApp/HostPreviewModel.swift` | `PreviewDocument.swift`、`SVGAPreviewHostView.swift` |
| 修改宿主内嵌 Quick Look | `HostApp/QuickLookPreviewView.swift` | `PreviewDocument.swift` |
| 修改 macOS Quick Look 入口 | `QuickLookExtension/PreviewViewController.swift` | `PreviewFormat.swift`、`PreviewContainerView.swift` |
| 修改 macOS 预览页面/UI | `QuickLookExtension/SVGAQuickLookHTMLBuilder.swift` | `FontUtility.swift`、`PreviewMemoryEstimator.swift` |
| 调试 macOS JS 通信 | `QuickLookExtension/PreviewWKWebViewBridge.swift` | `SVGAQuickLookHTMLBuilder.swift` |
| 验证 macOS Web 预览 ready | `Scripts/tests/test-quicklook-web-preview.sh` | `Tests/QuickLookWebPreviewHarness.swift`、`~/Downloads/assets` |
| 修改 macOS PAG 原生备用实现 | `QuickLookExtension/NativePAGPreviewView.swift` | `Vendor/libpag.xcframework`、`PreviewMemoryEstimator.swift` |
| 修改 macOS 文件类型注册 | `HostApp/Info.plist` | `QuickLookExtension/Info.plist`、`PreviewFormat.swift` |
| 修改 macOS sandbox/权限 | `HostApp/svgapreView.entitlements` | `QuickLookExtension/SVGAPreviewExtension.entitlements` |
| 修改 macOS targets/build settings | `svgapreView.xcodeproj/project.pbxproj` | `project.yml`、`Scripts/tests/test-app-store-readiness.sh` |
| 打包 macOS ZIP | `Scripts/package-macos-plugin.sh` | `Scripts/validate-macos-signature.sh`、`README.md` |
| 打包 macOS DMG | `Scripts/package-macos-dmg.sh` | `Dist/` |
| 归档 Mac App Store 包 | `Scripts/archive-mac-app-store.sh` | `Scripts/ensure-libpag-dsym.sh`、`Scripts/tests/test-archive-dsyms.sh`、`Config/ExportOptions-AppStore.plist` |
| 调试 Windows COM 生命周期 | `WindowsPreviewHandler/src/Bandian.PreviewHandler/PreviewHandler.cpp` | `dllmain.cpp`、`ClassFactory.cpp`、`ComModule.cpp` |
| 调试 Windows WebView2 | `WindowsPreviewHandler/src/Bandian.PreviewHandler/WebViewPreviewHost.cpp` | `PreviewAssetResolver.cpp`、`Diagnostics.cpp` |
| 修改 Windows SVGA 渲染 | `WindowsPreviewHandler/web/svga-renderer.js` | `svga-preview.html`、`vendor/svga.min.js` |
| 修改 Windows PAG 渲染 | `WindowsPreviewHandler/web/pag-renderer.js` | `pag-preview.html`、`vendor/libpag.*` |
| 修改 Tencent VAP MP4 渲染 | `QuickLookExtension/Resources/vap-config-parser.js` | `SVGAQuickLookHTMLBuilder.swift`、`WindowsPreviewHandler/web/vap-renderer.js`、`vendor/vap.min.js` |
| 修改 Windows native/web 协议 | `WindowsPreviewHandler/web/shared-bridge.js` | `WebViewPreviewHost.cpp` |
| 修改 Windows 共享预览 UI | `WindowsPreviewHandler/web/shared-metrics.css` | 三个 `*-preview.html` 页面 |
| 构建 Windows DLL | `WindowsPreviewHandler/CMakeLists.txt` | `Vendor/WebView2Sdk` |
| 注册/卸载 Windows handler | `WindowsPreviewHandler/installer/register-preview-handler.ps1` | `docs/registration.md`、两个 `.cmd` launcher |
| 组装 Windows 发布包 | `WindowsPreviewHandler/installer/prepare-release.ps1` | `dist/README.md`、`docs/release-checklist.md` |
| 排查 Windows 日志 | `WindowsPreviewHandler/src/Bandian.PreviewHandler/Diagnostics.cpp` | `%LOCALAPPDATA%\BandianPreviewHandler\BandianPreviewHandler.log` |
| 修改内存估算 | `QuickLookExtension/PreviewMemoryEstimator.swift` | `SVGAQuickLookHTMLBuilder.swift`、`WindowsPreviewHandler/web/memory-estimator.js` |

## 2. 目录索引

### 根目录

- `README.md`：面向使用者的 macOS 安装/分发概览；Windows 段落较简略。
- `project.yml`：XcodeGen 风格高层项目描述；bundle id 已同步当前工程，但仍不能作为无损工程源。
- `svgapreView.xcodeproj/`：实际检入的 Xcode 工程与共享 schemes，是 macOS 构建事实来源。
- `Dist/`：生成或人工整理的发布产物；不是源码事实来源。
- `Vendor/`：libpag xcframework 与 WebView2 SDK；不展开内部符号。
- `svgapreView/`：空的早期目录骨架，未接入当前工程。
- `PAGMacPreview/`：空目录，未接入当前工程。
- `WindowsPlan/`：早期 Windows 规划，内容已过期。

### `Docs/`

- `KNOWLEDGE_BASE.md`：跨平台首要知识库。
- `INDEX.md`：本文件，快速定位任务、目录、符号和协议。
- `ROADMAP.md`：历史 roadmap，未反映当前 Windows/PAG 实现。
- `PAG-INTEGRATION.md`：PAG 接入背景，部分生产方向已过期。

### `HostApp/`

- `SVGAPreviewHostApp.swift`：AppKit 入口、主窗口控制器、菜单、Dock reopen 与 Finder open-file 事件。
- `SVGAPreviewHostView.swift`：宿主预览工作区、文件元数据、工具栏、拖放和空状态。
- `HostPreviewModel.swift`：文件选择、拖放、安全作用域与宿主状态。
- `PreviewDocument.swift`：SVGA/PAG/VAP MP4 文件校验和元数据模型。
- `QuickLookPreviewView.swift`：宿主 App 内嵌系统 `QLPreviewView`。
- `FontUtility.swift`：宿主字体兼容封装。
- `Info.plist`：App metadata、SVGA/PAG document type、`public.mpeg-4` 注册与 UTI 导入。
- `svgapreView.entitlements`：宿主 sandbox 与用户选择文件只读权限。
- `Assets.xcassets/`：App icon 资源。

### `QuickLookExtension/`

- `PreviewViewController.swift`：Quick Look 唯一生产入口。
- `PreviewFormat.swift`：扩展名到 `.svga` / `.pag` / VAP `.mp4` 的格式映射。
- `SVGAQuickLookHTMLBuilder.swift`：页面、样式、载荷、bridge 与三种格式启动代码；普通 MP4 使用标准视频回退。
- `PreviewWKWebViewBridge.swift`：三种格式共用 WKWebView bridge 与 ready/error timeout。
- `NativePAGPreviewView.swift`：未启用的原生 libpag 预览路径。
- `PreviewMemoryEstimator.swift`：Swift 端经验内存估算。
- `PreviewContainerView.swift`：替换并约束当前预览子视图。
- `SVGAQuickLookError.swift`：用户可读错误类型。
- `FontUtility.swift`：扩展 UI 字体兼容封装。
- `Info.plist`：Quick Look extension point 与 supported content types。
- `SVGAPreviewExtension.entitlements`：extension sandbox、用户选择文件只读、network client。
- `Resources/`：SVGA JS、PAG JS/wasm、VAP runtime 与 `vapc` parser。

### `WindowsPreviewHandler/src/Bandian.PreviewHandler/`

- `dllmain.cpp`：DLL 入口与 COM exports。
- `Guids.h`：Preview Handler CLSID 与 host AppID 常量。
- `ComModule.*`：模块句柄、对象数和 server locks。
- `ClassFactory.*`：COM class factory。
- `PreviewHandler.*`：Explorer 接口、子窗口、格式检测和 host 生命周期。
- `WebViewPreviewHost.*`：WebView2 environment/controller、资源映射、bootstrap 与消息事件。
- `PreviewAssetResolver.*`：renderer 页面、runtime 文件和 WebView2 user-data 路径解析。
- `Diagnostics.*`：本地日志输出。

### `WindowsPreviewHandler/web/`

- `svga-preview.html` / `pag-preview.html` / `vap-preview.html`：格式页面入口。
- `shared-bridge.js`：native/web 消息协议、bootstrap 等待、Base64 解码与公共 UI 状态。
- `svga-renderer.js` / `pag-renderer.js` / `vap-renderer.js`：格式解析和播放。
- `vap-config-parser.js`：有界 MP4 box 遍历、`vapc` JSON 提取和动态文本占位参数。
- `memory-estimator.js`：浏览器侧内存估算。
- `shared-metrics.css`：共享视觉样式。
- `vendor/`：SVGA、libpag、VAP 与 wasm 第三方运行时。

### 构建、安装与发布

- `Scripts/package-macos-plugin.sh`：Release 构建、签名验证、ZIP 组装。
- `Scripts/package-macos-dmg.sh`：基于已打包 app 生成 DMG。
- `Scripts/archive-mac-app-store.sh`：Mac App Store archive、libpag dSYM 准备、entitlement 与 dSYM UUID 验证。
- `Scripts/ensure-libpag-dsym.sh`：复制 vendor dSYM 或用 `dsymutil` 生成 UUID 匹配的 `libpag.framework.dSYM`。
- `Scripts/normalize-embedded-frameworks.sh`：恢复嵌入 libpag framework symlink 并重签。
- `Scripts/validate-macos-signature.sh`：拒绝 ad-hoc Quick Look 发布产物。
- `Scripts/tests/`：shell smoke tests。
- `Tests/QuickLookWebPreviewHarness.swift`：命令行 WKWebView harness，复用 Quick Look HTML builder 和 bridge 验证真实 SVGA/PAG/VAP MP4 样本。
- `WindowsPreviewHandler/installer/`：Windows 依赖、构建、注册、卸载和发布组装。
- `WindowsPreviewHandler/docs/`：Windows 架构、注册和发布验证。
- `WindowsPreviewHandler/dist/`：Windows release package staging 目录。
- `SharedPreviewResources/`：共享 PAG Web runtime 的保留副本与隐私清单。
- `Licenses/`、`ThirdPartyNotices.md`：第三方许可与声明。

## 3. 关键符号索引

| 符号 | 文件 | 作用 |
| --- | --- | --- |
| `HostApplicationDelegate.main` | `HostApp/SVGAPreviewHostApp.swift` | macOS 宿主 AppKit bootstrap |
| `HostWindowController` | `HostApp/SVGAPreviewHostApp.swift` | 显式拥有主窗口 |
| `HostPreviewModel.openDocumentPicker` | `HostApp/HostPreviewModel.swift` | 非阻塞文件选择入口 |
| `HostPreviewModel.select` | `HostApp/HostPreviewModel.swift` | 选择文件并管理 security scope |
| `PreviewDocument.init(url:)` | `HostApp/PreviewDocument.swift` | 宿主文件校验与元数据读取 |
| `QuickLookPreviewView.updateNSView` | `HostApp/QuickLookPreviewView.swift` | 宿主内刷新 `QLPreviewView` |
| `PreviewViewController.preparePreviewOfFile` | `QuickLookExtension/PreviewViewController.swift` | macOS Quick Look 预览总入口 |
| `PreviewFormat.init(fileURL:)` | `QuickLookExtension/PreviewFormat.swift` | macOS 格式判断 |
| `SVGAQuickLookHTMLBuilder.makePreviewHTML` | `QuickLookExtension/SVGAQuickLookHTMLBuilder.swift` | 构造完整 Web 预览 |
| `PreviewWKWebViewBridge.waitUntilReady` | `QuickLookExtension/PreviewWKWebViewBridge.swift` | 等待页面 ready 或超时 |
| `PreviewMemoryEstimator` | `QuickLookExtension/PreviewMemoryEstimator.swift` | Swift 内存估算 |
| `NativePAGPreviewView.renderWithNativePAG` | `QuickLookExtension/NativePAGPreviewView.swift` | 原生 PAG 备用渲染 |
| `PreviewHandler::Initialize` | `WindowsPreviewHandler/src/Bandian.PreviewHandler/PreviewHandler.cpp` | Explorer 传入文件路径 |
| `PreviewHandler::EnsurePreviewWindow` | `WindowsPreviewHandler/src/Bandian.PreviewHandler/PreviewHandler.cpp` | 创建 Windows 预览窗口和 WebView host |
| `PreviewHandler::DetectFormat` | `WindowsPreviewHandler/src/Bandian.PreviewHandler/PreviewHandler.cpp` | Windows 格式判断 |
| `WebViewPreviewHost::Initialize` | `WindowsPreviewHandler/src/Bandian.PreviewHandler/WebViewPreviewHost.cpp` | 解析资源、读取文件、启动 WebView2 |
| `WebViewPreviewHost::ConfigureWebView` | `WindowsPreviewHandler/src/Bandian.PreviewHandler/WebViewPreviewHost.cpp` | 配置 WebView2 事件与导航 |
| `WebViewPreviewHost::PostBootstrapMessageIfNeeded` | `WindowsPreviewHandler/src/Bandian.PreviewHandler/WebViewPreviewHost.cpp` | 投递 Base64 文件载荷 |
| `PreviewAssetResolver::Resolve` | `WindowsPreviewHandler/src/Bandian.PreviewHandler/PreviewAssetResolver.cpp` | 解析页面、runtime 和用户数据目录 |
| `BandianPreviewBridge` | `WindowsPreviewHandler/web/shared-bridge.js` | Windows native/web 协议入口 |
| `BandianVAPConfig.extractConfiguration` | `QuickLookExtension/Resources/vap-config-parser.js` | 校验 MP4 box 并提取 `vapc` JSON |
| `estimateSVGABytes` / `estimatePAGBytes` / `estimateVAPBytes` | `WindowsPreviewHandler/web/memory-estimator.js` | Windows Web 内存估算 |

## 4. 消息协议索引

### macOS WKWebView

JavaScript 通过 `window.webkit.messageHandlers` 调用以下 channel：

- `previewReady`：页面完成初始化，解除 Swift continuation。
- `previewState`：记录加载/播放状态。
- `previewError`：标记加载失败并向 Quick Look 抛错。
- `previewConsole`：转发浏览器日志。

Swift 侧 SVGA/PAG 默认等待 ready 5 秒，VAP MP4 等待 15 秒。

### Windows WebView2

Web 到 native 使用字符串消息：

- `state:bridge-ready`：允许 native 投递 bootstrap。
- `state:<detail>`：加载或播放进度。
- `error:<detail>`：渲染错误。

Native 到 web 使用 JSON：

- `type`: `preview-bootstrap`
- `format`: `svga`、`pag` 或 `vap`
- `fileName`: 文件名
- `fullPath`: 完整路径
- `payloadBase64`: 文件内容

页面侧通过 `BandianPreviewBridge.waitForBootstrap()` 获取，超时为 10 秒。

## 5. 配置事实索引

| 配置 | 当前事实 | 位置 |
| --- | --- | --- |
| macOS deployment target | 14.0 | `project.yml`、`svgapreView.xcodeproj/project.pbxproj` |
| Swift version | 5.0 | `project.yml`、`svgapreView.xcodeproj/project.pbxproj` |
| 当前宿主 bundle id | `com.svgapag.preView` | `svgapreView.xcodeproj/project.pbxproj` |
| 当前扩展 bundle id | `com.svgapag.preView.exten` | `svgapreView.xcodeproj/project.pbxproj` |
| UTI | `com.bandian.svga`、`com.bandian.pag`、`public.mpeg-4` | `HostApp/Info.plist`、`QuickLookExtension/Info.plist` |
| 日志 subsystem | `com.bandian.animationpreview` | `HostApp/`、`QuickLookExtension/` |
| Windows CLSID | `{D5875B64-6C54-4841-A5F8-CF5A68320019}` | `Guids.h`、`register-preview-handler.ps1` |
| Windows ProgID | `Bandian.PreviewHandler` | `register-preview-handler.ps1`、`docs/registration.md` |
| Windows virtual host | `bandian-preview.local` | `PreviewAssetResolver.cpp` |
| Windows log path | `%LOCALAPPDATA%\BandianPreviewHandler\BandianPreviewHandler.log` | `Diagnostics.cpp` |

## 6. 文档状态索引

| 文档 | 状态 | 使用建议 |
| --- | --- | --- |
| `Docs/KNOWLEDGE_BASE.md` | 当前 | 跨平台首要入口 |
| `Docs/INDEX.md` | 当前 | 快速定位文件、符号和协议 |
| `WindowsPreviewHandler/docs/architecture.md` | 当前 | Windows 设计细节 |
| `WindowsPreviewHandler/docs/registration.md` | 当前 | 注册表与安装操作 |
| `WindowsPreviewHandler/docs/release-checklist.md` | 当前 | Windows 发布验证 |
| `WindowsPreviewHandler/README.md` | 大体当前 | Windows 项目总览；少量旧绝对路径 |
| `README.md` | 部分当前 | macOS 打包有效；Windows 段落偏概览 |
| `Docs/PAG-INTEGRATION.md` | 部分过期 | 仅作决策背景，不代表当前入口 |
| `Docs/ROADMAP.md` | 过期 | 不用于判断已实现功能 |
| `WindowsPlan/README.txt` | 过期 | 仅作历史记录 |

## 7. 常用检索

```bash
# Swift/C++ 主类型与入口
rg -n 'class |struct |enum |HRESULT|IFACEMETHODIMP' \
  HostApp QuickLookExtension WindowsPreviewHandler/src

# 文件格式、UTI 和注册绑定
rg -n 'svga|pag|vap|mp4|QLSupportedContentTypes|ShellEx|PreviewHandlers' \
  HostApp QuickLookExtension WindowsPreviewHandler

# Web bridge 和错误状态
rg -n 'previewReady|bridge-ready|state:|error:|payloadBase64' \
  QuickLookExtension WindowsPreviewHandler

# 构建、签名与发布
rg -n 'xcodebuild|codesign|cmake|BuildFromSource|prepare-release' \
  Scripts WindowsPreviewHandler project.yml svgapreView.xcodeproj/project.pbxproj

# bundle id / 签名漂移
rg -n 'PRODUCT_BUNDLE_IDENTIFIER|com.bandian|com.svgapag|DEVELOPMENT_TEAM' \
  HostApp QuickLookExtension Scripts project.yml svgapreView.xcodeproj/project.pbxproj
```

## 8. 索引边界

以下内容只记录依赖入口，不展开内部实现：

- `Vendor/libpag.xcframework` 的 headers、签名与二进制。
- `Vendor/WebView2Sdk` 的生成头、库和 DLL。
- `*.min.js` 与 `*.wasm` 第三方压缩运行时。
- `Dist/`、`build/`、DerivedData 和发布压缩包。
- 空骨架目录：`svgapreView/`、`PAGMacPreview/`、`WindowsPreviewHandler/samples/`。

扫描或生成索引时应排除这些文件，避免第三方符号和发布产物淹没自有代码结果。
