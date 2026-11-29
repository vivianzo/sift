import Foundation

extension Moment {
  /// Up to three photos for a moment's card.
  func coverPhotos(from stacks: [Stack]?) -> [PhotoMeta] {
    if let stacks, !stacks.isEmpty {
      // The cover of each of the three biggest stacks, biggest first. `sorted` isn't stable, so
      // ties go to the earlier stack explicitly.
      let biggest = stacks.enumerated()
        .sorted { ($0.element.photosOldestFirst.count, $1.offset) > ($1.element.photosOldestFirst.count, $0.offset) }
        .prefix(3)
      return biggest.map(\.element.coverPhoto)
    }
    // Without stacks: the first, middle, and last photo.
    guard photos.count > 3 else { return photos }
    return [photos[0], photos[photos.count / 2], photos[photos.count - 1]]
  }

  /// "8:30 PM – 11:02 PM"
  var timeRangeText: String {
    let display = DisplayCalendar.current
    let first = display.time(of: start)
    let last = display.time(of: end)
    return first == last ? first : "\(first) – \(last)"
  }

  /// "Thu, Nov 5", the day the moment started.
  var dateText: String {
    DisplayCalendar.current.day(of: start)
  }
}
