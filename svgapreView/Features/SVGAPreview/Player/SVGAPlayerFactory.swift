import Foundation

enum SVGAPlayerFactory {
    static func makePlayer() -> SVGAPlayerProviding {
        SVGAKitPlayerAdapter()
    }
}
