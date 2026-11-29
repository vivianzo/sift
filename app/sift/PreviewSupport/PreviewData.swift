import CoreLocation
import Foundation

// Sample data for Xcode previews. Not inside `#if DEBUG`: `#Preview` blocks compile in Release
// builds too, so the data has to exist there.
extension Moment {
  /// Five photos at TD Garden, 10 minutes apart. The IDs aren't real photos, so thumbnails
  /// show their placeholder.
  static let preview = Moment(
    photos: (0..<5).map {
      PhotoMeta(
        id: "preview-\($0)",
        date: Date(timeIntervalSince1970: 1_793_581_200 + Double($0) * 600),
        location: CLLocation(latitude: 42.3662, longitude: -71.0621)
      )
    })!
}

extension Stack {
  /// Bursts of 5, 3, 1, 4, and 2 shots from `Moment.previewConcert`, in order.
  static let previewConcert: [Stack] = {
    var remaining = Moment.previewConcert.photos[...]
    return [5, 3, 1, 4, 2].compactMap { size in
      defer { remaining = remaining.dropFirst(size) }
      return Stack(photos: Array(remaining.prefix(size)))
    }
  }()
}

extension Moment {
  /// Five bursts at TD Garden, 20 minutes apart, shots 2 seconds apart.
  static let previewConcert = Moment(
    photos: [5, 3, 1, 4, 2].enumerated().flatMap { burst, size in
      (0..<size).map { shot in
        PhotoMeta(
          id: "concert-\(burst)-\(shot)",
          date: Date(timeIntervalSince1970: 1_793_581_200 + Double(burst) * 1_200 + Double(shot) * 2),
          location: CLLocation(latitude: 42.3662 + Double(burst) * 0.0002, longitude: -71.0621)
        )
      }
    })!
}

extension PhotoStacks {
  /// The concert moment, already sorted into stacks.
  static var previewConcert: PhotoStacks {
    PhotoStacks(library: PhotoLibrary(), stacksByMoment: [Moment.previewConcert.id: Stack.previewConcert])
  }
}
