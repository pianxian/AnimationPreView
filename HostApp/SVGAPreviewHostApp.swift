import AppKit
import OSLog
import SwiftUI

@MainActor
final class HostWindowController: NSWindowController {
    init(model: HostPreviewModel) {
        let hostingController = NSHostingController(rootView: SVGAPreviewHostView(model: model))
        let window = NSWindow(contentViewController: hostingController)
        window.title = HostStrings.appName
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        window.setContentSize(NSSize(width: 980, height: 680))
        window.minSize = NSSize(width: 760, height: 520)
        window.center()
        window.isReleasedWhenClosed = false
        super.init(window: window)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is unavailable")
    }
}

@MainActor
@main
final class HostApplicationDelegate: NSObject, NSApplicationDelegate {
    private let logger = Logger(subsystem: "com.bandian.animationpreview", category: "AppLifecycle")
    private let model = HostPreviewModel()
    private var mainWindowController: HostWindowController?

    static func main() {
        let application = NSApplication.shared
        let delegate = HostApplicationDelegate()
        application.delegate = delegate
        delegate.installMainMenu(on: application)
        application.setActivationPolicy(.regular)

        // NSApplication.delegate is not strongly retained. Keep the delegate
        // alive while NSApplicationMain performs the standard AppKit bootstrap.
        withExtendedLifetime(delegate) {
            _ = NSApplicationMain(CommandLine.argc, CommandLine.unsafeArgv)
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        logger.info("applicationDidFinishLaunching")
        showMainWindow()
    }

    func applicationShouldHandleReopen(
        _ sender: NSApplication,
        hasVisibleWindows flag: Bool
    ) -> Bool {
        showMainWindow()
        return true
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        guard let url = urls.first else { return }
        showMainWindow()
        model.select(url: url)
    }

    @objc private func openDocument(_ sender: Any?) {
        showMainWindow()
        model.openDocumentPicker()
    }

    @objc private func showMainWindowMenuItem(_ sender: Any?) {
        showMainWindow()
    }

    func applicationShouldRestoreSecureApplicationState(_ app: NSApplication) -> Bool {
        false
    }

    func applicationShouldSaveSecureApplicationState(_ app: NSApplication) -> Bool {
        false
    }

    private func showMainWindow() {
        logger.info("showMainWindow requested")
        if mainWindowController == nil {
            // Own the main window explicitly because macOS 26 can suppress a
            // WindowGroup after attempting to restore malformed saved state.
            mainWindowController = HostWindowController(model: model)
            logger.info("main window controller created")
        }
        mainWindowController?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
        logger.info("main window shown; visible=\(self.mainWindowController?.window?.isVisible == true)")
    }

    private func installMainMenu(on application: NSApplication) {
        let mainMenu = NSMenu()

        let applicationMenuItem = NSMenuItem(title: HostStrings.appName, action: nil, keyEquivalent: "")
        mainMenu.addItem(applicationMenuItem)
        let applicationMenu = NSMenu(title: HostStrings.appName)
        applicationMenu.addItem(
            withTitle: HostStrings.about,
            action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)),
            keyEquivalent: ""
        )
        applicationMenu.addItem(.separator())
        applicationMenu.addItem(
            withTitle: HostStrings.quit,
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        applicationMenuItem.submenu = applicationMenu

        let fileMenuItem = NSMenuItem(title: HostStrings.fileMenu, action: nil, keyEquivalent: "")
        mainMenu.addItem(fileMenuItem)
        let fileMenu = NSMenu(title: HostStrings.fileMenu)
        let openItem = fileMenu.addItem(
            withTitle: HostStrings.openMenu,
            action: #selector(openDocument(_:)),
            keyEquivalent: "o"
        )
        openItem.target = self
        fileMenu.addItem(
            withTitle: HostStrings.closeWindow,
            action: #selector(NSWindow.performClose(_:)),
            keyEquivalent: "w"
        )
        fileMenuItem.submenu = fileMenu

        let windowMenuItem = NSMenuItem(title: HostStrings.windowMenu, action: nil, keyEquivalent: "")
        mainMenu.addItem(windowMenuItem)
        let windowMenu = NSMenu(title: HostStrings.windowMenu)
        let showMainWindowItem = windowMenu.addItem(
            withTitle: HostStrings.showMainWindow,
            action: #selector(showMainWindowMenuItem(_:)),
            keyEquivalent: "0"
        )
        showMainWindowItem.target = self
        windowMenuItem.submenu = windowMenu

        application.mainMenu = mainMenu
    }
}
