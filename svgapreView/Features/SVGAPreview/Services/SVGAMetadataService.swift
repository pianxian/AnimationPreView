import CoreGraphics
import Foundation

protocol SVGAMetadataServicing {
    func buildInfo(fileURL: URL, videoItem: SVGAVideoItem) -> SVGAMediaInfo?
}

final class SVGAMetadataService: SVGAMetadataServicing {
    func buildInfo(fileURL: URL, videoItem: SVGAVideoItem) -> SVGAMediaInfo? {
        let values = try? fileURL.resourceValues(forKeys: [.fileSizeKey])
        let fileSize = Int64(values?.fileSize ?? 0)

        return SVGAMediaInfo(
            fileName: fileURL.lastPathComponent,
            fileSize: FileSizeFormatter.string(from: fileSize),
            canvasSize: "\(Int(videoItem.size.width)) x \(Int(videoItem.size.height))",
            framesPerSecond: "\(videoItem.fps)",
            frameCount: "\(videoItem.frames)",
            loopCount: "0"
        )
    }
}
