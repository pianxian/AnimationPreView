import Foundation

enum PreviewFileFormat: String, Equatable {
    case svga
    case pag
    case mp4

    var displayName: String {
        self == .mp4 ? "VAP MP4" : rawValue.uppercased()
    }
}

enum PreviewDocumentError: LocalizedError {
    case unsupportedFormat(String)
    case unreadableFile

    var errorDescription: String? {
        switch self {
        case .unsupportedFormat(let fileExtension):
            return HostStrings.unsupportedFormat(fileExtension)
        case .unreadableFile:
            return HostStrings.unreadableFile
        }
    }
}

struct PreviewDocument: Equatable {
    let url: URL
    let format: PreviewFileFormat
    let displayName: String
    let fileSize: Int
    let modificationDate: Date?

    init(url: URL) throws {
        guard url.isFileURL else {
            throw PreviewDocumentError.unreadableFile
        }

        let fileExtension = url.pathExtension.lowercased()
        guard let format = PreviewFileFormat(rawValue: fileExtension) else {
            throw PreviewDocumentError.unsupportedFormat(fileExtension)
        }

        let values = try url.resourceValues(forKeys: [
            .isRegularFileKey,
            .fileSizeKey,
            .contentModificationDateKey
        ])
        guard values.isRegularFile == true, let fileSize = values.fileSize else {
            throw PreviewDocumentError.unreadableFile
        }

        self.url = url
        self.format = format
        displayName = url.lastPathComponent
        self.fileSize = fileSize
        modificationDate = values.contentModificationDate
    }
}
