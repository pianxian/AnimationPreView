# svgapreView 项目知识库

<!-- 维护注释：架构或打包流程变化时，请同步更新本文与 Docs/INDEX.md。第三方压缩资源不纳入人工索引。 -->

最后扫描：2026-07-17

扫描基线：`main` 分支，提交 `9b65d49` 及当前工作树

适用范围：macOS Quick Look、Windows Explorer Preview Handler、共享运行时与发布脚本

## 1. 项目定位

svgapreView 为 `.svga` 和 `.pag` 动画文件提供系统级预览：

- macOS：宿主 App 嵌入 Quick Look App Extension，Finder 选中文件后按空格预览。
- Windows：原生 C++ COM Preview Handler 运行于 `prevhost.exe`，用 WebView2 渲染动画。
- 两个平台都将文件载荷交给浏览器侧运行时，显示尺寸、帧率、帧数和预估内存。

当前实现不是单一跨平台二进制。macOS 与 Windows 共用产品目标和部分渲染思路，但构建、注册、打包和宿主生命周期完全独立。

## 2. 事实来源优先级

遇到文档与代码不一致时，按以下顺序判断：

1. 平台入口和实现代码。
2. 构建配置：`svgapreView.xcodeproj/project.pbxproj`、`project.yml`、`WindowsPreviewHandler/CMakeLists.txt`。
3. 安装和打包脚本。
4. 本知识库及 `Docs/INDEX.md`。
5. 其他规划文档。

已知过期内容：

- `Docs/ROADMAP.md` 仍将 Windows 和 macOS PAG 列为后续目标，实际代码均已接入。
- `WindowsPlan/README.txt` 声称仓库只有 macOS 实现，实际已有 Windows COM/WebView2 实现。
- `Docs/PAG-INTEGRATION.md` 建议生产环境优先使用原生 PAG；当前 macOS Quick Look 实际统一走 Web 渲染，以规避全屏 Quick Look 服务中的 OpenGL/线程崩溃。

## 3. 总体架构

```text
Finder / Explorer
       |
       +-- macOS Quick Look
       |      Host App -> App Extension -> PreviewViewController
       |      -> HTML Builder -> WKWebView (SVGA / PAG)
       |
       +-- Windows Preview Pane
              prevhost.exe -> COM DLL -> PreviewHandler child HWND
              -> WebViewPreviewHost -> WebView2 -> SVGA/PAG Web runtime
```

两条路径的共同数据流：

1. 根据文件扩展名选择 SVGA 或 PAG。
2. 读取整个文件为二进制数据。
3. 将文件内容编码为 Base64，并传入 Web 渲染层。
4. Web 运行时解析并循环播放动画。
5. 渲染层回传加载状态、错误与播放状态。

## 4. macOS 实现

### 4.1 Targets 与注册

- `svgapreView`：AppKit 管理窗口、SwiftUI 承载内容的宿主 App，Bundle ID 为 `com.bandian.animationpreview`。
- `SVGAPreviewExtension`：Quick Look 扩展，Bundle ID 为 `com.bandian.animationpreview.quicklook`。
- 最低系统：macOS 14.0。
- `HostApp/Info.plist` 导入 `com.bandian.svga` 和 `com.bandian.pag` UTI，并以 `Viewer` 角色注册文档类型。
- `QuickLookExtension/Info.plist` 将两个 UTI 注册到 `com.apple.quicklook.preview`。
- 宿主 App 和扩展均启用 App Sandbox；扩展只读访问用户所选文件。
- 目标架构为 Apple Silicon `arm64`，与当前 vendored libpag 二进制一致。
- 扩展包含 `network.client`，供 WKWebView 的 WebContent/Networking 沙箱子进程通信；宿主 App 不包含网络权限。

`project.yml` 是 XcodeGen 风格的高层项目描述，但已检入的 `svgapreView.xcodeproj` 还包含资源、libpag framework 和 framework 规范化脚本等额外配置。修改工程时应检查二者是否需要同步。

### 4.2 预览生命周期

入口为 `QuickLookExtension/PreviewViewController.swift`：

1. `preparePreviewOfFile(at:)` 创建 `PreviewFormat`，只接受 `.svga` 和 `.pag`。
2. `SVGAQuickLookHTMLBuilder` 读取文件，并生成内联载荷、样式、指标 UI 和格式启动脚本。
3. SVGA 和 PAG 均使用 `WKWebView` 与 `PreviewWKWebViewBridge`。
4. PAG 通过动态 `import()` 加载 libpag ES module。
5. `PreviewContainerView` 嵌入 WKWebView，并使用扩展资源目录作为 `baseURL` 加载 HTML。
6. bridge 等待 JavaScript 发出 ready 消息，默认超时 5 秒；解析或导航失败会向 Quick Look 抛错。

两种格式都走现代 WebKit 路径。已移除弃用的 Legacy WebView；`NativePAGPreviewView.swift` 仍是未启用的替代实现。

### 4.3 macOS 渲染资源

- SVGA：`QuickLookExtension/Resources/index.min.js`。
- PAG：`QuickLookExtension/Resources/libpag.min.js` 与 `libpag.wasm`；builder 将两者编码进页面，runtime 以 data URL 动态导入。
- HTML：运行时由 `SVGAQuickLookHTMLBuilder.swift` 动态生成，不是独立模板文件。
- 文件载荷：直接内联为 Base64；PAG runtime 与 wasm 也由 builder 读取后编码进启动页面。
- 状态桥：JavaScript 调用 `ready/state/error/console`，映射到 WKScriptMessage channel。

`PreviewWKWebViewBridge` 使用 `previewReady`、`previewState`、`previewError` 和 `previewConsole` 四个 WKScriptMessage channel。SVGA 与 PAG 均依赖该 bridge；修改 builder 时必须同时验证 WK bridge 与 Quick Look 沙箱行为。

### 4.4 原生 PAG 备用路径

`NativePAGPreviewView` 在可导入 `libpag` 时可加载 `PAGFile`、创建 `PAGView`、计算指标并循环播放。当前未由 `PreviewViewController` 调用，原因记录在入口代码注释中：Quick Look 全屏 view service 可能因 OpenGL surface 的线程更新而崩溃。

`Vendor/libpag.xcframework` 仍被 Xcode 工程链接和嵌入。`Scripts/normalize-embedded-frameworks.sh` 在签名前恢复 framework symlink 结构，然后重签 framework 与扩展。

## 5. Windows 实现

### 5.1 构建边界

- 语言与标准：C++20。
- 架构：仅 x64；仓库只提供 x64 WebView2 loader/import library。
- 构建系统：CMake 3.24+，仅允许 Windows。
- 输出：`BandianPreviewHandler.dll`、`WebView2Loader.dll` 和 `web/`。
- 运行依赖：Microsoft Edge WebView2 Evergreen Runtime。

`Vendor/WebView2Sdk` 提供固定版本的头文件、import library 与 loader DLL。也可通过 `BANDIAN_WEBVIEW2_SDK_ROOT` 指向外部 SDK。

### 5.2 COM 与窗口生命周期

- `dllmain.cpp`：DLL 入口，导出 `DllGetClassObject`、`DllCanUnloadNow`。
- `ClassFactory.*`：实现 `IClassFactory`，创建 `PreviewHandler`。
- `ComModule.*`：保存模块实例并统计活动对象/锁，决定 DLL 是否可卸载。
- `PreviewHandler.*`：实现 `IPreviewHandler`、`IInitializeWithFile`、`IObjectWithSite`、`IOleWindow`。

Explorer 调用顺序的核心路径：

1. `Initialize` 保存文件路径。
2. `SetWindow` 保存父窗口与预览矩形。
3. `DoPreview` 调用 `EnsurePreviewWindow`。
4. handler 创建子 HWND，并按扩展名检测格式。
5. `WebViewPreviewHost` 初始化 WebView2；加载期间 GDI 绘制文本状态作为后备界面。
6. `SetRect` 和 `WM_SIZE` 同步调整 WebView2 controller bounds。
7. `Unload` 释放 WebView2 并销毁子窗口。

### 5.3 WebView2 数据流

`PreviewAssetResolver`：

- 从 DLL 目录查找 `web/svga-preview.html` 或 `web/pag-preview.html`。
- 验证对应 HTML 与 web 根目录存在。
- 将用户数据目录设为 `%LOCALAPPDATA%/BandianPreviewHandler/WebView2`。

`WebViewPreviewHost`：

1. 读取整个预览文件。
2. 构造包含格式、文件名和 Base64 载荷的 JSON。
3. 创建 WebView2 environment/controller。
4. 将本地 `web/` 映射为虚拟 HTTPS host。
5. 订阅导航、WebMessage 与进程失败事件。
6. 页面 bridge ready 后，通过 `PostWebMessageAsJson` 发送载荷。
7. 将 `state:` 和 `error:` 消息交回 `PreviewHandler` 显示并写日志。

Windows Web 层按职责拆分：

- `shared-bridge.js`：接收原生消息、Base64 解码、指标/错误 UI、10 秒载荷超时。
- `svga-renderer.js`：SVGA Parser/Player、Blob URL、播放进度。
- `pag-renderer.js`：动态导入 libpag、加载 wasm、创建 PAGView。
- `memory-estimator.js`：与 Swift 端同类的经验内存估算公式。
- `shared-metrics.css`：两个格式共享的预览界面样式。

### 5.4 注册模型

当前 CLSID：`{D5875B64-6C54-4841-A5F8-CF5A68320019}`。注册脚本以管理员权限写入：

- `.svga` / `.pag` 的 Preview Handler ShellEx binding。
- `Bandian.PreviewHandler` ProgID。
- CLSID、`InprocServer32`、`ThreadingModel=Apartment`。
- 系统 `Prevhost.exe` AppID：`{6D2B5079-2F0B-48DD-AB7F-97CEC514D30B}`。
- PreviewHandlers 全局目录项。

安装不会替换扩展名的默认文件关联。卸载模式会移除上述 handler 专属键，并清理历史自定义 AppID。

## 6. 内存指标

指标是经验估算，不是进程 RSS 或 GPU 实测值。

- SVGA：RGBA surface、三份活动 surface、短帧缓存、解压模型和图片解码开销。
- PAG：优先使用可得的 graphics memory，再加 surface 与载荷开销；无数据时按是否包含视频使用回退系数。
- Swift 公式位于 `PreviewMemoryEstimator.swift`。
- Windows Web 公式位于 `WindowsPreviewHandler/web/memory-estimator.js`。
- macOS 当前 Web builder 内还内联了一份 JavaScript 公式。

修改估算算法时要同步三处，否则两个平台会显示不同结果。

## 7. 构建与发布

### 7.1 macOS

直接构建：

```bash
xcodebuild -project svgapreView.xcodeproj \
  -scheme svgapreView \
  -configuration Debug \
  -destination 'platform=macOS' build
```

生成 ZIP：

```bash
./Scripts/package-macos-plugin.sh
```

生成 DMG 前必须先生成 ZIP 目录：

```bash
./Scripts/package-macos-dmg.sh
```

默认发布构建固定使用 `platform=macOS,arch=arm64`。面向其他 Mac 的可信分发仍需要 Developer ID 签名与公证。

### 7.2 Windows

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

发布目录由 `installer/prepare-release.ps1` 组装。真实发布前必须在 Windows 上完成 Explorer Preview Pane、错误文件、卸载和注册表回滚测试。

## 8. 诊断手册

### macOS

- Quick Look 缓存：运行 `qlmanage -r` 和 `qlmanage -r cache`。
- 扩展未注册：确认宿主 App 已至少启动一次，且扩展被嵌入 `Contents/PlugIns`。
- JS/PAG 资源缺失：检查扩展 bundle 中的 `index.min.js`、`libpag.min.js`、`libpag.wasm`。
- 超时：bridge 等待 ready 默认 5 秒；查看 subsystem `com.bandian.animationpreview` 的系统日志。
- 点击“打开”后全应用无响应：先用 TextEdit 的“文件 > 打开”做对照。若 TextEdit 也在 60 秒后记录 `NSSavePanel.m:448` 和 `Advance to configuration phase semaphore timed out`，问题属于 macOS Open/Save Panel，而不是 `HostPreviewModel`。
- 上述系统故障的已知证据包括 `com.apple.CloudDocs.iCloudDriveFileProvider` 域不存在、`NSFileProviderErrorDomain -2001/-2014`、`BRCloudDocsErrorDomain 81` 和 `com.apple.bird` 连接失效。安全恢复方式是在系统设置的 Apple Account > iCloud 中关闭并重新开启 iCloud 云盘，让系统重建 File Provider 域；不要直接删除 File Provider 数据库。
- `NSOpenPanel()` 构造本身会同步等待系统 XPC，因此将 `runModal()` 改成 `beginSheetModal` 无法解决上述系统级故障。应用仍使用异步 Sheet，以避免正常情况下阻塞 SwiftUI 事件循环。
- 全屏崩溃：确认入口仍使用 Web 路径，不要直接恢复原生 PAG，除非已验证 Quick Look view service 线程模型。

### Windows

- 日志：`%LOCALAPPDATA%\BandianPreviewHandler\BandianPreviewHandler.log`。
- 空白页：确认 Evergreen WebView2 Runtime、`WebView2Loader.dll` 和完整 `web/` 目录存在。
- 未触发 handler：核对 `WindowsPreviewHandler/docs/registration.md` 中的注册表项。
- 缓存状态：重启 Explorer 或结束 `prevhost.exe` 后重试。
- 页面等待超时：检查 native host 是否收到 `bridge-ready`，以及 bootstrap JSON 是否成功投递。

## 9. 风险与技术债

- Windows 实现尚未在当前 macOS 工作区进行真实构建和 Explorer 验证。
- 两个平台会把整个动画文件 Base64 化，峰值内存至少包含原始 bytes、Base64 字符串和解码副本；大文件需要重点测试。
- macOS 生产路径统一使用 WKWebView；原生 PAG 仍是未启用的备用实现。
- vendored libpag 的 XCFramework metadata 声明 x86_64，但实际 Mach-O 只有 arm64，因此当前版本不支持 Intel Mac。
- 内存估算逻辑存在三份实现，容易漂移。
- `project.yml` 不能完整表达已检入 Xcode 工程的 libpag 与脚本配置，重新生成工程可能丢配置。
- 根目录与部分规划文档没有随代码演进更新，开发时应优先使用本知识库和实际入口代码。
- 仓库没有自动化测试 target；当前验证主要依赖构建与两个系统宿主中的手工 smoke test。

## 10. 修改检查清单

新增格式时：

1. 更新 macOS UTI、Quick Look supported content types 和 `PreviewFormat`。
2. 为 macOS builder 增加 runtime 与 bootstrap。
3. 更新 Windows `DetectFormat`、asset resolver、HTML 与 renderer。
4. 更新 Windows 注册脚本的扩展名列表。
5. 更新两个平台的安装说明、验证清单、本知识库和索引。

更新渲染运行时时：

1. 同步检查 macOS QuickLook resources、共享资源和 Windows web vendor 副本。
2. 验证 wasm 的定位/内联方式。
3. 验证 Quick Look bridge ready 和 WebView2 bridge ready。
4. 用有效、损坏、大尺寸和含视频的样本测试。
