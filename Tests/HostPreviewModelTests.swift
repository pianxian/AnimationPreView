import Foundation

@main
struct HostPreviewModelTests {
    static func main() throws {
        let fixtureDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("svgapreview-host-model-tests", isDirectory: true)
        try? FileManager.default.removeItem(at: fixtureDirectory)
        try FileManager.default.createDirectory(at: fixtureDirectory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: fixtureDirectory) }

        let svgaURL = fixtureDirectory.appendingPathComponent("Sample.SVGA")
        try Data([0x50, 0x4b, 0x03, 0x04]).write(to: svgaURL)

        let document = try PreviewDocument(url: svgaURL)
        precondition(document.format == .svga)
        precondition(document.displayName == "Sample.SVGA")
        precondition(document.fileSize == 4)

        let pagURL = fixtureDirectory.appendingPathComponent("sample.pag")
        try Data([0x50, 0x41, 0x47]).write(to: pagURL)
        let pagDocument = try PreviewDocument(url: pagURL)
        precondition(pagDocument.format == .pag)

        let unsupportedURL = fixtureDirectory.appendingPathComponent("notes.txt")
        try Data("text".utf8).write(to: unsupportedURL)
        do {
            _ = try PreviewDocument(url: unsupportedURL)
            preconditionFailure("Unsupported formats must be rejected")
        } catch PreviewDocumentError.unsupportedFormat(let fileExtension) {
            precondition(fileExtension == "txt")
        }

        print("PASS: host preview document model")
    }
}
