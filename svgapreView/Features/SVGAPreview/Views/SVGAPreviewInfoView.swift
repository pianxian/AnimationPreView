import SwiftUI

struct SVGAPreviewInfoView: View {
    let mediaInfo: SVGAMediaInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("文件信息")
                .font(FontUtility.sectionTitleFont())
                .foregroundStyle(.white)

            SVGAPreviewInfoRow(title: "文件名", value: mediaInfo.fileName)
            SVGAPreviewInfoRow(title: "文件大小", value: mediaInfo.fileSize)
            SVGAPreviewInfoRow(title: "画布尺寸", value: mediaInfo.canvasSize)
            SVGAPreviewInfoRow(title: "FPS", value: mediaInfo.framesPerSecond)
            SVGAPreviewInfoRow(title: "总帧数", value: mediaInfo.frameCount)
            SVGAPreviewInfoRow(title: "循环次数", value: mediaInfo.loopCount)
        }
        .previewCardStyle()
    }
}
