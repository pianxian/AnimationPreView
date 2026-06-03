import Cocoa
import Quartz
import WebKit

@objc(PreviewViewController)
final class PreviewViewController: NSViewController, QLPreviewingController {
    private let webView: WKWebView = {
        let configuration = WKWebViewConfiguration()
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.setValue(false, forKey: "drawsBackground")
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
    }

    func preparePreviewOfFile(at url: URL) async throws {
        // Build a fully self-contained preview page so Quick Look can render local `.svga` files reliably.
        let htmlBuilder = SVGAQuickLookHTMLBuilder()
        let html = try htmlBuilder.makePreviewHTML(for: url)

        guard let baseURL = Bundle.main.resourceURL else {
            throw SVGAQuickLookError.missingJavaScript
        }

        await MainActor.run {
            webView.loadHTMLString(html, baseURL: baseURL)
        }
    }
}
