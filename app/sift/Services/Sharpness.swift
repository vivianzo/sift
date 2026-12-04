import Accelerate
import CoreGraphics

/// How much fine detail a photo has. Higher is sharper. Only comparable between photos of the same
/// scene, like the shots in one stack.
nonisolated enum Sharpness {
  static func score(of image: CGImage) -> Double? {
    guard let gray = grayscale(image) else { return nil }
    return variance(of: edges(in: gray))
  }

  /// Brightness only, since sharpness doesn't depend on color.
  private static func grayscale(_ image: CGImage) -> vImage.PixelBuffer<vImage.PlanarF>? {
    guard
      var format = vImage_CGImageFormat(
        bitsPerComponent: 32, bitsPerPixel: 32, colorSpace: CGColorSpaceCreateDeviceGray(),
        bitmapInfo: CGBitmapInfo(
          rawValue: CGBitmapInfo.floatComponents.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
            | CGImageAlphaInfo.none.rawValue))
    else { return nil }
    return try? vImage.PixelBuffer(cgImage: image, cgImageFormat: &format, pixelFormat: vImage.PlanarF.self)
  }

  /// A Laplacian filter: each pixel minus the average of its four neighbors. It's near zero where
  /// brightness changes smoothly and large at sharp edges.
  private static func edges(in gray: vImage.PixelBuffer<vImage.PlanarF>) -> [Float] {
    let laplacian = vImage.ConvolutionKernel2D<Float>(values: [0, 1, 0, 1, -4, 1, 0, 1, 0], width: 3, height: 3)
    let edges = vImage.PixelBuffer<vImage.PlanarF>(size: gray.size)
    gray.convolve(with: laplacian, edgeMode: .extend, destination: edges)
    return edges.array
  }

  /// Blur softens edges, so a blurry photo's edge values stay close together and a sharp photo's
  /// spread out.
  private static func variance(of values: [Float]) -> Double {
    let mean = vDSP.mean(values)
    return Double(vDSP.meanSquare(values) - mean * mean)
  }
}
