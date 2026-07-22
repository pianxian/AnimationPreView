import Foundation

enum PreviewFormat: String {
    case svga
    case pag
    case vap

    init(fileURL: URL) throws {
        let ext = fileURL.pathExtension.lowercased()
        switch ext {
        case "svga":
            self = .svga
        case "pag":
            self = .pag
        case "mp4":
            self = .vap
        default:
            throw SVGAQuickLookError.unsupportedFormat(ext)
        }
    }

    var displayName: String {
        switch self {
        case .svga:
            return "SVGA"
        case .pag:
            return "PAG"
        case .vap:
            return "VAP MP4"
        }
    }
}
