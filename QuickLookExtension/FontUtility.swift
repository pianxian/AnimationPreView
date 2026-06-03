import AppKit

enum FontUtility {
    static func titleFont(isCompact: Bool) -> NSFont {
        .systemFont(ofSize: isCompact ? 22 : 26, weight: .bold)
    }

    static func bodyFont(isCompact: Bool) -> NSFont {
        .systemFont(ofSize: isCompact ? 12 : 13, weight: .regular)
    }

    static func metricFont(isCompact: Bool) -> NSFont {
        .systemFont(ofSize: isCompact ? 11 : 12, weight: .bold)
    }

    static func captionFont(isCompact: Bool) -> NSFont {
        .systemFont(ofSize: isCompact ? 11 : 12, weight: .regular)
    }
}
