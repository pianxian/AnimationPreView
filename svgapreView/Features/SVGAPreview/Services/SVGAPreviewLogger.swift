import Foundation

enum SVGAPreviewLogger {
    static func log(_ message: String) {
        #if DEBUG
        print("[SVGAPreview] \(message)")
        #endif
    }
}
