import Foundation

/// What happens to a shot once its moment is finished.
nonisolated enum Mark: String, Codable, Sendable {
  /// Saved to the moment's album.
  case like
  /// Stays in the library as it is.
  case keep
  /// Deleted with the moment's other deletes, in one batch the user confirms.
  case delete

  /// The mark a shot starts with: the best guess as a like, everything else as keep, so an
  /// unmarked shot is never deleted.
  static func suggestion(for photo: PhotoMeta, in stack: Stack) -> Mark {
    stack.isBestGuess(photo) ? .like : .keep
  }
}
