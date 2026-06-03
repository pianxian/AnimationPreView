import SwiftUI

struct SVGAPreviewScreen: View {
    @ObservedObject var viewModel: SVGAWebPlayerViewModel

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                SVGAPreviewHeaderView(fileName: viewModel.currentFileName)
                SVGAPreviewPlayerCard(viewModel: viewModel)
                SVGAPreviewControlBarView(
                    state: viewModel.state,
                    onImport: viewModel.chooseFile,
                    onPlay: viewModel.play,
                    onPause: viewModel.pause,
                    onReplay: viewModel.replay
                )
                SVGAPreviewProgressView(progress: viewModel.progress)
                if let mediaInfo = viewModel.mediaInfo {
                    SVGAPreviewInfoView(mediaInfo: mediaInfo)
                }
                SVGAPreviewStateSection(state: viewModel.state, onDismissError: viewModel.resetError)
            }
            .padding(24)
        }
        .frame(minWidth: 860, minHeight: 720)
        .background(SVGAPreviewTheme.background.ignoresSafeArea())
    }
}
