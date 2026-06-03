import SwiftUI

enum FontUtility {
    static func titleFont() -> Font {
        .system(size: 26, weight: .bold, design: .rounded)
    }

    static func bodyFont() -> Font {
        .system(size: 14, weight: .regular, design: .rounded)
    }

    static func captionFont() -> Font {
        .system(size: 13, weight: .medium, design: .rounded)
    }
}
