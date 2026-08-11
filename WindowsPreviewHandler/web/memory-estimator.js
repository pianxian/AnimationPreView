export function estimateSVGABytes({ width = 0, height = 0, frames = 0, fps = 0, payloadBytes = 0 }) {
  const pixelCount = Math.max(width, 0) * Math.max(height, 0);
  const surfaceBytes = pixelCount * 4;

  // Front buffer + compositor/back buffer + a working raster surface.
  const liveSurfaceBytes = surfaceBytes * 3;

  // Keep a short decode/raster cache window instead of assuming every frame is resident.
  const frameCacheWindow = Math.max(1, Math.min(12, fps > 0 ? Math.ceil(fps / 4) : 4));
  const averageFrameCoverage = frames > 0 ? Math.min(0.42, 0.12 + Math.log2(frames + 1) / 20) : 0.18;
  const frameCacheBytes = surfaceBytes * frameCacheWindow * averageFrameCoverage;

  // Zipped payload expands into protobuf/model objects plus image decode surfaces.
  const decodedPayloadBytes = payloadBytes * 2.2;
  const imageDecodeBytes = surfaceBytes * Math.min(1.6, 0.55 + frames / 120);

  return Math.round(liveSurfaceBytes + frameCacheBytes + decodedPayloadBytes + imageDecodeBytes);
}

export function estimatePAGBytes({
  width = 0,
  height = 0,
  graphicsMemoryBytes = 0,
  payloadBytes = 0,
  hasVideo = false
}) {
  const pixelCount = Math.max(width, 0) * Math.max(height, 0);
  const surfaceBytes = pixelCount * 4;

  if (graphicsMemoryBytes > 0) {
    const residentOverheadBytes = surfaceBytes * (hasVideo ? 2.6 : 1.8);
    const decodedPayloadBytes = payloadBytes * 1.35;
    return Math.round(graphicsMemoryBytes + residentOverheadBytes + decodedPayloadBytes);
  }

  const fallbackSurfaceBytes = surfaceBytes * (hasVideo ? 4.6 : 3.2);
  const decodedPayloadBytes = payloadBytes * (hasVideo ? 2.1 : 1.5);
  return Math.round(fallbackSurfaceBytes + decodedPayloadBytes);
}

export function estimateVAPBytes({
  width = 0,
  height = 0,
  videoWidth = 0,
  videoHeight = 0,
  payloadBytes = 0,
  resources = 0
}) {
  const outputSurfaceBytes = Math.max(width, 0) * Math.max(height, 0) * 4;
  const videoSurfaceBytes = Math.max(videoWidth, 0) * Math.max(videoHeight, 0) * 4;
  const compositorBytes = outputSurfaceBytes * 3;
  const decodedVideoBytes = videoSurfaceBytes * 3;
  const resourceBytes = outputSurfaceBytes * Math.min(Math.max(resources, 0), 4) * 0.35;
  return Math.round(compositorBytes + decodedVideoBytes + resourceBytes + payloadBytes * 1.25);
}
