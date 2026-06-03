import Foundation

final class SVGAPlaybackProgressCoordinator {
    var onProgressUpdate: ((SVGAPreviewProgress) -> Void)?

    func update(currentFrame: Int, totalFrames: Int) {
        guard totalFrames > 0 else {
            onProgressUpdate?(.empty)
            return
        }

        let percentage = Int((Double(currentFrame) / Double(totalFrames)) * 100.0)
        let progress = SVGAPreviewProgress(
            currentFrame: currentFrame,
            totalFrames: totalFrames,
            percentageText: "\(max(0, min(100, percentage)))%"
        )
        onProgressUpdate?(progress)
    }

    func reset(totalFrames: Int) {
        update(currentFrame: 0, totalFrames: totalFrames)
    }
}
