import Foundation

/// What Vision measured on one shot.
nonisolated struct ShotScore: Sendable {
  /// From `Sharpness`. Only comparable within a stack.
  let sharpness: Double
  /// Vision's face capture quality, 0 to 1, for the worst face in the shot. It drops for closed
  /// eyes, blur, and faces turned away. Nil when there are no faces.
  let faceQuality: Double?
}

/// The shot Sift suggests keeping from a stack, and why.
nonisolated struct BestGuess: Sendable {
  enum Reason: String, Sendable {
    case onlyShot = "only shot"
    case sharpest
    case clearestFaces = "clearest faces"
    case sharpWithClearFaces = "sharp, with clear faces"
  }

  let photo: PhotoMeta
  /// One or two, most important first.
  let reasons: [Reason]
}

extension BestGuess {
  /// With faces, how much face quality counts against sharpness.
  static let faceWeight = 0.6

  /// The shot with the best score, or nil if no shot has one. Sharpness is scaled against the
  /// sharpest shot in the stack. When any shot has faces, face quality counts for `faceWeight`
  /// and a shot without faces scores zero for it. Ties go to the earlier shot.
  static func pick(from photos: [PhotoMeta], scores: [String: ShotScore]) -> BestGuess? {
    let scored = photos.compactMap { photo in scores[photo.id].map { (photo, $0) } }
    guard let first = scored.first else { return nil }
    guard scored.count > 1 else { return BestGuess(photo: first.0, reasons: [.onlyShot]) }

    let sharpest = scored.map(\.1.sharpness).max() ?? 0
    let clearestFace = scored.compactMap(\.1.faceQuality).max()
    func value(_ score: ShotScore) -> Double {
      let sharpness = sharpest > 0 ? score.sharpness / sharpest : 0
      guard clearestFace != nil else { return sharpness }
      return faceWeight * (score.faceQuality ?? 0) + (1 - faceWeight) * sharpness
    }
    // A strict `>` keeps the earlier shot on ties.
    let best = scored.reduce(first) { value($1.1) > value($0.1) ? $1 : $0 }

    var reasons: [Reason] = []
    if let clearestFace, best.1.faceQuality == clearestFace { reasons.append(.clearestFaces) }
    if best.1.sharpness == sharpest { reasons.append(.sharpest) }
    return BestGuess(photo: best.0, reasons: reasons.isEmpty ? [.sharpWithClearFaces] : reasons)
  }
}
