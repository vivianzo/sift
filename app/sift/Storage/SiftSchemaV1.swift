import SwiftData

/// The first saved format, kept as it shipped so SwiftData can upgrade a store from it. Don't
/// change it: change the current version's models instead.
enum SiftSchemaV1: VersionedSchema {
  static let versionIdentifier = Schema.Version(1, 0, 0)

  static var models: [any PersistentModel.Type] {
    [SavedMoment.self, SavedPick.self]
  }

  @Model
  final class SavedMoment {
    @Attribute(.unique) var id: String
    var photoIDs: [String]
    var stacks: [SavedStack]

    init(id: String, photoIDs: [String], stacks: [SavedStack]) {
      self.id = id
      self.photoIDs = photoIDs
      self.stacks = stacks
    }
  }

  nonisolated struct SavedStack: Codable {
    let photoIDs: [String]
    let bestGuessID: String?
    let bestGuessReasons: [BestGuess.Reason]
  }

  @Model
  final class SavedPick {
    @Attribute(.unique) var photoID: String
    var markRawValue: String

    init(photoID: String, markRawValue: String) {
      self.photoID = photoID
      self.markRawValue = markRawValue
    }
  }
}
