import AppKit

let outputDirectory = CommandLine.arguments.dropFirst().first.map(URL.init(fileURLWithPath:))
    ?? URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let outputs: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

func roundedRect(_ rect: CGRect, radius: CGFloat, color: NSColor) {
    color.setFill()
    NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
}

func renderIcon(size: Int) throws -> Data {
    guard let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: size,
        pixelsHigh: size,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else {
        throw CocoaError(.fileWriteUnknown)
    }

    bitmap.size = NSSize(width: size, height: size)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    NSGraphicsContext.current?.cgContext.scaleBy(
        x: CGFloat(size) / 1024,
        y: CGFloat(size) / 1024
    )
    NSColor.clear.setFill()
    NSRect(x: 0, y: 0, width: 1024, height: 1024).fill()

    roundedRect(CGRect(x: 72, y: 72, width: 880, height: 880), radius: 208, color: NSColor(
        calibratedRed: 0.075,
        green: 0.09,
        blue: 0.11,
        alpha: 1
    ))
    roundedRect(CGRect(x: 180, y: 220, width: 570, height: 570), radius: 92, color: NSColor(
        calibratedRed: 0.16,
        green: 0.78,
        blue: 0.72,
        alpha: 1
    ))
    roundedRect(CGRect(x: 292, y: 268, width: 552, height: 552), radius: 92, color: NSColor(
        calibratedRed: 0.95,
        green: 0.35,
        blue: 0.31,
        alpha: 1
    ))
    roundedRect(CGRect(x: 350, y: 326, width: 436, height: 436), radius: 58, color: NSColor(
        calibratedRed: 0.075,
        green: 0.09,
        blue: 0.11,
        alpha: 1
    ))

    let playPath = NSBezierPath()
    playPath.move(to: NSPoint(x: 500, y: 440))
    playPath.line(to: NSPoint(x: 500, y: 650))
    playPath.line(to: NSPoint(x: 680, y: 545))
    playPath.close()
    NSColor.white.setFill()
    playPath.fill()

    NSGraphicsContext.restoreGraphicsState()
    guard let data = bitmap.representation(using: .png, properties: [:]) else {
        throw CocoaError(.fileWriteUnknown)
    }
    return data
}

try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
for (name, size) in outputs {
    try renderIcon(size: size).write(to: outputDirectory.appendingPathComponent(name))
}
