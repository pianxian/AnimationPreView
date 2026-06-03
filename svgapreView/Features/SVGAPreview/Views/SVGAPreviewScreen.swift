import SwiftUI

struct SVGAPreviewScreen: View {
    @ObservedObject var viewModel: SVGAPreviewViewModel
    @State private var isImporterPresented = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    SVGAPreviewHeaderView(fileName: viewModel.currentFileName)
                    SVGAPreviewPlayerCard(player: viewModel.player)
                    SVGAPreviewControlBarView(
                        state: viewModel.state,
                        onImport: { isImporterPresented = true },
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
                .padding(20)
            }
            .background(SVGAPreviewTheme.background.ignoresSafeArea())
            .navigationBarHidden(true)
        }
        .fileImporter(
            isPresented: $isImporterPresented,
            allowedContentTypes: SVGADocumentType.supportedTypes,
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                viewModel.importFile(from: url)
            }
        }
    }
}
