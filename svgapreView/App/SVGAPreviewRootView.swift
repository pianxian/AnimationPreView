import SwiftUI

struct SVGAPreviewRootView: View {
    @StateObject private var viewModel = SVGAPreviewViewModel(
        fileImportService: SVGALocalFileImportService(),
        metadataService: SVGAMetadataService()
    )

    var body: some View {
        SVGAPreviewScreen(viewModel: viewModel)
    }
}
