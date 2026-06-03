import SwiftUI

enum FontUtility {
    static func titleFont() -> Font {
        .system(size: 34, weight: .bold, design: .rounded)
    }

    static func sectionTitleFont() -> Font {
        .system(size: 20, weight: .semibold, design: .rounded)
    }

    static func bodyFont() -> Font {
        .system(size: 14, weight: .regular, design: .rounded)
    }

    static func captionFont() -> Font {
        .system(size: 12, weight: .medium, design: .rounded)
    }

    static func buttonFont() -> Font {
        .system(size: 15, weight: .semibold, design: .rounded)
    }
}
