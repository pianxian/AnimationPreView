import QuickLookUI
import UniformTypeIdentifiers

struct SVGAQuickLookAssetLoader {
    func javascriptData() throws -> Data {
        guard let url = Bundle.main.url(forResource: "index", withExtension: "min.js") else {
            throw SVGAQuickLookError.missingJavaScript
        }
        return try Data(contentsOf: url)
    }

    func makeAttachments() throws -> [String: QLPreviewReplyAttachment] {
        let scriptAttachment = try QLPreviewReplyAttachment(
            data: javascriptData(),
            contentType: .javaScript
        )
        return ["index.min.js": scriptAttachment]
    }
}
