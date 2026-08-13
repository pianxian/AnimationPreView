import Foundation

enum HostStrings {
    static let appName = String(
        localized: "app.name",
        defaultValue: "SVGA & PAG PreView",
        comment: "App name shown throughout the installed macOS app"
    )
    static let about = String(
        format: String(localized: "menu.about", defaultValue: "About %@", comment: "Application menu item"),
        appName
    )
    static let quit = String(
        format: String(localized: "menu.quit", defaultValue: "Quit %@", comment: "Application menu item"),
        appName
    )
    static let fileMenu = String(localized: "menu.file", defaultValue: "File", comment: "File menu title")
    static let openMenu = String(localized: "menu.open", defaultValue: "Open...", comment: "Open menu item")
    static let closeWindow = String(
        localized: "menu.closeWindow",
        defaultValue: "Close Window",
        comment: "Close window menu item"
    )
    static let windowMenu = String(
        localized: "menu.window",
        defaultValue: "Window",
        comment: "Window menu title"
    )
    static let showMainWindow = String(
        localized: "menu.showMainWindow",
        defaultValue: "Show Main Window",
        comment: "Window menu item"
    )
    static let open = String(localized: "toolbar.open", defaultValue: "Open", comment: "Open toolbar button")
    static let openHelp = String(
        localized: "toolbar.open.help",
        defaultValue: "Open an animation file",
        comment: "Open toolbar button help"
    )
    static let reveal = String(
        localized: "toolbar.reveal",
        defaultValue: "Show in Finder",
        comment: "Reveal file toolbar button"
    )
    static let close = String(localized: "toolbar.close", defaultValue: "Close", comment: "Close toolbar button")
    static let closeHelp = String(
        localized: "toolbar.close.help",
        defaultValue: "Close the current file",
        comment: "Close toolbar button help"
    )
    static let openFailed = String(
        localized: "alert.openFailed",
        defaultValue: "Unable to Open File",
        comment: "File open error alert title"
    )
    static let ok = String(localized: "common.ok", defaultValue: "OK", comment: "Alert confirmation button")
    static let unknownError = String(
        localized: "error.unknown",
        defaultValue: "Unknown error",
        comment: "Fallback error message"
    )
    static let supportedFormats = String(
        localized: "inspector.supportedFormats",
        defaultValue: "SVGA + PAG + VAP MP4",
        comment: "Supported formats shown in the sidebar"
    )
    static let format = String(localized: "metadata.format", defaultValue: "Format", comment: "File metadata label")
    static let size = String(localized: "metadata.size", defaultValue: "Size", comment: "File metadata label")
    static let modified = String(
        localized: "metadata.modified",
        defaultValue: "Modified",
        comment: "File metadata label"
    )
    static let noFile = String(
        localized: "empty.noFile",
        defaultValue: "No File Open",
        comment: "Sidebar empty state"
    )
    static let openPrompt = String(
        localized: "empty.openPrompt",
        defaultValue: "Open an SVGA, PAG, or VAP MP4 file",
        comment: "Main empty state prompt"
    )
    static let chooseFile = String(
        localized: "empty.chooseFile",
        defaultValue: "Choose File",
        comment: "Main empty state button"
    )
    static let panelOpen = String(
        localized: "panel.open",
        defaultValue: "Open",
        comment: "Open panel confirmation button"
    )
    static let unknownExtension = String(
        localized: "error.unknownExtension",
        defaultValue: "unknown",
        comment: "Unknown file extension placeholder"
    )
    static let unreadableFile = String(
        localized: "error.unreadableFile",
        defaultValue: "This file cannot be read.",
        comment: "Unreadable file error"
    )

    static func unsupportedFormat(_ fileExtension: String) -> String {
        let localizedFormat = String(
            localized: "error.unsupportedFormat",
            defaultValue: "The .%@ file format is not supported.",
            comment: "Unsupported file format error"
        )
        return String(format: localizedFormat, fileExtension.isEmpty ? unknownExtension : fileExtension)
    }
}
