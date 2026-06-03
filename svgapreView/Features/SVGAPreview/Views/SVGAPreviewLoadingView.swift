import SwiftUI

struct SVGAPreviewLoadingView: View {
    var body: some View {
        HStack(spacing: 14) {
            ProgressView()
                .tint(SVGAPreviewTheme.accent)
            Text("正在解析 SVGA 文件...")
                .font(FontUtility.bodyFont())
                .foregroundStyle(.white)
            Spacer()
        }
        .previewCardStyle()
    }
}
