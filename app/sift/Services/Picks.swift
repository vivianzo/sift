import Foundation
import Observation

/// The user's picks: whether each shot is liked, kept, or marked delete. A shot they haven't
/// touched shows its suggestion, which follows the stack's best guess.
///
/// Saved on the device by photo ID, so picks survive relaunching the app and don't depend on
/// how stacks are found.
@Observable
final class Picks {
  private var marksByPhoto: [PhotoMeta.ID: Mark]
  private let defaults: UserDefaults
  private static let defaultsKey = "marks"

  init(defaults: UserDefaults = .standard) {
    self.defaults = defaults
    let saved = defaults.data(forKey: Self.defaultsKey)
    self.marksByPhoto = saved.flatMap { try? JSONDecoder().decode([PhotoMeta.ID: Mark].self, from: $0) } ?? [:]
  }

  func mark(of photo: PhotoMeta, in stack: Stack) -> Mark {
    marksByPhoto[photo.id] ?? .suggestion(for: photo, in: stack)
  }

  func setMark(_ mark: Mark, of photo: PhotoMeta) {
    marksByPhoto[photo.id] = mark
    defaults.set(try? JSONEncoder().encode(marksByPhoto), forKey: Self.defaultsKey)
  }
}
