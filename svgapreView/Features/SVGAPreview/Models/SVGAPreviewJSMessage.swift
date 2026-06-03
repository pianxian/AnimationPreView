import Foundation

struct SVGAPreviewJSMessage: Decodable {
    let type: String
    let currentFrame: Int?
    let totalFrames: Int?
    let progress: Double?
    let width: Int?
    let height: Int?
    let fps: Int?
    let frames: Int?
    let error: String?
}
