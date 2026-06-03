import Cocoa
import Quartz
import WebKit

@objc(PreviewViewController)
final class PreviewViewController: NSViewController, QLPreviewingController {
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
        // Build a fully self-contained preview page so Quick Look can render supported animation files reliably.
        let htmlBuilder = SVGAQuickLookHTMLBuilder()
        let format = try PreviewFormat(fileURL: url)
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
            wkBridge.beginLoading()
            await MainActor.run {
                containerView.embed(wkWebView)
                wkWebView.loadHTMLString(html, baseURL: baseURL)
            }
            try await wkBridge.waitUntilReady()
        }
    }
}
