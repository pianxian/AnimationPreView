import SwiftUI

struct SVGAPreviewPlayerCard: View {
    let player: SVGAPlayerProviding

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("动画画布")
                .font(FontUtility.sectionTitleFont())
                .foregroundStyle(.white)
            SVGAPreviewPlayerContainerView(player: player)
                .frame(height: 280)
        }
        .previewCardStyle()
    }
}
