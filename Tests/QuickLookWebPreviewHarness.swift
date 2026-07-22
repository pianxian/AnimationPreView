import Cocoa
import Foundation
import WebKit

@main
struct QuickLookWebPreviewHarness {
    @MainActor
    static func main() async {
        let filePaths = Array(CommandLine.arguments.dropFirst())
        guard !filePaths.isEmpty else {
            fputs("Usage: QuickLookWebPreviewHarness file.svga file.pag\n", stderr)
            exit(2)
        }

        NSApplication.shared.setActivationPolicy(.accessory)
        var retainedWindows: [NSWindow] = []
        var retainedWebViews: [WKWebView] = []
        var retainedBridges: [PreviewWKWebViewBridge] = []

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
                try await bridge.waitUntilReady(timeoutNanoseconds: 20_000_000_000)

                print("PASS: \(fileURL.lastPathComponent) (\(format.displayName))")
                fflush(stdout)
            } catch {
                print("FAIL: \(fileURL.lastPathComponent): \(error.localizedDescription)")
                fflush(stdout)
                exit(1)
            }
        }

        exit(0)
    }
}
