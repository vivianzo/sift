import Foundation

nonisolated extension Moment {
  /// Shots the user liked, oldest first. Only picks count: a best guess in a stack they haven't
  /// gone through is a suggestion, not a like yet. `picks` returns the mark the user chose for a
  /// photo, or nil for one they haven't touched.
  func likedPhotos(picks: (PhotoMeta.ID) -> Mark?) -> [PhotoMeta] {
    photos.filter { picks($0.id) == .like }
  }
}
