import Foundation

extension Stack {
  /// The shot that represents the stack: the best guess, or the middle shot until it's scored.
  var coverPhoto: PhotoMeta {
    bestGuess?.photo ?? photosOldestFirst[photosOldestFirst.count / 2]
  }

  /// Up to three photos to draw as a pile, bottom first, with the cover on top.
  var pilePhotos: [PhotoMeta] {
    let underneath = photosOldestFirst.filter { $0.id != coverPhoto.id }.prefix(2)
    return underneath + [coverPhoto]
  }

  /// The order an opened stack shows its shots in: the best guess, then the rest oldest first.
  var photosBestFirst: [PhotoMeta] {
    guard let best = bestGuess?.photo else { return photosOldestFirst }
    return [best] + photosOldestFirst.filter { $0.id != best.id }
  }

  /// "8:42 PM", when the first shot was taken.
  var timeText: String {
    DisplayCalendar.current.time(of: startDate)
  }
}
