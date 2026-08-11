import Foundation

enum QuickLookStrings {
    static let svgaSubtitle = String(
        localized: "preview.subtitle.svga",
        defaultValue: "Quick Look SVGA preview. Press Space to view the animation.",
        comment: "SVGA Quick Look preview subtitle"
    )
    static let pagSubtitle = String(
        localized: "preview.subtitle.pag",
        defaultValue: "Quick Look PAG preview. Press Space to view the animation.",
        comment: "PAG Quick Look preview subtitle"
    )
    static let vapSubtitle = String(
        localized: "preview.subtitle.vap",
        defaultValue: "Quick Look Tencent VAP MP4 preview.",
        comment: "VAP MP4 Quick Look preview subtitle"
    )
    static let standardMP4Subtitle = String(
        localized: "preview.subtitle.standardMP4",
        defaultValue: "Standard MP4 video preview. No Tencent VAP configuration was detected.",
        comment: "Standard MP4 fallback preview subtitle"
    )
    static let size = String(localized: "metric.size", defaultValue: "Size", comment: "Preview size metric")
    static let frameRate = String(
        localized: "metric.frameRate",
        defaultValue: "Frame Rate",
        comment: "Preview frame rate metric"
    )
    static let estimatedMemory = String(
        localized: "metric.estimatedMemory",
        defaultValue: "Estimated Memory",
        comment: "Preview memory metric"
    )
    static let parsing = String(localized: "state.parsing", defaultValue: "Parsing", comment: "Parsing state")
    static let playing = String(localized: "state.playing", defaultValue: "Playing", comment: "Playback state")
    static let previewFailed = String(
        localized: "state.previewFailed",
        defaultValue: "Preview Failed",
        comment: "Preview failure state"
    )
    static let unableToPlay = String(
        localized: "state.unableToPlay",
        defaultValue: "Unable to Play",
        comment: "MP4 playback failure state"
    )
    static let mp4WarningTitle = String(
        localized: "warning.mp4.title",
        defaultValue: "MP4 Playback Warning",
        comment: "MP4 playback warning title"
    )
    static let mp4WarningDetail = String(
        localized: "warning.mp4.detail",
        defaultValue: "The file may be damaged, use an unsupported codec, or contain invalid VAP metadata. Error: ",
        comment: "MP4 playback warning description before error details"
    )
    static let standardMP4 = String(
        localized: "format.standardMP4",
        defaultValue: "Standard MP4",
        comment: "Standard MP4 format label"
    )
    static let frames = String(localized: "unit.frames", defaultValue: "frames", comment: "Frame count unit")
    static let unknownScriptError = String(
        localized: "error.unknownScript",
        defaultValue: "Unknown script error",
        comment: "Fallback JavaScript error"
    )
    static let unhandledPromise = String(
        localized: "error.unhandledPromise",
        defaultValue: "Unhandled Promise rejection",
        comment: "Unhandled JavaScript promise error"
    )
    static let svgaRuntimeUnavailable = String(
        localized: "error.svgaRuntimeUnavailable",
        defaultValue: "The SVGA Web player could not be loaded.",
        comment: "SVGA runtime load error"
    )
    static let pagRuntimeUnavailable = String(
        localized: "error.pagRuntimeUnavailable",
        defaultValue: "The PAG Web runtime could not be loaded.",
        comment: "PAG runtime load error"
    )
    static let pagParseFailed = String(
        localized: "error.pagParseFailed",
        defaultValue: "The PAG file could not be parsed.",
        comment: "PAG parsing error"
    )
    static let vapRuntimeUnavailable = String(
        localized: "error.vapRuntimeUnavailable",
        defaultValue: "The Tencent VAP Web runtime could not be loaded.",
        comment: "VAP runtime load error"
    )
    static let mp4DecodeFailed = String(
        localized: "error.mp4DecodeFailed",
        defaultValue: "The MP4 video could not be decoded.",
        comment: "Standard MP4 decoding error"
    )
    static let vapMP4DecodeFailed = String(
        localized: "error.vapMP4DecodeFailed",
        defaultValue: "The VAP MP4 video could not be decoded.",
        comment: "VAP MP4 decoding error"
    )
    static let nativePAGUnavailable = String(
        localized: "error.nativePAGUnavailable",
        defaultValue: "The native libpag framework is unavailable in this build.",
        comment: "Native PAG framework unavailable error"
    )
    static let missingJavaScript = String(
        localized: "error.missingJavaScript",
        defaultValue: "A JavaScript resource required for Quick Look preview is missing.",
        comment: "Missing JavaScript resource error"
    )
    static let previewTimedOut = String(
        localized: "error.previewTimedOut",
        defaultValue: "The Quick Look preview timed out.",
        comment: "Preview timeout error"
    )

    static func javaScript(_ detail: String) -> String {
        let localizedFormat = String(
            localized: "error.javaScript",
            defaultValue: "The Quick Look preview script failed: %@",
            comment: "JavaScript execution error"
        )
        return String(format: localizedFormat, detail)
    }

    static func unsupportedFormat(_ fileExtension: String) -> String {
        let localizedFormat = String(
            localized: "error.unsupportedFormat",
            defaultValue: "Preview is not supported for .%@ files.",
            comment: "Unsupported Quick Look file format error"
        )
        return String(format: localizedFormat, fileExtension)
    }
}

enum SVGAQuickLookError: LocalizedError {
    case missingJavaScript
    case javaScript(String)
    case previewTimedOut
    case unsupportedFormat(String)

    var errorDescription: String? {
        switch self {
        case .missingJavaScript:
            return QuickLookStrings.missingJavaScript
        case .javaScript(let detail):
            return QuickLookStrings.javaScript(detail)
        case .previewTimedOut:
            return QuickLookStrings.previewTimedOut
        case .unsupportedFormat(let ext):
            return QuickLookStrings.unsupportedFormat(ext)
        }
    }
}
