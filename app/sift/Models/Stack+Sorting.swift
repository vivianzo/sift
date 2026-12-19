import Foundation

/// Where a stack is in sorting, given the user's picks. `picks` returns the mark the user chose
/// for a photo, or nil for a shot they haven't touched.
nonisolated extension Stack {
  /// The user's pick, or the suggestion for a shot they haven't touched.
  func mark(of photo: PhotoMeta, picks: (PhotoMeta.ID) -> Mark?) -> Mark {
    picks(photo.id) ?? .suggestion(for: photo, in: self)
  }

  /// Whether the user has gone through the stack, so every shot in it has a pick.
  func isSorted(picks: (PhotoMeta.ID) -> Mark?) -> Bool {
    photosOldestFirst.allSatisfy { picks($0.id) != nil }
  }

  func likeCount(picks: (PhotoMeta.ID) -> Mark?) -> Int {
    photosOldestFirst.count { mark(of: $0, picks: picks) == .like }
  }
}

nonisolated extension [Stack] {
  /// Stacks still to sort, then sorted ones, each in their original order.
  func unsortedFirst(picks: (PhotoMeta.ID) -> Mark?) -> [Stack] {
    filter { !$0.isSorted(picks: picks) } + filter { $0.isSorted(picks: picks) }
  }
}
