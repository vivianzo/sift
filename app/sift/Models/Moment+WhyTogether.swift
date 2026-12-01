import Foundation

extension Moment {
  /// "Taken over 2 hr, 52 min, all within 500 ft of each other." Explains the grouping so it
  /// never feels random.
  func whyTogether(in display: DisplayCalendar = .current) -> String {
    guard photos.count > 1 else {
      return "A single photo, with nothing else taken within \(display.duration(Self.maxGap))."
    }
    let length = end.timeIntervalSince(start)
    let taken = length < 60 ? "Taken within a minute" : "Taken over \(display.duration(length))"
    guard center != nil else {
      return "\(taken), with no gap longer than \(display.duration(Self.maxGap))."
    }
    // Every photo is within `spread` of the center, so any two are within twice that.
    let across = max(10, (spread * 2 / 10).rounded(.up) * 10)
    return "\(taken), all within \(display.distance(meters: across)) of each other."
  }
}
