import Foundation
import JavaScriptCore
import OSLog
import WebKit

final class PreviewLegacyWebViewBridge: NSObject, WebFrameLoadDelegate {
    private let logger = Logger(subsystem: "com.bandian.svgapreview", category: "QuickLookPreview")
    private var continuation: CheckedContinuation<Void, Error>?
    private var state: LoadState = .idle

    private enum LoadState {
        case idle
        case loading
        case ready
        case failed(Error)
    }

    func beginLoading() {
        state = .loading
        continuation = nil
        logger.notice("Preview load started")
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

    @objc func ready(_ message: String) {
        logger.notice("Preview became ready: \(message, privacy: .public)")
        finish(with: .success(()))
    }

    @objc func state(_ message: String) {
        logger.notice("Preview state: \(message, privacy: .public)")
    }

    @objc func error(_ message: String) {
        logger.error("Preview JavaScript error: \(message, privacy: .public)")
        finish(with: .failure(SVGAQuickLookError.javaScript(message)))
    }

    @objc func console(_ message: String) {
        logger.notice("Console: \(message, privacy: .public)")
    }

    func webView(_ sender: WebView!, didFailProvisionalLoadWithError error: Error!, for frame: WebFrame!) {
        logger.error("Provisional navigation failed: \(error.localizedDescription, privacy: .public)")
        finish(with: .failure(error))
    }

    func webView(_ sender: WebView!, didFailLoadWithError error: Error!, for frame: WebFrame!) {
        logger.error("Navigation failed: \(error.localizedDescription, privacy: .public)")
        finish(with: .failure(error))
    }

    func webView(_ sender: WebView!, didFinishLoadFor frame: WebFrame!) {
        logger.notice("Legacy WebView finished load")
    }

    func webView(_ webView: WebView!, didCreateJavaScriptContext context: JSContext!, for frame: WebFrame!) {
        context.exceptionHandler = { [weak self] _, exception in
            self?.error(exception?.toString() ?? "未知 JavaScript 异常")
        }

        let bridge = LegacyPreviewScriptBridge(owner: self)
        // Expose the bridge as a concrete global so legacy WebView does not depend on a preexisting JS object.
        context.setObject(bridge, forKeyedSubscript: "previewBridge" as NSString)

        // Keep the nested shape for pages that still look for `previewBridge.native`.
        let bridgeContainer = JSValue(newObjectIn: context)
        bridgeContainer?.setObject(bridge, forKeyedSubscript: "native" as NSString)
        context.setObject(bridgeContainer, forKeyedSubscript: "previewBridgeContainer" as NSString)
        context.evaluateScript(
            """
            if (typeof previewBridge !== 'undefined') {
              previewBridge.native = previewBridge;
            }
            if (typeof previewBridgeContainer !== 'undefined') {
              previewBridgeContainer.native = previewBridge;
            }
            """
        )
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

@objc protocol LegacyPreviewScriptBridgeExports: JSExport {
    func ready(_ message: String)
    func state(_ message: String)
    func error(_ message: String)
    func console(_ message: String)
}

@objc final class LegacyPreviewScriptBridge: NSObject, LegacyPreviewScriptBridgeExports {
    private weak var owner: PreviewLegacyWebViewBridge?

    init(owner: PreviewLegacyWebViewBridge) {
        self.owner = owner
    }

    func ready(_ message: String) {
        owner?.ready(message)
    }

    func state(_ message: String) {
        owner?.state(message)
    }

    func error(_ message: String) {
        owner?.error(message)
    }

    func console(_ message: String) {
        owner?.console(message)
    }
}
