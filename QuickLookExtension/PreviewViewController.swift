import Cocoa
import OSLog
import Quartz
import WebKit

@objc(PreviewViewController)
final class PreviewViewController: NSViewController, QLPreviewingController {
    private let logger = Logger(subsystem: "com.bandian.animationpreview", category: "PreviewViewController")
    private let wkBridge = PreviewWKWebViewBridge()
    private let containerView = PreviewContainerView()

    private lazy var wkWebView: WKWebView = {
        wkBridge.makeWebView()
    }()

    override func loadView() {
        view = containerView
    }

    func preparePreviewOfFile(at url: URL) async throws {
        let format = try PreviewFormat(fileURL: url)
        logger.notice("Preparing preview for \(url.lastPathComponent, privacy: .public) as \(String(describing: format), privacy: .public)")

        let htmlBuilder = SVGAQuickLookHTMLBuilder()
        let html = try htmlBuilder.makePreviewHTML(for: url, format: format)
        guard let baseURL = Bundle.main.resourceURL else {
            throw SVGAQuickLookError.missingJavaScript
        }

        // Both renderers use the same local WKWebView bridge. This avoids the
        // deprecated Legacy WebView API while keeping PAG off its crash-prone
        // native OpenGL path inside the Quick Look view service.
        wkBridge.beginLoading()
        await MainActor.run {
            containerView.embed(wkWebView)
            wkWebView.loadHTMLString(html, baseURL: baseURL)
        }
        let timeout: UInt64 = format == .vap ? 15_000_000_000 : 5_000_000_000
        try await wkBridge.waitUntilReady(timeoutNanoseconds: timeout)
    }
}
