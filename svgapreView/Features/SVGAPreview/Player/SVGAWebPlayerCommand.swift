import Foundation

enum SVGAWebPlayerCommand {
    case load(fileName: String, base64Data: String)
    case play
    case pause
    case replay
}
