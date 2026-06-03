import SwiftUI

struct SVGAPreviewErrorView: View {
    let message: String
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("加载失败")
                .font(FontUtility.sectionTitleFont())
                .foregroundStyle(.white)
            Text(message)
                .font(FontUtility.bodyFont())
                .foregroundStyle(.white.opacity(0.8))
            Button(action: onDismiss) {
                Text("收起错误")
                    .font(FontUtility.buttonFont())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.white.opacity(0.12))
                    .clipShape(Capsule())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .previewCardStyle()
    }
}
