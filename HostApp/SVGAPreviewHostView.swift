import SwiftUI
import UniformTypeIdentifiers

struct SVGAPreviewHostView: View {
    @StateObject private var model: HostPreviewModel

    init(model: HostPreviewModel) {
        _model = StateObject(wrappedValue: model)
    }

    var body: some View {
        HStack(spacing: 0) {
            inspector
                .frame(width: 260)

            Divider()

            previewWorkspace
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 760, minHeight: 520)
        .toolbar {
            ToolbarItemGroup {
                Button(action: model.openDocumentPicker) {
                    Label(HostStrings.open, systemImage: "folder")
                }
                .help(Text(verbatim: HostStrings.openHelp))

                Button(action: model.revealInFinder) {
                    Label(HostStrings.reveal, systemImage: "arrow.forward.square")
                }
                .help(Text(verbatim: HostStrings.reveal))
                .disabled(model.document == nil)

                Button(action: model.closeDocument) {
                    Label(HostStrings.close, systemImage: "xmark")
                }
                .help(Text(verbatim: HostStrings.closeHelp))
                .disabled(model.document == nil)
            }
        }
        .onDrop(
            of: [UTType.fileURL.identifier],
            isTargeted: $model.isDropTarget,
            perform: model.acceptDrop
        )
        .alert(HostStrings.openFailed, isPresented: errorBinding) {
            Button(HostStrings.ok, role: .cancel) {
                model.errorMessage = nil
            }
        } message: {
            Text(verbatim: model.errorMessage ?? HostStrings.unknownError)
        }
    }

    private var inspector: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Label(HostStrings.appName, systemImage: "play.square.stack")
                    .font(.headline)
                Text(verbatim: HostStrings.supportedFormats)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(20)

            Divider()

            if let document = model.document {
                VStack(alignment: .leading, spacing: 18) {
                    metadataRow(HostStrings.format, value: document.format.displayName)
                    metadataRow(HostStrings.size, value: ByteCountFormatter.string(
                        fromByteCount: Int64(document.fileSize),
                        countStyle: .file
                    ))
                    if let modificationDate = document.modificationDate {
                        metadataRow(HostStrings.modified, value: modificationDate.formatted(
                            date: .abbreviated,
                            time: .shortened
                        ))
                    }

                    Divider()

                    Text(document.displayName)
                        .font(.callout.weight(.medium))
                        .textSelection(.enabled)
                        .lineLimit(3)
                }
                .padding(20)
            } else {
                Text(verbatim: HostStrings.noFile)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .padding(20)
            }

            Spacer()
        }
        .background(.bar)
    }

    private var previewWorkspace: some View {
        ZStack {
            Color(nsColor: .windowBackgroundColor)

            if let document = model.document {
                QuickLookPreviewView(url: document.url)
                    .id(document.url)
            } else {
                VStack(spacing: 14) {
                    Image(systemName: "doc.badge.plus")
                        .font(.system(size: 42, weight: .regular))
                        .foregroundStyle(.secondary)
                    Text(verbatim: HostStrings.openPrompt)
                        .font(.title3.weight(.semibold))
                    Button(action: model.openDocumentPicker) {
                        Text(verbatim: HostStrings.chooseFile)
                    }
                        .buttonStyle(.borderedProminent)
                }
            }

            if model.isDropTarget {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(.tint, style: StrokeStyle(lineWidth: 3, dash: [8, 6]))
                    .padding(12)
                    .allowsHitTesting(false)
            }
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { model.errorMessage != nil },
            set: { isPresented in
                if !isPresented {
                    model.errorMessage = nil
                }
            }
        )
    }

    private func metadataRow(_ label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.callout.monospacedDigit())
        }
    }
}
