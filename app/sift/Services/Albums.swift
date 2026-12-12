import Observation
import Photos
import SwiftData

/// Albums in Photos that moments' likes are saved to. An album only holds references to photos
/// in the library, so nothing is copied.
@Observable
final class Albums {
  struct SavedAlbum {
    let album: PHAssetCollection
    let photoIDs: Set<String>

    var title: String {
      album.localizedTitle ?? "Untitled album"
    }
  }

  enum Destination {
    case new(title: String)
    case existing(PHAssetCollection)
  }

  /// The album each moment's likes were last saved to, with the photos now in it. Loaded when a
  /// moment opens, so it follows changes made in Photos.
  private(set) var savedAlbums: [Moment.ID: SavedAlbum] = [:]
  @ObservationIgnored private let context: ModelContext

  init(context: ModelContext) {
    self.context = context
  }

  /// Albums the user made that Sift can add photos to, in Photos' order.
  func editableAlbums() -> [PHAssetCollection] {
    let result = PHAssetCollection.fetchAssetCollections(with: .album, subtype: .albumRegular, options: nil)
    return result.objects(at: IndexSet(integersIn: 0..<result.count)).filter { $0.canPerform(.addContent) }
  }

  /// Forgets the album if the user deleted it in Photos.
  func loadSavedAlbum(of moment: Moment) {
    guard
      let id = context.albumID(of: moment),
      let album = PHAssetCollection.fetchAssetCollections(withLocalIdentifiers: [id], options: nil).firstObject
    else {
      savedAlbums[moment.id] = nil
      return
    }
    savedAlbums[moment.id] = SavedAlbum(album: album, photoIDs: Self.photoIDs(in: album))
  }

  /// Adds the photos to the album, skipping ones already in it, and remembers the album for the
  /// moment. With `addingToFavorites`, also sets their heart in Photos.
  func save(
    _ photoIDs: [String], to destination: Destination, of moment: Moment, addingToFavorites: Bool
  ) async throws {
    let albumID: String
    switch destination {
    case .new(let title):
      albumID = try await Self.addPhotos(photoIDs, toAlbumID: nil, newAlbumTitle: title, addingToFavorites)
    case .existing(let album):
      let alreadyIn = Self.photoIDs(in: album)
      albumID = try await Self.addPhotos(
        photoIDs.filter { !alreadyIn.contains($0) }, toAlbumID: album.localIdentifier, newAlbumTitle: nil,
        addingToFavorites)
    }
    context.setAlbumID(albumID, of: moment)
    loadSavedAlbum(of: moment)
  }

  private static func photoIDs(in album: PHAssetCollection) -> Set<String> {
    let result = PHAsset.fetchAssets(in: album, options: nil)
    return Set(result.objects(at: IndexSet(integersIn: 0..<result.count)).map(\.localIdentifier))
  }

  /// Returns the album's `localIdentifier`. Photos runs the change block on its own queue, so
  /// it's nonisolated and only takes identifiers.
  private nonisolated static func addPhotos(
    _ photoIDs: [String], toAlbumID albumID: String?, newAlbumTitle: String?, _ addingToFavorites: Bool
  ) async throws -> String {
    let created = CreatedAlbum()
    try await PHPhotoLibrary.shared().performChanges {
      let assets = PHAsset.fetchAssets(withLocalIdentifiers: photoIDs, options: nil)
      let request: PHAssetCollectionChangeRequest?
      if let albumID {
        let album = PHAssetCollection.fetchAssetCollections(withLocalIdentifiers: [albumID], options: nil).firstObject
        request = album.flatMap { PHAssetCollectionChangeRequest(for: $0) }
      } else {
        let creation = PHAssetCollectionChangeRequest.creationRequestForAssetCollection(
          withTitle: newAlbumTitle ?? "")
        created.id = creation.placeholderForCreatedAssetCollection.localIdentifier
        request = creation
      }
      request?.addAssets(assets)
      if addingToFavorites {
        assets.enumerateObjects { asset, _, _ in
          PHAssetChangeRequest(for: asset).isFavorite = true
        }
      }
    }
    guard let id = albumID ?? created.id else { throw CocoaError(.fileWriteUnknown) }
    return id
  }
}

/// Carries the new album's identifier out of Photos' change block, which runs once and finishes
/// before `performChanges` returns.
private nonisolated final class CreatedAlbum: @unchecked Sendable {
  var id: String?
}
