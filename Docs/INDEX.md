# svgapreView 项目索引

<!-- 维护注释：本索引只覆盖自有源码、配置和操作文档；Vendor 与压缩运行时按依赖入口索引，不展开内部符号。 -->

最后扫描：2026-07-17

知识库入口：[KNOWLEDGE_BASE.md](KNOWLEDGE_BASE.md)

## 1. 按任务查找

| 任务 | 首要入口 | 关联文件 |
| --- | --- | --- |
| 理解整体架构 | `Docs/KNOWLEDGE_BASE.md` | `README.md`、`WindowsPreviewHandler/docs/architecture.md` |
| 修改 macOS 预览入口 | `QuickLookExtension/PreviewViewController.swift` | `PreviewFormat.swift`、`PreviewContainerView.swift` |
| 修改 macOS 预览页面/UI | `QuickLookExtension/SVGAQuickLookHTMLBuilder.swift` | `FontUtility.swift` |
| 调试 macOS JS 通信 | `QuickLookExtension/PreviewWKWebViewBridge.swift` | `SVGAQuickLookHTMLBuilder.swift` |
| 修改 macOS PAG 原生备用实现 | `QuickLookExtension/NativePAGPreviewView.swift` | `Vendor/libpag.xcframework`、`PreviewMemoryEstimator.swift` |
| 修改 macOS 宿主生命周期 | `HostApp/SVGAPreviewHostApp.swift` | `SVGAPreviewHostView.swift`、`HostPreviewModel.swift` |
| 修改 macOS 文件类型注册 | `HostApp/Info.plist` | `QuickLookExtension/Info.plist` |
| 修改 macOS targets/build settings | `project.yml` | `svgapreView.xcodeproj/project.pbxproj` |
| 打包 macOS ZIP | `Scripts/package-macos-plugin.sh` | `README.md` |
| 打包 macOS DMG | `Scripts/package-macos-dmg.sh` | `Dist/` |
| 归档 Mac App Store 包 | `Scripts/archive-mac-app-store.sh` | `Config/ExportOptions-AppStore.plist`、`SharedPreviewResources/PrivacyInfo.xcprivacy` |
| 调试 Windows COM 生命周期 | `WindowsPreviewHandler/src/Bandian.PreviewHandler/PreviewHandler.cpp` | `dllmain.cpp`、`ClassFactory.cpp`、`ComModule.cpp` |
| 调试 Windows WebView2 | `WindowsPreviewHandler/src/Bandian.PreviewHandler/WebViewPreviewHost.cpp` | `PreviewAssetResolver.cpp`、`Diagnostics.cpp` |
| 修改 Windows SVGA 渲染 | `WindowsPreviewHandler/web/svga-renderer.js` | `svga-preview.html`、`vendor/svga.min.js` |
| 修改 Windows PAG 渲染 | `WindowsPreviewHandler/web/pag-renderer.js` | `pag-preview.html`、`vendor/libpag.*` |
| 修改共享 Windows UI/bridge | `WindowsPreviewHandler/web/shared-bridge.js` | `shared-metrics.css`、`memory-estimator.js` |
| 构建 Windows DLL | `WindowsPreviewHandler/CMakeLists.txt` | `Vendor/WebView2Sdk` |
| 注册/卸载 Windows handler | `WindowsPreviewHandler/installer/register-preview-handler.ps1` | `docs/registration.md`、两个 `.cmd` launcher |
| 组装 Windows 发布包 | `WindowsPreviewHandler/installer/prepare-release.ps1` | `dist/README.md`、`docs/release-checklist.md` |
| 排查 Windows 日志 | `WindowsPreviewHandler/src/Bandian.PreviewHandler/Diagnostics.cpp` | `%LOCALAPPDATA%\BandianPreviewHandler\BandianPreviewHandler.log` |
| 修改内存估算 | `QuickLookExtension/PreviewMemoryEstimator.swift` | `SVGAQuickLookHTMLBuilder.swift`、`WindowsPreviewHandler/web/memory-estimator.js` |

## 2. 目录索引

### 根目录

- `README.md`：面向使用者的 macOS 安装/分发概览；Windows 描述较简略。
- `project.yml`：XcodeGen 项目定义，声明两个 macOS targets 和 sandbox 设置。
- `svgapreView.xcodeproj/`：实际检入的 Xcode 工程与共享 schemes。
- `Dist/`：生成或人工整理的发布产物；不是源码事实来源。

### `HostApp/`

- `SVGAPreviewHostApp.swift`：标准 `NSApplicationMain` 入口、主窗口控制器、菜单与 Finder 文件打开事件。
- `SVGAPreviewHostView.swift`：宿主预览工作区、文件元数据与工具栏。
- `HostPreviewModel.swift`：文件选择、拖放、安全作用域与宿主状态。
- `PreviewDocument.swift`：SVGA/PAG 文件校验和元数据模型。
- `QuickLookPreviewView.swift`：宿主 App 内嵌系统 Quick Look 视图。
- `FontUtility.swift`：宿主字体兼容封装。
- `Info.plist`：App metadata、SVGA/PAG document type 与 UTI 导出。

### `QuickLookExtension/`

- `PreviewViewController.swift`：Quick Look 唯一生产入口。
- `PreviewFormat.swift`：扩展名到 `.svga` / `.pag` 的格式映射。
- `SVGAQuickLookHTMLBuilder.swift`：页面、样式、载荷、bridge 与两种格式启动代码。
- `PreviewWKWebViewBridge.swift`：SVGA/PAG 共用的 WKWebView bridge 与 ready/error timeout。
- `NativePAGPreviewView.swift`：未启用的原生 libpag 预览路径。
- `PreviewMemoryEstimator.swift`：Swift 端经验内存估算。
- `PreviewContainerView.swift`：替换并约束当前预览子视图。
- `SVGAQuickLookError.swift`：用户可读错误类型。
- `FontUtility.swift`：扩展 UI 字体兼容封装。
- `Info.plist`：Quick Look extension point 与 supported content types。
- `Resources/`：SVGA JS、PAG JS 和 wasm，均为运行时必需资源。

### `WindowsPreviewHandler/src/Bandian.PreviewHandler/`

- `dllmain.cpp`：DLL 入口与 COM exports。
- `Guids.h`：Preview Handler CLSID 常量。
- `ComModule.*`：模块句柄、对象数和 server locks。
- `ClassFactory.*`：COM class factory。
- `PreviewHandler.*`：Explorer 接口、子窗口、格式检测和 host 生命周期。
- `WebViewPreviewHost.*`：WebView2 environment/controller、资源映射、bootstrap 与消息事件。
- `PreviewAssetResolver.*`：renderer 页面和 WebView2 user-data 路径解析。
- `Diagnostics.*`：本地日志输出。

### `WindowsPreviewHandler/web/`

- `svga-preview.html` / `pag-preview.html`：格式页面入口。
- `shared-bridge.js`：native/web 消息协议与公共 UI 状态。
- `svga-renderer.js` / `pag-renderer.js`：格式解析和播放。
- `memory-estimator.js`：浏览器侧内存估算。
- `shared-metrics.css`：共享视觉样式。
- `vendor/`：SVGA、libpag 与 wasm 第三方运行时。

### 构建、安装与文档

- `Scripts/`：macOS framework 规范化、ZIP 和 DMG 打包。
- `WindowsPreviewHandler/installer/`：Windows 依赖、构建、注册、卸载和发布组装。
- `WindowsPreviewHandler/docs/`：Windows 架构、注册和发布验证。
- `SharedPreviewResources/`：共享 PAG Web runtime 的保留副本与方向说明。
- `Vendor/`：libpag xcframework 与 WebView2 SDK；不应手工修改压缩/二进制内容。
- `Docs/`：跨平台知识库、索引和历史规划。
- `WindowsPlan/`：早期规划，内容已过期。

## 3. 关键符号索引

| 符号 | 文件 | 作用 |
| --- | --- | --- |
| `PreviewViewController.preparePreviewOfFile` | `QuickLookExtension/PreviewViewController.swift` | macOS 预览总入口 |
| `PreviewFormat.init(fileURL:)` | `QuickLookExtension/PreviewFormat.swift` | macOS 格式判断 |
| `SVGAQuickLookHTMLBuilder.makePreviewHTML` | `QuickLookExtension/SVGAQuickLookHTMLBuilder.swift` | 构造完整 Web 预览 |
| `PreviewWKWebViewBridge.waitUntilReady` | `QuickLookExtension/PreviewWKWebViewBridge.swift` | 等待页面 ready 或超时 |
| `PreviewMemoryEstimator` | `QuickLookExtension/PreviewMemoryEstimator.swift` | Swift 内存估算 |
| `NativePAGPreviewView.renderWithNativePAG` | `QuickLookExtension/NativePAGPreviewView.swift` | 原生 PAG 备用渲染 |
| `PreviewHandler::EnsurePreviewWindow` | `WindowsPreviewHandler/src/Bandian.PreviewHandler/PreviewHandler.cpp` | 创建 Windows 预览窗口和 WebView host |
| `PreviewHandler::DetectFormat` | `WindowsPreviewHandler/src/Bandian.PreviewHandler/PreviewHandler.cpp` | Windows 格式判断 |
| `WebViewPreviewHost::Initialize` | `WindowsPreviewHandler/src/Bandian.PreviewHandler/WebViewPreviewHost.cpp` | 解析资源、读取文件、启动 WebView2 |
| `WebViewPreviewHost::ConfigureWebView` | `WindowsPreviewHandler/src/Bandian.PreviewHandler/WebViewPreviewHost.cpp` | 配置 WebView2 事件与导航 |
| `WebViewPreviewHost::PostBootstrapMessageIfNeeded` | `WindowsPreviewHandler/src/Bandian.PreviewHandler/WebViewPreviewHost.cpp` | 投递 Base64 文件载荷 |
| `PreviewAssetResolver::Resolve` | `WindowsPreviewHandler/src/Bandian.PreviewHandler/PreviewAssetResolver.cpp` | 解析页面与用户数据目录 |
| `BandianPreviewBridge` | `WindowsPreviewHandler/web/shared-bridge.js` | Windows native/web 协议入口 |
| `estimateSVGABytes` / `estimatePAGBytes` | `WindowsPreviewHandler/web/memory-estimator.js` | Windows Web 内存估算 |

## 4. 消息协议索引

### macOS WKWebView

JavaScript 通过 `window.webkit.messageHandlers` 调用以下四个 channel：

- `previewReady`：页面完成初始化，解除 Swift continuation。
- `previewState`：记录加载/播放状态。
- `previewError`：标记加载失败并向 Quick Look 抛错。
- `previewConsole`：转发浏览器日志。

### Windows WebView2

Web 到 native 使用字符串消息：

- `state:bridge-ready`：允许 native 投递 bootstrap。
- `state:<detail>`：加载或播放进度。
- `error:<detail>`：渲染错误。

Native 到 web 使用 JSON，核心字段为格式、文件名和 `payloadBase64`。页面侧通过 `BandianPreviewBridge.waitForBootstrap()` 获取。

## 5. 文档状态索引

| 文档 | 状态 | 使用建议 |
| --- | --- | --- |
| `Docs/KNOWLEDGE_BASE.md` | 当前 | 跨平台首要入口 |
| `Docs/INDEX.md` | 当前 | 快速定位文件与符号 |
| `WindowsPreviewHandler/docs/architecture.md` | 当前 | Windows 设计细节 |
| `WindowsPreviewHandler/docs/registration.md` | 当前 | 注册表与安装操作 |
| `WindowsPreviewHandler/docs/release-checklist.md` | 当前 | Windows 发布验证 |
| `WindowsPreviewHandler/README.md` | 当前 | Windows 项目总览 |
| `README.md` | 部分当前 | macOS 打包有效，Windows 说明不完整 |
| `Docs/PAG-INTEGRATION.md` | 部分过期 | 仅作决策背景，不代表当前入口 |
| `Docs/ROADMAP.md` | 过期 | 不用于判断已实现功能 |
| `WindowsPlan/README.txt` | 过期 | 仅作历史记录 |

## 6. 常用检索

```bash
# Swift/C++ 主类型与入口
rg -n 'class |struct |enum |HRESULT|IFACEMETHODIMP' HostApp QuickLookExtension WindowsPreviewHandler/src

# 文件格式、UTI 和注册绑定
rg -n 'svga|pag|QLSupportedContentTypes|ShellEx|PreviewHandlers' \
  HostApp QuickLookExtension WindowsPreviewHandler

# Web bridge 和错误状态
rg -n 'previewReady|nativePreview|bridge-ready|state:|error:' \
  QuickLookExtension WindowsPreviewHandler

# 构建、签名与发布
rg -n 'xcodebuild|codesign|cmake|BuildFromSource|prepare-release' \
  Scripts WindowsPreviewHandler project.yml svgapreView.xcodeproj/project.pbxproj
```

## 7. 索引边界

以下内容只记录依赖入口，不展开内部实现：

- `Vendor/libpag.xcframework` 的 headers、签名与二进制。
- `Vendor/WebView2Sdk` 的生成头、库和 DLL。
- `*.min.js` 与 `*.wasm` 第三方压缩运行时。
- `Dist/`、`build/`、DerivedData 和发布压缩包。

扫描或生成索引时应排除这些文件，避免第三方符号淹没自有代码结果。
