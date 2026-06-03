import SwiftUI

struct SVGAPreviewHostView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("SVGA Quick Look")
                .font(.system(size: 26, weight: .bold, design: .rounded))
            Text("这个宿主 App 负责安装 Quick Look 扩展。安装后，在 Finder 里选中 `.svga` 文件并按空格即可预览。")
                .font(.system(size: 14, weight: .regular, design: .rounded))
                .foregroundStyle(.secondary)
            Text("如果没有立即生效，先运行一次这个 App，然后重新打开 Finder 再试。")
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(.secondary)
        }
        .padding(28)
        .frame(width: 460)
    }
}
