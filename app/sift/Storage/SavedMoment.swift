import SwiftData

typealias SavedMoment = SiftSchemaV1.SavedMoment

extension SiftSchemaV1 {
  /// A moment's photos and the stacks Vision found in them, so the stacks come back at launch
  /// instead of being found again.
  @Model
  final class SavedMoment {
    /// `Moment.id`.
    @Attribute(.unique) var id: String
    var photoIDs: [String]
    /// Oldest first.
    var stacks: [SavedStack]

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
      return stacks.compactMap { saved in
        var stack = Stack(photos: saved.photoIDs.compactMap { photosByID[$0] })
        stack?.bestGuess = saved.bestGuessID.flatMap { photosByID[$0] }.map {
          BestGuess(photo: $0, reasons: saved.bestGuessReasons)
        }
        return stack
      }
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
  }
}
