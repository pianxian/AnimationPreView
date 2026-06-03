import Foundation

enum PreviewMemoryEstimator {
    static func estimateSVGABytes(width: Int, height: Int, fps: Int, frames: Int, payloadBytes: Int) -> Int {
        let safeWidth = max(width, 0)
        let safeHeight = max(height, 0)
        let pixelCount = safeWidth * safeHeight
        let surfaceBytes = pixelCount * 4

        let liveSurfaceBytes = surfaceBytes * 3
        let frameCacheWindow = max(1, min(12, fps > 0 ? Int(ceil(Double(fps) / 4.0)) : 4))
        let averageFrameCoverage = frames > 0
            ? min(0.42, 0.12 + log2(Double(frames) + 1.0) / 20.0)
            : 0.18
        let frameCacheBytes = Int(Double(surfaceBytes * frameCacheWindow) * averageFrameCoverage)
        let decodedPayloadBytes = Int(Double(max(payloadBytes, 0)) * 2.2)
        let imageDecodeBytes = Int(Double(surfaceBytes) * min(1.6, 0.55 + Double(frames) / 120.0))

        return liveSurfaceBytes + frameCacheBytes + decodedPayloadBytes + imageDecodeBytes
    }

    static func estimatePAGBytes(
        width: Int,
        height: Int,
        graphicsMemoryBytes: Int,
        payloadBytes: Int,
        hasVideo: Bool
    ) -> Int {
        let safeWidth = max(width, 0)
        let safeHeight = max(height, 0)
        let pixelCount = safeWidth * safeHeight
        let surfaceBytes = pixelCount * 4

        if graphicsMemoryBytes > 0 {
            let residentOverheadBytes = Int(Double(surfaceBytes) * (hasVideo ? 2.6 : 1.8))
            let decodedPayloadBytes = Int(Double(max(payloadBytes, 0)) * 1.35)
            return graphicsMemoryBytes + residentOverheadBytes + decodedPayloadBytes
        }

        let fallbackSurfaceBytes = Int(Double(surfaceBytes) * (hasVideo ? 4.6 : 3.2))
        let decodedPayloadBytes = Int(Double(max(payloadBytes, 0)) * (hasVideo ? 2.1 : 1.5))
        return fallbackSurfaceBytes + decodedPayloadBytes
    }
}
