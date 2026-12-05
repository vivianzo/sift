import Foundation

extension Stack {
  /// The shot that represents the stack: the best guess, or the middle shot until it's scored.
  var coverPhoto: PhotoMeta {
    bestGuess?.photo ?? photosOldestFirst[photosOldestFirst.count / 2]
  }

  /// Every photo as a pile, bottom first: the cover on top, and under it the rest oldest first,
  /// so the oldest is just under the cover.
  var pilePhotos: [PhotoMeta] {
    photosOldestFirst.filter { $0.id != coverPhoto.id }.reversed() + [coverPhoto]
  }

  /// Whether to mark `photo` as the best guess. A stack of one has nothing to choose between.
  func isBestGuess(_ photo: PhotoMeta) -> Bool {
    photosOldestFirst.count > 1 && bestGuess?.photo.id == photo.id
  }

  /// "8:42 PM", when the first shot was taken.
  var timeText: String {
    DisplayCalendar.current.time(of: startDate)
  }
}
