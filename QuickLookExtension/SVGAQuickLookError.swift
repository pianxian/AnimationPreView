import Foundation

enum SVGAQuickLookError: LocalizedError {
    case missingJavaScript

    var errorDescription: String? {
        switch self {
        case .missingJavaScript:
            return "缺少 Quick Look 预览所需的 JavaScript 资源。"
        }
    }
}
