import SwiftUI

struct SVGAPreviewStateSection: View {
    let state: SVGAPreviewState
    let onDismissError: () -> Void

    var body: some View {
        switch state {
        case .empty:
            SVGAPreviewEmptyStateView()
        case .loading:
            SVGAPreviewLoadingView()
        case .error(let error):
            SVGAPreviewErrorView(message: error.errorDescription ?? "未知错误", onDismiss: onDismissError)
        case .ready:
            SVGAPreviewStatusBanner(text: "文件已加载，可以开始播放。", tint: SVGAPreviewTheme.accent)
        case .playing:
            SVGAPreviewStatusBanner(text: "动画正在播放中。", tint: SVGAPreviewTheme.secondaryAccent)
        case .paused:
            SVGAPreviewStatusBanner(text: "动画已暂停，可以继续播放。", tint: .white)
        case .finished:
            SVGAPreviewStatusBanner(text: "播放结束，可以点击重播再次检查。", tint: SVGAPreviewTheme.accent)
        }
    }
}
