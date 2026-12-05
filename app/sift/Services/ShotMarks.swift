import Observation

/// How the user marked each shot. A shot they haven't touched shows its suggestion, which follows
/// the stack's best guess.
///
/// Held in memory, so marks reset when the app quits.
@Observable
final class ShotMarks {
  private var marksByPhoto: [PhotoMeta.ID: Mark]

  init(marksByPhoto: [PhotoMeta.ID: Mark] = [:]) {
    self.marksByPhoto = marksByPhoto
  }

  func mark(of photo: PhotoMeta, in stack: Stack) -> Mark {
    marksByPhoto[photo.id] ?? .suggestion(for: photo, in: stack)
  }

  func setMark(_ mark: Mark, of photo: PhotoMeta) {
    marksByPhoto[photo.id] = mark
  }
}
