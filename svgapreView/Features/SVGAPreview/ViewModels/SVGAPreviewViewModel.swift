import Foundation
import SwiftUI

@MainActor
final class SVGAPreviewViewModel: ObservableObject {
    @Published private(set) var state: SVGAPreviewState = .empty
    @Published private(set) var mediaInfo: SVGAMediaInfo?
    @Published private(set) var progress: SVGAPreviewProgress = .empty
    @Published private(set) var currentFileName = "未选择文件"

    let player: SVGAPlayerProviding

    private let fileImportService: SVGALocalFileImportServicing
    private let metadataService: SVGAMetadataServicing
    private let progressCoordinator = SVGAPlaybackProgressCoordinator()

    private var currentFile: SVGAPreviewFile?
    private var currentVideoItem: SVGAVideoItem?

    init(
        fileImportService: SVGALocalFileImportServicing,
        metadataService: SVGAMetadataServicing,
        player: SVGAPlayerProviding = SVGAPlayerFactory.makePlayer()
    ) {
        self.fileImportService = fileImportService
        self.metadataService = metadataService
        self.player = player
        bindPlayer()
    }

    func importFile(from url: URL) {
        state = .loading
        mediaInfo = nil
        progress = .empty
        currentFileName = url.lastPathComponent
        SVGAPreviewLogger.log("Importing file: \(url.lastPathComponent)")

        do {
            let importedFile = try fileImportService.importFile(from: url)
            currentFile = importedFile
            loadVideo(from: importedFile.sandboxURL)
        } catch let error as SVGAPreviewError {
            state = .error(error)
        } catch {
            state = .error(.copyFailed)
        }
    }

    func play() {
        player.play()
        state = .playing
    }

    func pause() {
        player.pause()
        state = .paused
    }

    func replay() {
        player.replay()
        state = .playing
        if let totalFrames = currentVideoItem?.frames {
            progressCoordinator.reset(totalFrames: totalFrames)
        }
    }

    func resetError() {
        if currentVideoItem != nil {
            state = .ready
        } else {
            state = .empty
        }
    }

    var isFileImporterPresented: Binding<Bool> {
        Binding(
            get: { false },
            set: { _ in }
        )
    }

    private func bindPlayer() {
        player.playbackDidFinish = { [weak self] in
            Task { @MainActor in
                self?.state = .finished
            }
        }

        progressCoordinator.onProgressUpdate = { [weak self] progress in
            Task { @MainActor in
                self?.progress = progress
            }
        }

        player.playbackProgressDidChange = { [weak self] currentFrame, totalFrames in
            self?.progressCoordinator.update(currentFrame: currentFrame, totalFrames: totalFrames)
        }
    }

    private func loadVideo(from url: URL) {
        player.load(from: url) { [weak self] result in
            Task { @MainActor in
                guard let self else { return }
                switch result {
                case .success(let videoItem):
                    self.currentVideoItem = videoItem
                    self.mediaInfo = self.metadataService.buildInfo(fileURL: url, videoItem: videoItem)
                    self.progressCoordinator.reset(totalFrames: videoItem.frames)
                    self.state = .ready
                case .failure(let error):
                    self.state = .error(error)
                }
            }
        }
    }
}
