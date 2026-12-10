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

  func mark(of photo: PhotoMeta, in stack: Stack) -> Mark {
    picksByPhoto[photo.id]?.mark ?? .suggestion(for: photo, in: stack)
  }

  func setMark(_ mark: Mark, of photo: PhotoMeta) {
    if let pick = picksByPhoto[photo.id] {
      pick.mark = mark
    } else {
      insertPick(mark, of: photo)
    }
    try? context.save()
  }

  /// Whether the user has gone through the stack, so every shot in it has a saved pick.
  func isSorted(_ stack: Stack) -> Bool {
    stack.photosOldestFirst.allSatisfy { picksByPhoto[$0.id] != nil }
  }

  func likeCount(in stack: Stack) -> Int {
    stack.photosOldestFirst.count { mark(of: $0, in: stack) == .like }
  }

  /// Saves the suggestion of every shot the user didn't touch, once they've gone through the
  /// stack. The stack then counts as sorted, and its marks stop following the best guess.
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
