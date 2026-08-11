import AppKit
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class HostPreviewModel: ObservableObject {
    @Published private(set) var document: PreviewDocument?
    @Published var errorMessage: String?
    @Published var isDropTarget = false

    private var securityScopedURL: URL?

    deinit {
        securityScopedURL?.stopAccessingSecurityScopedResource()
    }

    func openDocumentPicker() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [
            UTType(importedAs: "com.bandian.svga"),
            UTType(importedAs: "com.bandian.pag"),
            .mpeg4Movie
        ]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.prompt = HostStrings.panelOpen

        let completionHandler: (NSApplication.ModalResponse) -> Void = { [weak self, weak panel] response in
            guard response == .OK, let url = panel?.url else {
                return
            }
            self?.select(url: url)
        }

        // Attach the browser to the active SwiftUI window so macOS cannot
        // place a standalone panel behind the app or on another desktop.
        if let window = NSApp.keyWindow ?? NSApp.mainWindow {
            panel.beginSheetModal(for: window, completionHandler: completionHandler)
        } else {
            panel.begin(completionHandler: completionHandler)
        }
    }

    func select(url: URL) {
        let didStartAccessing = url.startAccessingSecurityScopedResource()

        do {
            let nextDocument = try PreviewDocument(url: url)
            securityScopedURL?.stopAccessingSecurityScopedResource()
            securityScopedURL = didStartAccessing ? url : nil
            document = nextDocument
            errorMessage = nil
        } catch {
            if didStartAccessing {
                url.stopAccessingSecurityScopedResource()
            }
            errorMessage = error.localizedDescription
        }
    }

    func acceptDrop(providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first(where: {
            $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier)
        }) else {
            return false
        }

        provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { [weak self] item, _ in
            let url: URL?
            if let data = item as? Data {
                url = URL(dataRepresentation: data, relativeTo: nil)
            } else if let itemURL = item as? URL {
                url = itemURL
            } else {
                url = nil
            }

            guard let url else { return }
            Task { @MainActor in
                self?.select(url: url)
            }
        }
        return true
    }

    func revealInFinder() {
        guard let document else { return }
        NSWorkspace.shared.activateFileViewerSelecting([document.url])
    }

    func closeDocument() {
        securityScopedURL?.stopAccessingSecurityScopedResource()
        securityScopedURL = nil
        document = nil
        errorMessage = nil
    }
}
