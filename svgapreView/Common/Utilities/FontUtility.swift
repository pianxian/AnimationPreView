import SwiftUI
import UIKit

enum FontUtility {
    static func titleFont() -> Font {
        .system(size: 28, weight: .bold, design: .rounded)
    }

    static func sectionTitleFont() -> Font {
        .system(size: 18, weight: .semibold, design: .rounded)
    }

    static func bodyFont() -> Font {
        .system(size: 15, weight: .regular, design: .rounded)
    }

    static func captionFont() -> Font {
        .system(size: 12, weight: .medium, design: .rounded)
    }

    static func buttonFont() -> Font {
        .system(size: 16, weight: .semibold, design: .rounded)
    }

    static func titleUIFont() -> UIFont {
        .systemFont(ofSize: 28, weight: .bold)
    }

    static func bodyUIFont() -> UIFont {
        .systemFont(ofSize: 15, weight: .regular)
    }
}
