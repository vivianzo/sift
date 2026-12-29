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

  /// Where likes go. Holds identifiers, not `PHAssetCollection`s, so it can be passed into
  /// Photos' change block.
  enum Destination: Sendable {
    case new(title: String)
    case existing(albumID: String)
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
    let albums = PHAssetCollection.fetchAssetCollections(with: .album, subtype: .albumRegular, options: nil)
    return allObjects(in: albums).filter { $0.canPerform(.addContent) }
  }

  /// The name of the album the moment saved to last, even if the user has since deleted it in
  /// Photos.
  func lastAlbumTitle(of moment: Moment) -> String? {
    context.savedAlbum(of: moment)?.title
  }

  /// Leaves `savedAlbums` empty for the moment if the user deleted the album in Photos. The saved
  /// identifier and name stay.
  func loadSavedAlbum(of moment: Moment) {
    guard let id = context.savedAlbum(of: moment)?.id, let album = Self.album(id: id) else {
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
    var newPhotoIDs = photoIDs
    if case .existing(let albumID) = destination, let album = Self.album(id: albumID) {
      let alreadyIn = Self.photoIDs(in: album)
      newPhotoIDs = photoIDs.filter { !alreadyIn.contains($0) }
    }
    let albumID = try await Self.addPhotos(newPhotoIDs, to: destination, addingToFavorites: addingToFavorites)
    context.setSavedAlbum(id: albumID, title: Self.album(id: albumID)?.localizedTitle ?? "", of: moment)
    loadSavedAlbum(of: moment)
  }

  private nonisolated static func album(id: String) -> PHAssetCollection? {
    PHAssetCollection.fetchAssetCollections(withLocalIdentifiers: [id], options: nil).firstObject
  }

  private static func photoIDs(in album: PHAssetCollection) -> Set<String> {
    Set(allObjects(in: PHAsset.fetchAssets(in: album, options: nil)).map(\.localIdentifier))
  }

  /// Returns the album's `localIdentifier`. Photos runs the change block on its own queue, so
  /// this is nonisolated.
  private nonisolated static func addPhotos(
    _ photoIDs: [String], to destination: Destination, addingToFavorites: Bool
  ) async throws -> String {
    let created = CreatedAlbum()
    try await PHPhotoLibrary.shared().performChanges {
      let assets = PHAsset.fetchAssets(withLocalIdentifiers: photoIDs, options: nil)
      changeRequest(for: destination, created: created)?.addAssets(assets)
      if addingToFavorites {
        markFavorite(assets)
      }
    }
    switch destination {
    case .existing(let albumID):
      return albumID
    case .new:
      guard let id = created.id else { throw CocoaError(.fileWriteUnknown) }
      return id
    }
  }

  /// Only valid inside a change block. For a new album, puts its identifier in `created`.
  private nonisolated static func changeRequest(
    for destination: Destination, created: CreatedAlbum
  ) -> PHAssetCollectionChangeRequest? {
    switch destination {
    case .new(let title):
      let request = PHAssetCollectionChangeRequest.creationRequestForAssetCollection(withTitle: title)
      created.id = request.placeholderForCreatedAssetCollection.localIdentifier
      return request
    case .existing(let albumID):
      return album(id: albumID).flatMap { PHAssetCollectionChangeRequest(for: $0) }
    }
  }

  /// Only valid inside a change block.
  private nonisolated static func markFavorite(_ assets: PHFetchResult<PHAsset>) {
    assets.enumerateObjects { asset, _, _ in
      PHAssetChangeRequest(for: asset).isFavorite = true
    }
  }
}

/// Carries the new album's identifier out of Photos' change block, which runs once and finishes
/// before `performChanges` returns.
private nonisolated final class CreatedAlbum: @unchecked Sendable {
  var id: String?
}

private func allObjects<T>(in result: PHFetchResult<T>) -> [T] {
  result.objects(at: IndexSet(integersIn: 0..<result.count))
}
