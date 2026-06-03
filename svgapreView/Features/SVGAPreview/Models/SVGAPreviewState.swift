import Foundation

enum SVGAPreviewState: Equatable {
    case empty
    case loading
    case ready
    case playing
    case paused
    case finished
    case error(SVGAPreviewError)
}
