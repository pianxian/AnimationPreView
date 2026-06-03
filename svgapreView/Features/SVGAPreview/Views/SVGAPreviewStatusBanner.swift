import SwiftUI

struct SVGAPreviewStatusBanner: View {
    let text: String
    let tint: Color

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(tint)
                .frame(width: 10, height: 10)
            Text(text)
                .font(FontUtility.bodyFont())
                .foregroundStyle(.white)
            Spacer()
        }
        .previewCardStyle()
    }
}
