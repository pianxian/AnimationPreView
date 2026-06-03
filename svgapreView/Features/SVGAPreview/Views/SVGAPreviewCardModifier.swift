import SwiftUI

struct SVGAPreviewCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(18)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(SVGAPreviewTheme.cardFill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(SVGAPreviewTheme.cardStroke, lineWidth: 1)
            )
    }
}

extension View {
    func previewCardStyle() -> some View {
        modifier(SVGAPreviewCardModifier())
    }
}
