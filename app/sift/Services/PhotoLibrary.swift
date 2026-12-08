import Observation
import Photos
import UIKit

/// Recent photos from the library, grouped into moments, and their thumbnails. Views read
/// `moments` and ask for thumbnails here instead of talking to PhotoKit themselves.
@Observable
final class PhotoLibrary {
  /// Oldest first. Each load replaces it.
  private(set) var moments: [Moment] = []

  /// PhotoKit's handle for each photo, used only to request thumbnails. Views never read it,
  /// so changes to it don't redraw anything. Each load replaces it.
  private var assetsByID: [String: PHAsset] = [:]
  private let imageManager = PHCachingImageManager()

  /// Loads photos taken in the last `pastDays` days, newest first.
  func loadRecent(pastDays: Int = 30) {
    let earliestDate = Calendar.current.date(byAdding: .day, value: -pastDays, to: .now) ?? .now
    let options = PHFetchOptions()
    options.predicate = NSPredicate(
      format: "mediaType == %d AND creationDate >= %@",
      PHAssetMediaType.image.rawValue,
      earliestDate as NSDate
    )
    options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]

    let result = PHAsset.fetchAssets(with: options)
    let fetched = result.objects(at: IndexSet(integersIn: 0..<result.count))
    assetsByID = Dictionary(uniqueKeysWithValues: fetched.map { ($0.localIdentifier, $0) })
    let photos = fetched.compactMap { asset in
      asset.creationDate.map { PhotoMeta(id: asset.localIdentifier, date: $0, location: asset.location) }
    }
    moments = Moment.group(photos)
  }

  /// Which of `ids` are still in the library, at any date. With limited access, photos outside
  /// the selection are missing too, so only use this with full access.
  func existingPhotoIDs(among ids: [String]) -> Set<String> {
    let result = PHAsset.fetchAssets(withLocalIdentifiers: ids, options: nil)
    return Set(result.objects(at: IndexSet(integersIn: 0..<result.count)).map(\.localIdentifier))
  }

  /// A small, sharp copy of a photo for Vision, kept in memory only. Nil if the photo is gone or
  /// only in iCloud: Sift doesn't download photos.
  func analysisImage(for id: String) async -> CGImage? {
    guard let asset = assetsByID[id] else { return nil }
    let options = PHImageRequestOptions()
    options.deliveryMode = .highQualityFormat
    options.resizeMode = .fast
    options.isNetworkAccessAllowed = false
    return await withCheckedContinuation { continuation in
      // With `.highQualityFormat`, Photos calls this exactly once.
      imageManager.requestImage(
        for: asset,
        targetSize: CGSize(width: 512, height: 512),
        contentMode: .aspectFit,
        options: options
      ) { @Sendable image, _ in
        continuation.resume(returning: image?.cgImage)
      }
    }
  }

  /// Streams a fast, blurry thumbnail, then the sharp one. Images aren't stored here:
  /// `PHCachingImageManager` keeps its own cache and frees memory as needed.
  /// Cancelling the task that reads the stream, e.g. when a grid cell scrolls away, cancels the request.
  func thumbnails(for id: String, size: CGSize) -> AsyncStream<UIImage> {
    AsyncStream { continuation in
      guard let asset = assetsByID[id] else {
        continuation.finish()
        return
      }
      let options = PHImageRequestOptions()
      options.deliveryMode = .opportunistic
      options.resizeMode = .fast

      // Photos may call this off the main thread, so it must not be main-actor isolated.
      let request = imageManager.requestImage(
        for: asset,
        targetSize: size,
        contentMode: .aspectFill,
        options: options
      ) { @Sendable image, info in
        if let image {
          continuation.yield(image)
        }
        if (info?[PHImageResultIsDegradedKey] as? Bool) != true {
          continuation.finish()
        }
      }
      continuation.onTermination = { _ in
        Task { @MainActor [weak self] in
          self?.imageManager.cancelImageRequest(request)
        }
      }
    }
  }
}
