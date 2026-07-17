import SwiftUI

struct SVGAPreviewHostView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("SVGA Quick Look")
                .font(FontUtility.titleFont())
            Text("这个宿主 App 负责安装 SVGA/PAG Quick Look 扩展。请先把 App 放入 /Applications，再打开一次完成注册。")
                .font(FontUtility.bodyFont())
                .foregroundStyle(.secondary)
            Text("如果没有生效，请在“系统设置 > 通用 > 登录项与扩展 > 快速查看”中启用 SVGA Preview，然后重新打开 Finder。")
                .font(FontUtility.captionFont())
                .foregroundStyle(.secondary)
            Text("启用后，在 Finder 里选中 .svga 或 .pag 文件并按空格即可预览。")
                .font(FontUtility.captionFont())
                .foregroundStyle(.secondary)
        }
        .padding(28)
        .frame(width: 460)
    }
}
