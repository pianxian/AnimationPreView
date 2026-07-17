import Cocoa
import OSLog
import Quartz
import WebKit

@objc(PreviewViewController)
final class PreviewViewController: NSViewController, QLPreviewingController {
    private let logger = Logger(subsystem: "com.bandian.svgapreview", category: "PreviewViewController")
    private let legacyBridge = PreviewLegacyWebViewBridge()
    private let wkBridge = PreviewWKWebViewBridge()
    private let containerView = PreviewContainerView()

    private let webView: WebView = {
        let webView = WebView(frame: .zero, frameName: nil, groupName: nil)!
        webView.drawsBackground = false
        webView.translatesAutoresizingMaskIntoConstraints = false
        return webView
    }()

    private lazy var wkWebView: WKWebView = {
        wkBridge.makeWebView()
    }()

    override func loadView() {
        view = containerView
        webView.frameLoadDelegate = legacyBridge
    }

    func preparePreviewOfFile(at url: URL) async throws {
        let format = try PreviewFormat(fileURL: url)
        logger.notice("Preparing preview for \(url.lastPathComponent, privacy: .public) as \(String(describing: format), privacy: .public)")

        let htmlBuilder = SVGAQuickLookHTMLBuilder()
        let html = try htmlBuilder.makePreviewHTML(for: url, format: format)
        guard let baseURL = Bundle.main.resourceURL else {
            throw SVGAQuickLookError.missingJavaScript
        }

        switch format {
        case .svga:
            legacyBridge.beginLoading()
            await MainActor.run {
                containerView.embed(webView)
                webView.mainFrame.loadHTMLString(html, baseURL: baseURL)
            }
            try await legacyBridge.waitUntilReady()
        case .pag:
            // libpag uses modern JavaScript syntax that the legacy WebView cannot execute.
            // WKWebView keeps PAG on the stable web path without the native OpenGL crash risk.
            wkBridge.beginLoading()
            await MainActor.run {
                containerView.embed(wkWebView)
                wkWebView.loadHTMLString(html, baseURL: baseURL)
            }
            try await wkBridge.waitUntilReady()
        }
    }
}
