import Foundation

enum SVGAQuickLookError: LocalizedError {
    case missingJavaScript
    case javaScript(String)
    case previewTimedOut
    case unsupportedFormat(String)

    var errorDescription: String? {
        switch self {
        case .missingJavaScript:
            return "缺少 Quick Look 预览所需的 JavaScript 资源。"
        case .javaScript(let detail):
            return "Quick Look 预览脚本执行失败：\(detail)"
        case .previewTimedOut:
            return "Quick Look 预览加载超时。"
        case .unsupportedFormat(let ext):
            return "暂不支持预览 .\(ext) 文件。"
        }
    }
}
