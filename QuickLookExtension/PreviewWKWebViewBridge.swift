import Foundation
import OSLog
import WebKit

final class PreviewWKWebViewBridge: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
    private let logger = Logger(subsystem: "com.bandian.svgapreview", category: "QuickLookPreviewWK")
    private var continuation: CheckedContinuation<Void, Error>?
    private var state: LoadState = .idle

    private enum LoadState {
        case idle
        case loading
        case ready
        case failed(Error)
    }

    func makeWebView() -> WKWebView {
        let contentController = WKUserContentController()
        contentController.add(self, name: "previewReady")
        contentController.add(self, name: "previewState")
        contentController.add(self, name: "previewError")
        contentController.add(self, name: "previewConsole")

        let configuration = WKWebViewConfiguration()
        configuration.userContentController = contentController
        configuration.preferences.setValue(true, forKey: "developerExtrasEnabled")

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.translatesAutoresizingMaskIntoConstraints = false
        webView.setValue(false, forKey: "drawsBackground")
        webView.navigationDelegate = self
        return webView
    }

    func beginLoading() {
        state = .loading
        continuation = nil
        logger.notice("WK preview load started")
    }

    func waitUntilReady(timeoutNanoseconds: UInt64 = 5_000_000_000) async throws {
        switch state {
        case .ready:
            return
        case .failed(let error):
            throw error
        case .idle, .loading:
            break
        }

        try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation

            Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: timeoutNanoseconds)
                guard let self, case .loading = self.state else {
                    return
                }

                self.finish(with: .failure(SVGAQuickLookError.previewTimedOut))
            }
        }
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        let text = message.body as? String ?? String(describing: message.body)

        switch message.name {
        case "previewReady":
            logger.notice("WK preview became ready: \(text, privacy: .public)")
            finish(with: .success(()))
        case "previewState":
            logger.notice("WK preview state: \(text, privacy: .public)")
        case "previewError":
            logger.error("WK preview JavaScript error: \(text, privacy: .public)")
            finish(with: .failure(SVGAQuickLookError.javaScript(text)))
        case "previewConsole":
            logger.notice("WK console: \(text, privacy: .public)")
        default:
            break
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        logger.notice("WKWebView finished load")
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        logger.error("WK navigation failed: \(error.localizedDescription, privacy: .public)")
        finish(with: .failure(error))
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        logger.error("WK provisional navigation failed: \(error.localizedDescription, privacy: .public)")
        finish(with: .failure(error))
    }

    private func finish(with result: Result<Void, Error>) {
        switch result {
        case .success:
            state = .ready
        case .failure(let error):
            state = .failed(error)
        }

        guard let continuation else {
            return
        }

        self.continuation = nil
        continuation.resume(with: result)
    }
}
