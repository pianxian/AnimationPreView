import SwiftUI

struct SVGAPreviewControlBarView: View {
    let state: SVGAPreviewState
    let onImport: () -> Void
    let onPlay: () -> Void
    let onPause: () -> Void
    let onReplay: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            SVGAPreviewActionButton(title: "导入", systemName: "square.and.arrow.down", tint: SVGAPreviewTheme.secondaryAccent, action: onImport)
            SVGAPreviewActionButton(title: "播放", systemName: "play.fill", tint: SVGAPreviewTheme.accent, isEnabled: canPlay, action: onPlay)
            SVGAPreviewActionButton(title: "暂停", systemName: "pause.fill", tint: .white, isEnabled: canPause, action: onPause)
            SVGAPreviewActionButton(title: "重播", systemName: "gobackward", tint: .white, isEnabled: canReplay, action: onReplay)
        }
        .previewCardStyle()
    }

    private var canPlay: Bool {
        switch state {
        case .ready, .paused, .finished:
            return true
        default:
            return false
        }
    }

    private var canPause: Bool {
        if case .playing = state {
            return true
        }
        return false
    }

    private var canReplay: Bool {
        switch state {
        case .ready, .playing, .paused, .finished:
            return true
        default:
            return false
        }
    }
}
