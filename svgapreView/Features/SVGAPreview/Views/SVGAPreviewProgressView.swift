import SwiftUI

struct SVGAPreviewProgressView: View {
    let progress: SVGAPreviewProgress

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("播放进度")
                    .font(FontUtility.sectionTitleFont())
                Spacer()
                Text(progress.percentageText)
                    .font(FontUtility.sectionTitleFont())
                    .foregroundStyle(SVGAPreviewTheme.accent)
            }
            .foregroundStyle(.white)

            ProgressView(value: totalFrames == 0 ? 0 : Double(progress.currentFrame), total: Double(max(1, totalFrames)))
                .tint(SVGAPreviewTheme.accent)

            Text("\(progress.currentFrame) / \(progress.totalFrames) 帧")
                .font(FontUtility.captionFont())
                .foregroundStyle(.white.opacity(0.72))
        }
        .previewCardStyle()
    }

    private var totalFrames: Int {
        progress.totalFrames
    }
}
