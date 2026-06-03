import Cocoa
import OSLog
import Quartz
import WebKit

@objc(PreviewViewController)
final class PreviewViewController: NSViewController, QLPreviewingController {
    private let logger = Logger(subsystem: "com.bandian.svgapreview", category: "PreviewViewController")
    private let legacyBridge = PreviewLegacyWebViewBridge()
    private let containerView = PreviewContainerView()
    private let nativePAGPreviewView = NativePAGPreviewView()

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

        switch format {
        case .svga:
            // Build a fully self-contained SVGA preview page so Quick Look can render it without external files.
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
        case .pag:
            await MainActor.run {
                containerView.embed(nativePAGPreviewView)
                nativePAGPreviewView.configure(fileURL: url)
            }
        }
    }
}
