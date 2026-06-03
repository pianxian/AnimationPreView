import SwiftUI

struct SVGAPreviewHeaderView: View {
    let fileName: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("SVGA 预览工具")
                .font(FontUtility.titleFont())
                .foregroundStyle(.white)
            Text("在 Mac 上直接导入本地 .svga 文件，快速检查动画播放、进度和基础信息。")
                .font(FontUtility.bodyFont())
                .foregroundStyle(.white.opacity(0.72))
            Text(fileName)
                .font(FontUtility.captionFont())
                .foregroundStyle(SVGAPreviewTheme.accent)
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
