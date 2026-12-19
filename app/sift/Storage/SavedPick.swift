import SwiftData

typealias SavedPick = SiftSchemaV2.SavedPick

extension SiftSchemaV2 {
  /// The mark the user chose for one photo. Shots they haven't touched have no saved pick.
  @Model
  final class SavedPick {
    @Attribute(.unique) var photoID: String
    /// `Mark.rawValue`. SwiftData can't filter on enum attributes, and finding every delete
    /// needs to.
    var markRawValue: String

    var mark: Mark {
      get { Mark(rawValue: markRawValue) ?? .keep }
      set { markRawValue = newValue.rawValue }
    }

    init(photoID: String, mark: Mark) {
      self.photoID = photoID
      self.markRawValue = mark.rawValue
    }
  }
}
