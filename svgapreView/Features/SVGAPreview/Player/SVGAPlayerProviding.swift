import Foundation
import UIKit

protocol SVGAPlayerProviding: AnyObject {
    var playbackDidFinish: (() -> Void)? { get set }
    var playbackProgressDidChange: ((Int, Int) -> Void)? { get set }
    var isPlaying: Bool { get }
    var playerView: UIView { get }

    func load(from url: URL, completion: @escaping (Result<SVGAVideoItem, SVGAPreviewError>) -> Void)
    func play()
    func pause()
    func replay()
    func stop()
}
