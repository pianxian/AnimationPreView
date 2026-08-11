import Cocoa
import Foundation
import WebKit

@main
struct QuickLookWebPreviewHarness {
    @MainActor
    static func main() async {
        let filePaths = Array(CommandLine.arguments.dropFirst())
        guard !filePaths.isEmpty else {
            fputs("Usage: QuickLookWebPreviewHarness file.svga file.pag file.mp4\n", stderr)
            exit(2)
        }

        NSApplication.shared.setActivationPolicy(.accessory)
        var retainedWindows: [NSWindow] = []
        var retainedWebViews: [WKWebView] = []
        var retainedBridges: [PreviewWKWebViewBridge] = []
        let expectsMP4Warning = ProcessInfo.processInfo.environment["EXPECT_MP4_WARNING"] == "1"

        for filePath in filePaths {
            let fileURL = URL(fileURLWithPath: filePath)
            do {
                let format = try PreviewFormat(fileURL: fileURL)
                let html = try SVGAQuickLookHTMLBuilder().makePreviewHTML(for: fileURL, format: format)
                guard let baseURL = Bundle.main.resourceURL else {
                    throw SVGAQuickLookError.missingJavaScript
                }

                let bridge = PreviewWKWebViewBridge()
                let webView = bridge.makeWebView()
                let window = NSWindow(
                    contentRect: NSRect(x: 0, y: 0, width: 960, height: 640),
                    styleMask: [.borderless],
                    backing: .buffered,
                    defer: false
                )
                window.contentView = webView
                window.orderFrontRegardless()
                retainedWindows.append(window)
                retainedWebViews.append(webView)
                retainedBridges.append(bridge)

                bridge.beginLoading()
                webView.loadHTMLString(html, baseURL: baseURL)
                if expectsMP4Warning {
                    var receivedFailure = false
                    do {
                        try await bridge.waitUntilReady(timeoutNanoseconds: 20_000_000_000)
                    } catch {
                        receivedFailure = true
                    }
                    guard receivedFailure else {
                        throw SVGAQuickLookError.javaScript("Expected invalid MP4 playback to fail")
                    }

                    try await Task.sleep(nanoseconds: 100_000_000)
                    let warningState = try await webView.evaluateJavaScript(
                        "[String(document.getElementById('playbackWarning').hidden), document.getElementById('playbackWarningTitle').textContent, String(document.getElementById('playbackWarningMessage').textContent.length > 0), document.getElementById('meta').textContent, document.getElementById('progress').textContent].join('|')"
                    ) as? String
                    let expectedWarningState = [
                        "false",
                        QuickLookStrings.unableToPlay,
                        "true",
                        QuickLookStrings.mp4WarningTitle,
                        QuickLookStrings.unableToPlay
                    ].joined(separator: "|")
                    guard warningState == expectedWarningState else {
                        throw SVGAQuickLookError.javaScript("MP4 warning UI was not visible: \(warningState ?? "nil")")
                    }

                    print("PASS: \(fileURL.lastPathComponent) shows MP4 playback warning")
                    fflush(stdout)
                } else {
                    try await bridge.waitUntilReady(timeoutNanoseconds: 20_000_000_000)
                }

                if let snapshotDirectory = ProcessInfo.processInfo.environment["SNAPSHOT_DIR"] {
                    try FileManager.default.createDirectory(
                        at: URL(fileURLWithPath: snapshotDirectory, isDirectory: true),
                        withIntermediateDirectories: true
                    )
                    try await Task.sleep(nanoseconds: 300_000_000)
                    let image = try await webView.takeSnapshot(configuration: nil)
                    guard
                        let tiffData = image.tiffRepresentation,
                        let bitmap = NSBitmapImageRep(data: tiffData),
                        let pngData = bitmap.representation(using: .png, properties: [:])
                    else {
                        throw SVGAQuickLookError.javaScript("Unable to encode preview snapshot")
                    }
                    let snapshotURL = URL(fileURLWithPath: snapshotDirectory, isDirectory: true)
                        .appendingPathComponent(fileURL.deletingPathExtension().lastPathComponent + ".png")
                    try pngData.write(to: snapshotURL)
                }

                if !expectsMP4Warning {
                    print("PASS: \(fileURL.lastPathComponent) (\(format.displayName))")
                    fflush(stdout)
                }
            } catch {
                print("FAIL: \(fileURL.lastPathComponent): \(error.localizedDescription)")
                fflush(stdout)
                exit(1)
            }
        }

        exit(0)
    }
}
