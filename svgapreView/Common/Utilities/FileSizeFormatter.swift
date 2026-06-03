import Foundation

enum FileSizeFormatter {
    static func string(from byteCount: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: byteCount, countStyle: .file)
    }
}
