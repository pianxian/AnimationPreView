import Foundation
import SVGAPlayer
import UIKit

final class SVGAKitPlayerAdapter: NSObject, SVGAPlayerProviding {
    var playbackDidFinish: (() -> Void)?
    var playbackProgressDidChange: ((Int, Int) -> Void)?
    var isPlaying = false

    let playerView: UIView

    private let parser = SVGAParser()
    private let player = SVGAPlayer()
    private var currentVideoItem: SVGAVideoItem?

    override init() {
        self.playerView = player
        super.init()
        configurePlayer()
    }

    func load(from url: URL, completion: @escaping (Result<SVGAVideoItem, SVGAPreviewError>) -> Void) {
        // Reset the player before parsing a newly imported file to avoid stale frames from the previous preview.
        stop()
        parser.enabledMemoryCache = false
        parser.parse(with: url) { [weak self] videoEntity in
            guard let self, let videoEntity else {
                completion(.failure(.parseFailed))
                return
            }

            self.player.videoItem = videoEntity
            let videoItem = SVGAVideoItem(
                rawValue: videoEntity,
                size: videoEntity.videoSize,
                fps: Int(videoEntity.fps),
                frames: Int(videoEntity.frames)
            )
            self.currentVideoItem = videoItem
            completion(.success(videoItem))
        } failureBlock: { error in
            SVGAPreviewLogger.log("SVGA parse failed: \(error?.localizedDescription ?? "unknown error")")
            completion(.failure(.parseFailed))
        }
    }

    func play() {
        guard currentVideoItem != nil else { return }
        isPlaying = true
        player.startAnimation()
    }

    func pause() {
        isPlaying = false
        player.pauseAnimation()
    }

    func replay() {
        guard currentVideoItem != nil else { return }
        player.step(toFrame: 0, andPlay: false)
        play()
    }

    func stop() {
        isPlaying = false
        player.stopAnimation()
    }

    private func configurePlayer() {
        player.delegate = self
        player.loops = 0
        player.clearsAfterStop = false
        player.contentMode = .scaleAspectFit
        player.backgroundColor = .clear
    }
}

extension SVGAKitPlayerAdapter: SVGAPlayerDelegate {
    func svgaPlayerDidFinishedAnimation(_ player: SVGAPlayer!) {
        isPlaying = false
        playbackDidFinish?()
    }

    func svgaPlayer(_ player: SVGAPlayer!, didAnimatedToFrame frame: Int) {
        let totalFrames = currentVideoItem?.frames ?? 0
        playbackProgressDidChange?(frame + 1, totalFrames)
    }
}
