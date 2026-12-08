import Foundation
import Observation
import SwiftData

/// The user's picks: whether each shot is liked, kept, or marked delete. A shot they haven't
/// touched shows its suggestion, which follows the stack's best guess.
///
/// Saved with SwiftData by photo ID, so picks survive relaunching the app and don't depend on
/// how stacks are found.
@Observable
final class Picks {
  private var marksByPhoto: [PhotoMeta.ID: Mark]
  @ObservationIgnored private let context: ModelContext

  /// Reads the saved picks, and moves over any saved in `defaults` by earlier builds.
  init(context: ModelContext, defaults: UserDefaults = .standard) {
    self.context = context
    let saved = (try? context.fetch(FetchDescriptor<SavedPick>())) ?? []
    self.marksByPhoto = Dictionary(
      saved.compactMap { pick in Mark(rawValue: pick.markRawValue).map { (pick.photoID, $0) } },
      uniquingKeysWith: { first, _ in first })
    importPicks(from: defaults)
  }

  /// Photos with a saved pick.
  var pickedPhotoIDs: [PhotoMeta.ID] {
    Array(marksByPhoto.keys)
  }

  func mark(of photo: PhotoMeta, in stack: Stack) -> Mark {
    marksByPhoto[photo.id] ?? .suggestion(for: photo, in: stack)
  }

  func setMark(_ mark: Mark, of photo: PhotoMeta) {
    save(mark, forPhoto: photo.id)
  }

  /// Forgets picks of photos that are no longer in the library, such as ones deleted in Photos.
  func removePicks(keepingOnly existingPhotoIDs: Set<PhotoMeta.ID>) {
    let gone = marksByPhoto.keys.filter { !existingPhotoIDs.contains($0) }
    guard !gone.isEmpty else { return }
    for id in gone { marksByPhoto[id] = nil }
    try? context.delete(model: SavedPick.self, where: #Predicate { gone.contains($0.photoID) })
    try? context.save()
  }

  private func save(_ mark: Mark, forPhoto id: PhotoMeta.ID) {
    marksByPhoto[id] = mark
    let existing = try? context.fetch(FetchDescriptor<SavedPick>(predicate: #Predicate { $0.photoID == id })).first
    if let existing {
      existing.markRawValue = mark.rawValue
    } else {
      context.insert(SavedPick(photoID: id, mark: mark))
    }
    try? context.save()
  }

  /// Builds before SwiftData saved picks in `UserDefaults`. Picks already in SwiftData win.
  private func importPicks(from defaults: UserDefaults) {
    let key = "marks"
    guard let data = defaults.data(forKey: key) else { return }
    let old = (try? JSONDecoder().decode([PhotoMeta.ID: Mark].self, from: data)) ?? [:]
    for (id, mark) in old where marksByPhoto[id] == nil {
      save(mark, forPhoto: id)
    }
    defaults.removeObject(forKey: key)
  }
}
