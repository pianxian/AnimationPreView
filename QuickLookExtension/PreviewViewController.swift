import Cocoa
import OSLog
import Quartz
import WebKit

@objc(PreviewViewController)
final class PreviewViewController: NSViewController, QLPreviewingController {
    private let logger = Logger(subsystem: "com.bandian.svgapreview", category: "PreviewViewController")
    private let legacyBridge = PreviewLegacyWebViewBridge()
    private let containerView = PreviewContainerView()

    private let webView: WebView = {
        let webView = WebView(frame: .zero, frameName: nil, groupName: nil)!
        webView.drawsBackground = false
        webView.translatesAutoresizingMaskIntoConstraints = false
        return webView
    }()

    override func loadView() {
        view = containerView
        webView.frameLoadDelegate = legacyBridge
    }

    func preparePreviewOfFile(at url: URL) async throws {
        let format = try PreviewFormat(fileURL: url)
        logger.notice("Preparing preview for \(url.lastPathComponent, privacy: .public) as \(String(describing: format), privacy: .public)")

        // Keep both SVGA and PAG on the Web path inside Quick Look.
        // The native libpag view is fine in some hosts, but Quick Look's full-screen view service
        // can crash when its OpenGL surface is updated off the expected main-thread flow.
        let htmlBuilder = SVGAQuickLookHTMLBuilder()
        let html = try htmlBuilder.makePreviewHTML(for: url, format: format)
        guard let baseURL = Bundle.main.resourceURL else {
            throw SVGAQuickLookError.missingJavaScript
        }

        legacyBridge.beginLoading()
        await MainActor.run {
            containerView.embed(webView)
            webView.mainFrame.loadHTMLString(html, baseURL: baseURL)
        }
        try await legacyBridge.waitUntilReady()
    }
}
