import Foundation

struct SVGAPreviewProgress: Equatable {
    let currentFrame: Int
    let totalFrames: Int
    let percentageText: String

    static let empty = SVGAPreviewProgress(currentFrame: 0, totalFrames: 0, percentageText: "0%")
}
