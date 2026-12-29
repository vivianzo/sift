import Foundation
import SwiftData

typealias SavedMoment = SiftSchemaV2.SavedMoment
typealias SavedStack = SiftSchemaV2.SavedStack

extension SiftSchemaV2 {
  /// A moment's photos and the stacks Vision found in them, so the stacks come back at launch
  /// instead of being found again.
  @Model
  final class SavedMoment {
    @Attribute(.unique) var id: String
    var photoIDs: [String]
    var stacks: [SavedStack]
    /// The `localIdentifier` of the Photos album its likes were last saved to.
    var albumID: String?
    /// That album's name when it was saved, kept if the user deletes the album in Photos.
    var albumTitle: String?

    init(moment: Moment, stacks: [Stack]) {
      self.id = moment.id
      self.photoIDs = moment.photos.map(\.id)
      self.stacks = stacks.map(SavedStack.init)
    }

    /// The saved stacks rebuilt from the moment's photos. Nil if the moment's photos changed
    /// since they were saved, so its stacks have to be found again.
    func stacks(for moment: Moment) -> [Stack]? {
      guard photoIDs.count == moment.photos.count, Set(photoIDs) == Set(moment.photos.map(\.id)) else { return nil }
      let photosByID = Dictionary(uniqueKeysWithValues: moment.photos.map { ($0.id, $0) })
      return stacks.compactMap { $0.stack(from: photosByID) }
    }
  }

  /// One stack of a saved moment, stored inside it.
  nonisolated struct SavedStack: Codable {
    let photoIDs: [String]
    let bestGuessID: String?
    let bestGuessReasons: [BestGuess.Reason]

    init(_ stack: Stack) {
      self.photoIDs = stack.photosOldestFirst.map(\.id)
      self.bestGuessID = stack.bestGuess?.photo.id
      self.bestGuessReasons = stack.bestGuess?.reasons ?? []
    }

    func stack(from photosByID: [PhotoMeta.ID: PhotoMeta]) -> Stack? {
      var stack = Stack(photos: photoIDs.compactMap { photosByID[$0] })
      stack?.bestGuess = bestGuessID.flatMap { photosByID[$0] }.map {
        BestGuess(photo: $0, reasons: bestGuessReasons)
      }
      return stack
    }
  }
}

extension ModelContext {
  func savedMoment(id: Moment.ID) -> SavedMoment? {
    try? fetch(FetchDescriptor<SavedMoment>(predicate: #Predicate { $0.id == id })).first
  }

  /// Replaces what's saved for the moment.
  func saveStacks(_ stacks: [Stack], of moment: Moment) {
    if let saved = savedMoment(id: moment.id) {
      saved.photoIDs = moment.photos.map(\.id)
      saved.stacks = stacks.map(SavedStack.init)
    } else {
      insert(SavedMoment(moment: moment, stacks: stacks))
    }
    try? save()
  }

  /// The album the moment's likes were last saved to, if it was saved.
  func savedAlbum(of moment: Moment) -> (id: String, title: String)? {
    guard let saved = savedMoment(id: moment.id), let id = saved.albumID else { return nil }
    return (id, saved.albumTitle ?? "")
  }

  func setSavedAlbum(id: String, title: String, of moment: Moment) {
    guard let saved = savedMoment(id: moment.id) else { return }
    saved.albumID = id
    saved.albumTitle = title
    try? save()
  }

  func deleteSavedMoments(otherThan moments: [Moment]) {
    let ids = moments.map(\.id)
    try? delete(model: SavedMoment.self, where: #Predicate { !ids.contains($0.id) })
    try? save()
  }
}
