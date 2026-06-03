import QuickLookUI
import UniformTypeIdentifiers

final class PreviewProvider: QLPreviewProvider, QLPreviewingController {
    func providePreview(for request: QLFilePreviewRequest, completionHandler handler: @escaping (QLPreviewReply?, Error?) -> Void) {
        do {
            let assetLoader = SVGAQuickLookAssetLoader()
            let htmlBuilder = SVGAQuickLookHTMLBuilder(assetLoader: assetLoader)

            let preview = QLPreviewReply(
                dataOfContentType: .html,
                contentSize: CGSize(width: 960, height: 720)
            ) { _ in
                try htmlBuilder.makePreviewHTML(for: request.fileURL)
            }
            preview.attachments = try assetLoader.makeAttachments()
            handler(preview, nil)
        } catch {
            handler(nil, error)
        }
    }
}
