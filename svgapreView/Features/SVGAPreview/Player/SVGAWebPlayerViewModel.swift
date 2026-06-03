import AppKit
import Foundation
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class SVGAWebPlayerViewModel: ObservableObject {
    @Published private(set) var state: SVGAPreviewState = .empty
    @Published private(set) var mediaInfo: SVGAMediaInfo?
    @Published private(set) var progress: SVGAPreviewProgress = .empty
    @Published private(set) var currentFileName = "未选择文件"
    @Published private(set) var pendingCommand: SVGAWebPlayerCommand?

    private let fileImportService: SVGALocalFileImportServicing
    private var importedFile: SVGAPreviewFile?

    init(fileImportService: SVGALocalFileImportServicing) {
        self.fileImportService = fileImportService
    }

    func chooseFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [UTType(filenameExtension: "svga")].compactMap { $0 }
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canCreateDirectories = false
        panel.message = "选择要预览的 SVGA 文件"
        panel.prompt = "导入"

        if panel.runModal() == .OK, let url = panel.url {
            importFile(from: url)
        }
    }

    func play() {
        pendingCommand = .play
        state = .playing
    }

    func pause() {
        pendingCommand = .pause
        state = .paused
    }

    func replay() {
        pendingCommand = .replay
        state = .playing
    }

    func consumePendingCommand() -> SVGAWebPlayerCommand? {
        pendingCommand
    }

    func clearPendingCommand() {
        pendingCommand = nil
    }

    func resetError() {
        state = importedFile == nil ? .empty : .ready
    }

    func handlePlayerMessage(_ message: SVGAPreviewJSMessage) {
        switch message.type {
        case "loaded":
            guard
                let width = message.width,
                let height = message.height,
                let fps = message.fps,
                let frames = message.frames,
                let importedFile
            else {
                state = .error(.metadataUnavailable)
                return
            }

            let values = try? importedFile.sandboxURL.resourceValues(forKeys: [.fileSizeKey])
            mediaInfo = SVGAMediaInfo(
                fileName: importedFile.sandboxURL.lastPathComponent,
                fileSize: FileSizeFormatter.string(from: Int64(values?.fileSize ?? 0)),
                canvasSize: "\(width) x \(height)",
                framesPerSecond: "\(fps)",
                frameCount: "\(frames)",
                loopCount: "0"
            )
            progress = SVGAPreviewProgress(currentFrame: 0, totalFrames: frames, percentageText: "0%")
            state = .ready

        case "progress":
            let totalFrames = message.totalFrames ?? progress.totalFrames
            let currentFrame = message.currentFrame ?? progress.currentFrame
            let percentage = Int((message.progress ?? 0) * 100.0)
            progress = SVGAPreviewProgress(
                currentFrame: currentFrame,
                totalFrames: totalFrames,
                percentageText: "\(max(0, min(100, percentage)))%"
            )

        case "ended":
            state = .finished

        case "error":
            SVGAPreviewLogger.log("Web player error: \(message.error ?? "unknown")")
            state = .error(.parseFailed)

        default:
            break
        }
    }

    private func importFile(from url: URL) {
        state = .loading
        mediaInfo = nil
        progress = .empty
        currentFileName = url.lastPathComponent

        do {
            let importedFile = try fileImportService.importFile(from: url)
            self.importedFile = importedFile
            let data = try Data(contentsOf: importedFile.sandboxURL)
            pendingCommand = .load(
                fileName: importedFile.sandboxURL.lastPathComponent,
                base64Data: data.base64EncodedString()
            )
        } catch let error as SVGAPreviewError {
            state = .error(error)
        } catch {
            state = .error(.copyFailed)
        }
    }
}
