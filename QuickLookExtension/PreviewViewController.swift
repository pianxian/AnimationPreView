import Cocoa
import Quartz
import WebKit

@objc(PreviewViewController)
final class PreviewViewController: NSViewController, QLPreviewingController {
    private let bridge = PreviewLegacyWebViewBridge()

    private let webView: WebView = {
        let webView = WebView(frame: .zero, frameName: nil, groupName: nil)!
        webView.drawsBackground = false
        webView.translatesAutoresizingMaskIntoConstraints = false
        return webView
    }()

    override func loadView() {
        view = NSView()
        view.wantsLayer = true
        view.layer?.backgroundColor = NSColor.black.cgColor
        view.addSubview(webView)

        NSLayoutConstraint.activate([
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.topAnchor.constraint(equalTo: view.topAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        webView.frameLoadDelegate = bridge
    }

    func preparePreviewOfFile(at url: URL) async throws {
        // Build a fully self-contained preview page so Quick Look can render supported animation files reliably.
        let htmlBuilder = SVGAQuickLookHTMLBuilder()
        let format = try PreviewFormat(fileURL: url)
        let html = try htmlBuilder.makePreviewHTML(for: url, format: format)

        guard let baseURL = Bundle.main.resourceURL else {
            throw SVGAQuickLookError.missingJavaScript
        }

        bridge.beginLoading()

        await MainActor.run {
            webView.mainFrame.loadHTMLString(html, baseURL: baseURL)
        }

        try await bridge.waitUntilReady()
    }
}
