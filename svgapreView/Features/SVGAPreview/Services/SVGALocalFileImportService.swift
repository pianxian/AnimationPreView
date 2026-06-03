import Foundation

protocol SVGALocalFileImportServicing {
    func importFile(from url: URL) throws -> SVGAPreviewFile
}

final class SVGALocalFileImportService: SVGALocalFileImportServicing {
    func importFile(from url: URL) throws -> SVGAPreviewFile {
        guard url.pathExtension.lowercased() == "svga" else {
            throw SVGAPreviewError.invalidFile
        }

        let fileManager = FileManager.default
        let destinationDirectory = fileManager.temporaryDirectory.appendingPathComponent("SVGAImported", isDirectory: true)

        do {
            // Copy imported files into a sandbox-controlled temp folder so the player can read them repeatedly.
            try fileManager.createDirectory(at: destinationDirectory, withIntermediateDirectories: true, attributes: nil)
        } catch {
            throw SVGAPreviewError.copyFailed
        }

        let destinationURL = destinationDirectory.appendingPathComponent(url.lastPathComponent)
        if fileManager.fileExists(atPath: destinationURL.path) {
            try? fileManager.removeItem(at: destinationURL)
        }

        do {
            try fileManager.copyItem(at: url, to: destinationURL)
        } catch {
            throw SVGAPreviewError.copyFailed
        }

        return SVGAPreviewFile(sourceURL: url, sandboxURL: destinationURL)
    }
}
