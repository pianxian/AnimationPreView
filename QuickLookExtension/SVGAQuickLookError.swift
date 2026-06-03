import Foundation

enum SVGAQuickLookError: LocalizedError {
    case missingJavaScript
    case htmlEncodingFailed

    var errorDescription: String? {
        switch self {
        case .missingJavaScript:
            return "缺少 Quick Look 预览所需的 JavaScript 资源。"
        case .htmlEncodingFailed:
            return "生成 Quick Look HTML 预览内容失败。"
        }
    }
}
