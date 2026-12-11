import Observation
import SwiftData

/// The user's picks: whether each shot is liked, kept, or marked delete. A shot they haven't
/// touched shows its suggestion, which follows the stack's best guess.
///
/// Saved with SwiftData by photo ID, so picks survive relaunching the app and don't depend on
/// how stacks are found.
@Observable
final class Picks {
  /// Fetched once at launch, so drawing a shot reads its pick without a fetch.
  private var picksByPhoto: [PhotoMeta.ID: SavedPick]
  @ObservationIgnored private let context: ModelContext

  init(context: ModelContext) {
    self.context = context
    let saved = (try? context.fetch(FetchDescriptor<SavedPick>())) ?? []
    self.picksByPhoto = Dictionary(saved.map { ($0.photoID, $0) }, uniquingKeysWith: { first, _ in first })
  }

  var pickedPhotoIDs: [PhotoMeta.ID] {
    Array(picksByPhoto.keys)
  }

  /// The mark the user chose, or nil for a shot they haven't touched.
  func pick(of photoID: PhotoMeta.ID) -> Mark? {
    picksByPhoto[photoID]?.mark
  }

  func mark(of photo: PhotoMeta, in stack: Stack) -> Mark {
    stack.mark(of: photo, picks: pick(of:))
  }

  func setMark(_ mark: Mark, of photo: PhotoMeta) {
    if let pick = picksByPhoto[photo.id] {
      pick.mark = mark
    } else {
      insertPick(mark, of: photo)
    }
    try? context.save()
  }

  func finishSorting(_ stack: Stack) {
    let untouched = stack.photosOldestFirst.filter { picksByPhoto[$0.id] == nil }
    guard !untouched.isEmpty else { return }
    for photo in untouched {
      insertPick(.suggestion(for: photo, in: stack), of: photo)
    }
    try? context.save()
  }

  /// Forgets picks of photos that are no longer in the library, such as ones deleted in Photos.
  func removePicks(keepingOnly existingPhotoIDs: Set<PhotoMeta.ID>) {
    let gone = picksByPhoto.filter { !existingPhotoIDs.contains($0.key) }
    guard !gone.isEmpty else { return }
    for (id, pick) in gone {
      context.delete(pick)
      picksByPhoto[id] = nil
    }
    try? context.save()
  }

  private func insertPick(_ mark: Mark, of photo: PhotoMeta) {
    let pick = SavedPick(photoID: photo.id, mark: mark)
    context.insert(pick)
    picksByPhoto[photo.id] = pick
  }
}
