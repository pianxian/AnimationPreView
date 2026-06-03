import SwiftUI

enum SVGAPreviewTheme {
    static let background = LinearGradient(
        colors: [
            Color(red: 0.08, green: 0.11, blue: 0.16),
            Color(red: 0.13, green: 0.17, blue: 0.24),
            Color(red: 0.22, green: 0.29, blue: 0.34)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let cardFill = Color.white.opacity(0.1)
    static let cardStroke = Color.white.opacity(0.14)
    static let accent = Color(red: 0.48, green: 0.91, blue: 0.88)
    static let secondaryAccent = Color(red: 0.96, green: 0.77, blue: 0.42)
}
