import UniformTypeIdentifiers

enum SVGADocumentType {
    static var supportedTypes: [UTType] {
        if let customType = UTType(filenameExtension: "svga") {
            return [customType]
        }
        return [.data]
    }
}
