import SwiftUI
import WebKit

struct SVGAWebPlayerContainerView: NSViewRepresentable {
    @ObservedObject var viewModel: SVGAWebPlayerViewModel

    func makeCoordinator() -> Coordinator {
        Coordinator(viewModel: viewModel)
    }

    func makeNSView(context: Context) -> WKWebView {
        let contentController = WKUserContentController()
        contentController.add(context.coordinator, name: "svgaBridge")

        let configuration = WKWebViewConfiguration()
        configuration.userContentController = contentController
        configuration.preferences.setValue(true, forKey: "developerExtrasEnabled")

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.setValue(false, forKey: "drawsBackground")
        webView.navigationDelegate = context.coordinator
        context.coordinator.webView = webView
        context.coordinator.loadPlayerHTML()
        return webView
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {
        guard let command = viewModel.consumePendingCommand() else { return }
        context.coordinator.send(command: command)
        viewModel.clearPendingCommand()
    }
}

extension SVGAWebPlayerContainerView {
    final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        weak var webView: WKWebView?

        private let viewModel: SVGAWebPlayerViewModel
        private var isPageReady = false
        private var queuedCommand: SVGAWebPlayerCommand?

        init(viewModel: SVGAWebPlayerViewModel) {
            self.viewModel = viewModel
        }

        func loadPlayerHTML() {
            guard
                let webView,
                let htmlURL = Bundle.main.url(forResource: "svga_player", withExtension: "html")
            else { return }

            webView.loadFileURL(htmlURL, allowingReadAccessTo: htmlURL.deletingLastPathComponent())
        }

        func send(command: SVGAWebPlayerCommand) {
            guard let webView else { return }
            guard isPageReady else {
                queuedCommand = command
                return
            }

            switch command {
            case .load(let fileName, let base64Data):
                let payload: [String: String] = [
                    "fileName": fileName,
                    "base64Data": base64Data
                ]
                guard
                    let data = try? JSONSerialization.data(withJSONObject: payload),
                    let json = String(data: data, encoding: .utf8)
                else { return }
                webView.evaluateJavaScript("window.SVGAPreviewBridge.loadFromPayload(\(json));")
            case .play:
                webView.evaluateJavaScript("window.SVGAPreviewBridge.play();")
            case .pause:
                webView.evaluateJavaScript("window.SVGAPreviewBridge.pause();")
            case .replay:
                webView.evaluateJavaScript("window.SVGAPreviewBridge.replay();")
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            isPageReady = true
            if let command = queuedCommand ?? viewModel.consumePendingCommand() {
                queuedCommand = nil
                send(command: command)
            }
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard
                message.name == "svgaBridge",
                let body = message.body as? String,
                let data = body.data(using: .utf8),
                let decoded = try? JSONDecoder().decode(SVGAPreviewJSMessage.self, from: data)
            else {
                return
            }

            Task { @MainActor in
                viewModel.handlePlayerMessage(decoded)
            }
        }
    }
}
