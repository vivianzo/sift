import Accelerate
import CoreGraphics

nonisolated enum Sharpness {
  /// How much fine detail a photo has: the variance of its edges (a Laplacian filter over the
  /// grayscale image). Blur smooths edges away, so higher is sharper. Only comparable between
  /// photos of the same scene, like the shots in one stack. Nil if the image can't be read.
  static func score(of image: CGImage) -> Double? {
    let width = image.width
    let height = image.height
    guard width > 2, height > 2 else { return nil }

    var gray = [UInt8](repeating: 0, count: width * height)
    let drawn = gray.withUnsafeMutableBytes { pixels in
      guard
        let context = CGContext(
          data: pixels.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
          space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
      else { return false }
      context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
      return true
    }
    guard drawn else { return nil }

    var brightness = gray.map(Float.init)
    var edges = [Float](repeating: 0, count: width * height)
    let laplacian: [Float] = [0, 1, 0, 1, -4, 1, 0, 1, 0]
    let error = brightness.withUnsafeMutableBufferPointer { source in
      edges.withUnsafeMutableBufferPointer { destination in
        var sourceBuffer = vImage_Buffer(
          data: source.baseAddress, height: vImagePixelCount(height), width: vImagePixelCount(width),
          rowBytes: width * MemoryLayout<Float>.stride)
        var destinationBuffer = vImage_Buffer(
          data: destination.baseAddress, height: vImagePixelCount(height), width: vImagePixelCount(width),
          rowBytes: width * MemoryLayout<Float>.stride)
        return vImageConvolve_PlanarF(
          &sourceBuffer, &destinationBuffer, nil, 0, 0, laplacian, 3, 3, 0, vImage_Flags(kvImageEdgeExtend))
      }
    }
    guard error == kvImageNoError else { return nil }

    let mean = vDSP.mean(edges)
    let meanSquare = vDSP.meanSquare(edges)
    return Double(meanSquare - mean * mean)
  }
}
