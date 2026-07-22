# svgapreView 项目知识库

<!-- 维护注释：架构、bundle id、注册脚本、打包流程或渲染运行时变化时，请同步更新本文与 Docs/INDEX.md。Vendor、Dist、build、压缩运行时和二进制产物不展开人工索引。 -->

最后扫描：2026-07-22

扫描基线：`codex/mp4-vap-preview` 功能分支，基于 `main@e746bd1`。

扫描口径：

- 覆盖自有源码、配置、脚本和操作文档。
- 排除 `.git/`、`build/`、`Dist/` 发布产物、`Vendor/` 第三方 SDK、图片、`.wasm`、压缩 `.min.js`。
- 新增的 VAP runtime 压缩文件和二进制 MP4 fixture 只按依赖入口记录，不展开内部符号。
- `svgapreView/`、`PAGMacPreview/`、`WindowsPreviewHandler/samples/` 当前是空目录或保留骨架，未接入当前构建。

## 1. 项目定位

svgapreView 为 `.svga`、`.pag` 和 Tencent VAP `.mp4` 动画文件提供系统级预览。

- macOS：宿主 App 嵌入 Quick Look App Extension，Finder 选中文件后按空格预览。
- Windows：原生 C++ COM Preview Handler 运行于 Explorer 的 Preview Pane，通过 WebView2 渲染动画。
- 两个平台都将文件载荷交给浏览器侧运行时，显示尺寸、帧率、帧数和经验内存估算。

当前实现不是单一跨平台二进制。macOS 与 Windows 共用产品目标和部分渲染思路，但构建、注册、打包、沙箱和宿主生命周期完全独立。

## 2. 事实来源优先级

遇到文档与代码不一致时，按以下顺序判断：

1. 平台入口和实现代码。
2. 已检入构建配置：`svgapreView.xcodeproj/project.pbxproj`、`WindowsPreviewHandler/CMakeLists.txt`。
3. 安装、签名、注册和发布脚本。
4. 本知识库及 `Docs/INDEX.md`。
5. `project.yml` 和其他规划文档。

已知漂移或过期内容：

- `project.yml` 已同步当前 target bundle id，但仍不能完整表达 libpag framework、资源、签名脚本等已检入 Xcode 工程配置。
- 当前 `svgapreView.xcodeproj` 的 target bundle id 是 `com.svgapag.preView` 与 `com.svgapag.preView.exten`；源码日志 subsystem 仍使用 `com.bandian.animationpreview` 约定。
- `Docs/ROADMAP.md` 仍将 Windows 和 macOS PAG 列为后续目标，实际代码均已接入。
- `WindowsPlan/README.txt` 声称仓库只有 macOS 实现，实际已有 Windows COM/WebView2 实现。
- `Docs/PAG-INTEGRATION.md` 建议生产环境优先使用原生 PAG；当前 macOS Quick Look 生产入口统一走 Web 渲染，以规避全屏 Quick Look 服务中的原生 OpenGL/线程风险。
- `WindowsPreviewHandler/README.md` 中有少量旧机器绝对路径示例，不影响当前仓库路径判断。

## 3. 总体架构

```text
Finder / Explorer
       |
       +-- macOS Quick Look
       |      Host App -> QLPreviewView / App Extension
       |      -> PreviewViewController -> WKWebView
       |      -> SVGAQuickLookHTMLBuilder -> SVGA / PAG / VAP Web runtime
       |
       +-- Windows Preview Pane
              prevhost.exe -> COM DLL -> PreviewHandler child HWND
              -> WebViewPreviewHost -> WebView2 -> SVGA/PAG/VAP Web runtime
```

共同数据流：

1. 根据扩展名选择 SVGA、PAG 或 VAP MP4。
2. 读取整个文件为二进制数据。
3. 将文件内容编码为 Base64，并传入 Web 渲染层。
4. Web 运行时解析并循环播放动画；VAP 先从 MP4 box 提取 `vapc` JSON，再由 WebGL 合成 RGB/Alpha 画面。
5. 渲染层回传加载状态、错误和播放状态。

## 4. macOS 实现

### 4.1 Targets 与注册

- `svgapreView`：AppKit 生命周期、SwiftUI 主界面、系统 Quick Look 预览承载。
- `SVGAPreviewExtension`：Quick Look preview extension。
- 最低系统：macOS 14.0。
- 当前 Xcode 工程 target bundle id：宿主 `com.svgapag.preView`，扩展 `com.svgapag.preView.exten`。
- `HostApp/Info.plist` 导入 `com.bandian.svga`、`com.bandian.pag`，并为三种文档类型注册 `Viewer` 角色；MP4 使用系统 `public.mpeg-4`。
- `QuickLookExtension/Info.plist` 将上述三种 UTI 注册到 `com.apple.quicklook.preview`。
- 宿主 App 和扩展均启用 App Sandbox 与用户选择文件只读权限。
- Quick Look 扩展额外启用 `network.client`，供 WKWebView 的 WebContent/Networking 沙箱子进程通信；宿主 App 不包含网络权限。
- `svgapreView.xcodeproj` 链接并嵌入 `Vendor/libpag.xcframework`，并运行 `Scripts/normalize-embedded-frameworks.sh` 恢复 framework symlink 后重签。
- `Vendor/libpag.xcframework` metadata 宣称 `arm64` + `x86_64`，实际 Mach-O 只有 `arm64`；工程 target 级别固定 `ARCHS=arm64`。
- `Scripts/ensure-libpag-dsym.sh` 会为嵌入的 `libpag.framework` 准备 UUID 匹配的 dSYM，供 App Store archive/upload symbols 使用。

### 4.2 宿主 App 生命周期

入口为 `HostApp/SVGAPreviewHostApp.swift`：

1. `HostApplicationDelegate.main()` 手动安装 `NSApplication.delegate` 并调用 `NSApplicationMain`。
2. `HostWindowController` 显式拥有主窗口，避免系统恢复异常窗口状态时影响启动。
3. `applicationDidFinishLaunching`、Dock reopen 和 Finder open-file 事件都会调用 `showMainWindow()`。
4. `SVGAPreviewHostView` 负责侧边栏元数据、工具栏、拖放和空状态。
5. `QuickLookPreviewView` 在宿主 App 内使用 `QLPreviewView` 预览当前文件。

文件选择和状态在 `HostApp/HostPreviewModel.swift`：

- `openDocumentPicker()` 使用 `beginSheetModal` / `begin`，不阻塞 SwiftUI 主事件循环。
- 允许 `com.bandian.svga`、`com.bandian.pag` 与 MPEG-4 movie。
- `select(url:)` 创建 `PreviewDocument`，管理 security-scoped resource。
- `acceptDrop(providers:)` 支持从 Finder 拖入文件 URL。

`HostApp/PreviewDocument.swift` 只做文件 URL、扩展名、常规文件、文件大小和修改时间校验；不解析动画内容。

### 4.3 Quick Look 预览生命周期

生产入口为 `QuickLookExtension/PreviewViewController.swift`：

1. `preparePreviewOfFile(at:)` 通过 `PreviewFormat` 接受 `.svga`、`.pag` 和 `.mp4`。
2. `SVGAQuickLookHTMLBuilder` 读取预览文件，生成完整内联 HTML、样式、指标 UI、Base64 载荷和格式启动脚本。
3. 三种格式均走同一个 `WKWebView` 与 `PreviewWKWebViewBridge`。
4. `PreviewContainerView` 将 WKWebView edge-to-edge 嵌入 Quick Look 容器。
5. WK bridge 等待 JavaScript 发出 ready 消息，默认超时 5 秒；脚本错误和导航错误会抛给 Quick Look。

### 4.4 macOS Web runtime

- SVGA：`QuickLookExtension/Resources/index.min.js` 以普通 script 加载。
- PAG：builder 读取 `libpag.min.js` 与 `libpag.wasm`，编码为 data URL / Base64，再通过 ES module 动态导入。
- VAP：`vap-config-parser.js` 安全遍历 32 位、64 位和 size=0 MP4 box，解析 `vapc`；`vap.min.js` 使用 Blob URL、WebGL、静音循环和精确视频帧回调播放。
- 普通 MP4：未找到 `vapc` 时使用标准 `<video>` 播放，避免注册 `public.mpeg-4` 后损坏系统视频预览。
- HTML 不是模板文件，而是由 `SVGAQuickLookHTMLBuilder.swift` 动态生成。
- 文件载荷直接内联为 Base64；PAG runtime 和 wasm 也由 builder 编码进启动页面。
- JavaScript 通过 `previewReady`、`previewState`、`previewError`、`previewConsole` 四个 WKScriptMessage channel 回传状态。

这条 Web 路径是当前 Quick Look 生产路径。修改 builder 时必须同时验证 WK bridge、Quick Look 沙箱、PAG wasm 定位和大文件内存峰值。

### 4.5 原生 PAG 备用路径

`QuickLookExtension/NativePAGPreviewView.swift` 在 `canImport(libpag)` 时可加载 `PAGFile`、创建 `PAGView`、计算指标并循环播放。当前没有被 `PreviewViewController` 调用。

保留原因：

- 未来可作为原生 PAG 回退或性能实验入口。
- 当前生产入口避免在 Quick Look view service 中直接使用 crash-prone 的原生 OpenGL 路径。

## 5. Windows 实现

### 5.1 构建边界

- 语言与标准：C++20。
- 架构：仅 x64；仓库只提供 x64 WebView2 loader/import library。
- 构建系统：CMake 3.24+，仅允许 Windows。
- 输出：`BandianPreviewHandler.dll`、`WebView2Loader.dll` 和 `web/`。
- 运行依赖：Microsoft Edge WebView2 Evergreen Runtime。

`Vendor/WebView2Sdk` 提供固定版本的头文件、import library 与 loader DLL。安装脚本也可通过本地 `.local/WebView2Sdk` 或 `BANDIAN_WEBVIEW2_SDK_ROOT` 准备 SDK。

### 5.2 COM 与窗口生命周期

- `dllmain.cpp`：DLL 入口，导出 `DllGetClassObject`、`DllCanUnloadNow`。
- `ClassFactory.*`：实现 `IClassFactory`，创建 `PreviewHandler`。
- `ComModule.*`：保存模块实例并统计活动对象/锁，决定 DLL 是否可卸载。
- `PreviewHandler.*`：实现 `IPreviewHandler`、`IInitializeWithFile`、`IObjectWithSite`、`IOleWindow`。

Explorer 调用顺序的核心路径：

1. `Initialize` 保存文件路径。
2. `SetWindow` 保存父窗口与预览矩形。
3. `DoPreview` 调用 `EnsurePreviewWindow`。
4. handler 创建子 HWND，并用扩展名检测格式。
5. `WebViewPreviewHost` 初始化 WebView2；加载期间 GDI 绘制文本状态作为后备界面。
6. `SetRect` 和 `WM_SIZE` 同步调整 WebView2 controller bounds。
7. `Unload` 释放 WebView2 并销毁子窗口。

### 5.3 WebView2 数据流

`PreviewAssetResolver`：

- 从 DLL 所在目录查找三个格式页面之一。
- 验证共享资源、对应 runtime、PAG wasm，以及 VAP parser 存在。
- 将 WebView2 user-data 目录设为 `%LOCALAPPDATA%/BandianPreviewHandler/WebView2`。
- 将 `web/` 映射为 `https://bandian-preview.local/`。

`WebViewPreviewHost`：

1. 读取整个预览文件。
2. 构造包含格式、文件名、完整路径和 Base64 载荷的 JSON。
3. 创建 WebView2 environment/controller。
4. 订阅导航、WebMessage 与进程失败事件。
5. 页面发送 `state:bridge-ready` 后，通过 `PostWebMessageAsJson` 投递载荷。
6. 将 `state:` 和 `error:` 消息交回 `PreviewHandler` 显示并写日志。

Windows Web 层：

- `shared-bridge.js`：接收 native 消息、Base64 解码、指标/错误 UI、10 秒载荷超时。
- `svga-renderer.js`：SVGA Parser/Player、Blob URL、播放进度。
- `pag-renderer.js`：动态导入 libpag、fetch wasm、创建 PAGView。
- `vap-renderer.js`：提取 `vapc`，调用 Tencent VAP WebGL 播放器，并为普通 MP4 提供 `<video>` 回退。
- `memory-estimator.js`：与 Swift / macOS builder 同类的经验内存估算。
- `shared-metrics.css`：两个格式共享的预览界面样式。

### 5.4 注册模型

当前 CLSID：`{D5875B64-6C54-4841-A5F8-CF5A68320019}`。

注册脚本写入：

- `.svga` / `.pag` / `.mp4` 的 Preview Handler ShellEx binding。
- `Bandian.PreviewHandler` ProgID。
- CLSID、`InprocServer32`、`ThreadingModel=Apartment`。
- 系统 `Prevhost.exe` AppID：`{6D2B5079-2F0B-48DD-AB7F-97CEC514D30B}`。
- PreviewHandlers 全局目录项。
- `DisableLowILProcessIsolation=1`。

安装不会替换扩展名默认文件关联。卸载模式会移除 handler 专属键，并清理历史自定义 AppID。

### 5.5 Windows 安装与发布

`WindowsPreviewHandler/installer/register-preview-handler.ps1` 支持：

- 管理员检查。
- `-InstallDependencies` 安装 Visual Studio Build Tools 与 WebView2 Runtime。
- `-BuildFromSource` 配置并构建 CMake x64 Release。
- 缺少 vendored SDK 时下载 WebView2 NuGet SDK 到 `.local/WebView2Sdk`。
- `-WhatIf` dry-run。
- `-Unregister` 卸载注册表项。

`WindowsPreviewHandler/installer/prepare-release.ps1` 将 DLL、WebView2Loader、`web/`、源码、脚本、文档、第三方声明和 VAP 许可证组装到 `WindowsPreviewHandler/dist/package/`。在 macOS 工作区中通常无法产出 Windows DLL，只能 staging 源码和 web assets。

## 6. 内存指标

指标是经验估算，不是进程 RSS 或 GPU 实测值。

- SVGA：RGBA surface、三份活动 surface、短帧缓存、解压模型和图片解码开销。
- PAG：优先使用可得 graphics memory，再加 surface 与载荷开销；无数据时按是否包含视频使用回退系数。
- VAP：输出合成 surface、解码视频 surface、动态资源与载荷开销。
- Swift 公式位于 `QuickLookExtension/PreviewMemoryEstimator.swift`。
- macOS Web builder 内联 JavaScript 公式。
- Windows Web 公式位于 `WindowsPreviewHandler/web/memory-estimator.js`。

修改估算算法时要同步三处，否则两个平台会显示不同结果。

## 7. 构建与发布

### 7.1 macOS Debug 构建

```bash
xcodebuild -project svgapreView.xcodeproj \
  -scheme svgapreView \
  -configuration Debug \
  -destination 'platform=macOS' build
```

### 7.2 macOS ZIP / DMG

生成 ZIP：

```bash
./Scripts/package-macos-plugin.sh
```

可通过 `MACOS_SIGNING_IDENTITY` 指定 Developer ID Application 或 Apple Development 证书。脚本会拒绝 ad-hoc 签名。

生成 DMG 前必须先生成 ZIP 目录：

```bash
./Scripts/package-macos-dmg.sh
```

默认发布构建固定使用 `platform=macOS,arch=arm64`。面向他人电脑的可信分发仍需要 Developer ID 签名与公证。

### 7.3 Mac App Store 归档

```bash
DEVELOPMENT_TEAM=<team id> ./Scripts/archive-mac-app-store.sh
```

脚本会归档 Release，准备并验证 `libpag.framework.dSYM`，再验证宿主 App 与扩展签名、sandbox entitlement、`get-task-allow` 和 archive dSYM UUID 完整性。

### 7.4 Windows 构建

在 x64 Windows 开发环境中：

```powershell
cmake -S WindowsPreviewHandler -B WindowsPreviewHandler/build -A x64
cmake --build WindowsPreviewHandler/build --config Release
```

一站式依赖安装、构建与注册：

```powershell
powershell -ExecutionPolicy Bypass -File .\WindowsPreviewHandler\installer\register-preview-handler.ps1 `
  -InstallDependencies `
  -BuildFromSource
```

真实发布前必须在 Windows 上完成 Explorer Preview Pane、错误文件、卸载和注册表回滚测试。

## 8. 自动化与验证

- `Scripts/tests/test-host-preview-model.sh`：检查宿主生命周期、非阻塞文件选择、Finder open-file 入口，并用 `swiftc` 运行 `PreviewDocument` 单元级测试。
- `Scripts/tests/test-app-store-readiness.sh`：检查签名、资源、隐私清单、entitlements、bundle id、架构、Legacy WebView 移除等发布约束。
- `Scripts/tests/test-quicklook-web-preview.sh`：编译 WKWebView harness，用真实 `.svga` / `.pag` / VAP `.mp4` 样本等待首帧 ready。
- `Scripts/tests/test-vap-mp4-parser.mjs`：覆盖普通/64 位/size=0/嵌套/损坏 MP4 box，并验证真实 VAP fixture。
- `Scripts/tests/test-windows-vap-preview.sh`：验证 Windows `.mp4` 格式检测、资源、安装注册与 VAP 播放参数。
- `Scripts/tests/test-validate-macos-signature.sh`：验证签名检查脚本会拒绝 ad-hoc，并在本机存在真实开发证书时接受 Team ID。
- 仓库没有 Xcode test target；当前自动化以 shell smoke test 和构建验证为主。
- Windows 侧没有在当前 macOS 工作区完成真实 CMake build 或 Explorer 验证。

## 9. 诊断手册

### macOS

- Quick Look 缓存：运行 `qlmanage -r` 和 `qlmanage -r cache`。
- 扩展未注册：确认宿主 App 已至少启动一次，且扩展被嵌入 `Contents/PlugIns`。
- JS 资源缺失：检查扩展 bundle 中的 SVGA/PAG/VAP runtime、PAG wasm 和 VAP parser。
- 超时：SVGA/PAG ready 默认 5 秒，VAP 默认 15 秒；查看 subsystem `com.bandian.animationpreview` 的系统日志。
- 点击“打开”后全应用无响应：先用 TextEdit 的“文件 > 打开”做对照。若 TextEdit 也在 60 秒后记录 `NSSavePanel.m:448` 和 `Advance to configuration phase semaphore timed out`，问题属于 macOS Open/Save Panel，而不是 `HostPreviewModel`。
- 上述系统故障的已知证据包括 `com.apple.CloudDocs.iCloudDriveFileProvider` 域不存在、`NSFileProviderErrorDomain -2001/-2014`、`BRCloudDocsErrorDomain 81` 和 `com.apple.bird` 连接失效。安全恢复方式是在系统设置的 Apple Account > iCloud 中关闭并重新开启 iCloud 云盘，让系统重建 File Provider 域；不要直接删除 File Provider 数据库。
- `NSOpenPanel()` 构造本身会同步等待系统 XPC，因此将 `runModal()` 改成 `beginSheetModal` 无法解决上述系统级故障。应用仍使用异步 Sheet，以避免正常情况下阻塞 SwiftUI 事件循环。
- 全屏崩溃：确认入口仍使用 Web 路径，不要直接恢复原生 PAG，除非已验证 Quick Look view service 线程模型。

### Windows

- 日志：`%LOCALAPPDATA%\BandianPreviewHandler\BandianPreviewHandler.log`。
- 空白页：确认 Evergreen WebView2 Runtime、`WebView2Loader.dll` 和完整 `web/` 目录存在。
- 未触发 handler：核对 `WindowsPreviewHandler/docs/registration.md` 中的注册表项。
- 缓存状态：重启 Explorer 或结束 `prevhost.exe` 后重试。
- 页面等待超时：检查 native host 是否收到 `state:bridge-ready`，以及 bootstrap JSON 是否成功投递。

## 10. 风险与技术债

- 当前 bundle id 与日志 subsystem 分属不同命名约定；若要统一，需要同步源码日志、脚本和文档。
- Windows 实现尚未在当前 macOS 工作区进行真实构建和 Explorer 验证。
- `.mp4` Preview Handler 注册会取代现有 MP4 preview provider；普通视频回退仍必须在目标 Windows 机器验证。
- 两个平台会把整个动画文件 Base64 化，峰值内存至少包含原始 bytes、Base64 字符串和解码副本；大文件需要重点测试。
- macOS 生产路径统一使用 WKWebView；原生 PAG 仍是未启用的备用实现。
- vendored libpag 的 XCFramework metadata 声明 x86_64，但实际 Mach-O 只有 arm64。
- 内存估算逻辑存在三份实现，容易漂移。
- `project.yml` 不能作为无损工程源，重新生成工程可能丢资源、脚本、签名和二进制依赖配置。
- 根目录存在空骨架目录，容易误导新开发者。
- 仓库没有 Xcode 测试 target；平台宿主行为仍依赖手工 smoke test。

## 11. 修改检查清单

新增格式时：

1. 更新 macOS UTI、Quick Look supported content types 和 `PreviewFormat`。
2. 为 macOS builder 增加 runtime 与 bootstrap。
3. 更新 Windows `DetectFormat`、asset resolver、HTML 与 renderer。
4. 更新 Windows 注册脚本的扩展名列表。
5. 更新安装说明、验证清单、本知识库和索引。

更新渲染运行时时：

1. 同步检查 macOS QuickLook resources、共享资源和 Windows web vendor 副本。
2. 验证 wasm 的定位/内联方式。
3. 验证 Quick Look bridge ready 和 WebView2 bridge ready。
4. 用有效、损坏、大尺寸和含视频的样本测试。

修改 bundle id / 签名 / 发布配置时：

1. 同步 `svgapreView.xcodeproj/project.pbxproj`、Info.plist、entitlements 和验证脚本。
2. 明确是否继续保留 `com.bandian.animationpreview` 作为日志 subsystem。
3. 重新运行 App Store readiness 检查。
4. 不要仅修改 `project.yml` 后重生成工程，除非已补齐当前 Xcode 工程中的手写配置。
