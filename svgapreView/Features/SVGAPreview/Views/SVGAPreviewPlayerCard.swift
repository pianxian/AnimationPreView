import SwiftUI

struct SVGAPreviewPlayerCard: View {
    @ObservedObject var viewModel: SVGAWebPlayerViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("动画画布")
                .font(FontUtility.sectionTitleFont())
                .foregroundStyle(.white)
            SVGAWebPlayerContainerView(viewModel: viewModel)
                .frame(height: 420)
        }
        .previewCardStyle()
    }
}
