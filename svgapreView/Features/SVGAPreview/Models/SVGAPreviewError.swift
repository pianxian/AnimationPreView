import Foundation

enum SVGAPreviewError: LocalizedError, Equatable {
    case invalidFile
    case accessDenied
    case copyFailed
    case parseFailed
    case metadataUnavailable

    var errorDescription: String? {
        switch self {
        case .invalidFile:
            return "请选择有效的 .svga 文件。"
        case .accessDenied:
            return "无法读取所选文件，请重新选择。"
        case .copyFailed:
            return "文件复制到沙盒失败，请重试。"
        case .parseFailed:
            return "SVGA 解析失败，请确认文件是否损坏。"
        case .metadataUnavailable:
            return "已加载文件，但暂时无法读取完整信息。"
        }
    }
}
