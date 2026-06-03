import SwiftUI

@main
struct SVGAPreviewHostApp: App {
    var body: some Scene {
        WindowGroup {
            SVGAPreviewHostView()
        }
        .windowResizability(.contentSize)
    }
}
