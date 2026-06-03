import SwiftUI

struct SVGAPreviewRootView: View {
    @StateObject private var viewModel = SVGAWebPlayerViewModel(
        fileImportService: SVGALocalFileImportService()
    )

    var body: some View {
        SVGAPreviewScreen(viewModel: viewModel)
    }
}
