import SwiftUI

struct SVGAPreviewEmptyStateView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "sparkles.tv")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(SVGAPreviewTheme.accent)
            Text("还没有导入 SVGA 文件")
                .font(FontUtility.sectionTitleFont())
                .foregroundStyle(.white)
            Text("点击上方导入按钮，从本地选择一个 .svga 文件开始预览。")
                .font(FontUtility.bodyFont())
                .foregroundStyle(.white.opacity(0.72))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .previewCardStyle()
    }
}
