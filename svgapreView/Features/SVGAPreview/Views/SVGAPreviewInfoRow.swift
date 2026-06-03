import SwiftUI

struct SVGAPreviewInfoRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title)
                .font(FontUtility.bodyFont())
                .foregroundStyle(.white.opacity(0.65))
            Spacer()
            Text(value)
                .font(FontUtility.bodyFont())
                .foregroundStyle(.white)
                .multilineTextAlignment(.trailing)
        }
    }
}
