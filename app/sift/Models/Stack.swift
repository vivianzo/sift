import Foundation

/// Shots of the same thing taken moments apart, like a burst at a concert. A photo that looks
/// like nothing near it is a stack of one.
nonisolated struct Stack: Identifiable, Sendable {
  let id: String
  let photosOldestFirst: [PhotoMeta]
  /// Set once the stack's shots are scored.
  var bestGuess: BestGuess?

  /// Returns nil for an empty list, so every stack has at least one photo.
  init?(photos: [PhotoMeta]) {
    let sorted = photos.sorted { $0.date < $1.date }
    guard let first = sorted.first else { return nil }
    self.id = first.id
    self.photosOldestFirst = sorted
  }

  var startDate: Date { photosOldestFirst[0].date }
}

nonisolated extension Stack {
  static let maxGapBetweenPhotos: TimeInterval = 60
  /// Measured on burst photos: sharp shots of one burst are under 0.15 apart, a blurry shot and a
  /// sharp one up to about 0.5.
  static let maxVisualDistance: Double = 0.5
}

/// Builds stacks one photo at a time.
nonisolated struct StackBuilder {
  /// Stacks that a newly added photo can still join.
  private var openStacks: [[PhotoMeta]] = []

  /// Add photos oldest first. Returns the stacks that `photo` closed.
  mutating func add(_ photo: PhotoMeta, visualDistance: (PhotoMeta, PhotoMeta) -> Double?) -> [Stack] {
    let isClosed = { (stack: [PhotoMeta]) in
      photo.date.timeIntervalSince(stack.last!.date) > Stack.maxGapBetweenPhotos
    }
    let closed = openStacks.filter(isClosed)
    openStacks.removeAll(where: isClosed)

    // Join the open stack this photo looks most like, if it's close enough. A nil distance
    // (Vision couldn't read a photo) never matches, so those photos stay alone.
    let mostAlike = openStacks.indices
      .compactMap { index in
        openStacks[index].compactMap { visualDistance(photo, $0) }.min().map { (index, $0) }
      }
      .min { $0.1 < $1.1 }
    if let (index, distance) = mostAlike, distance <= Stack.maxVisualDistance {
      openStacks[index].append(photo)
    } else {
      openStacks.append([photo])
    }
    return closed.compactMap(Stack.init)
  }

  /// Closes and returns the stacks still open, once every photo is added.
  mutating func finish() -> [Stack] {
    defer { openStacks = [] }
    return openStacks.compactMap(Stack.init)
  }
}
