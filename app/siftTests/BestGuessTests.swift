import CoreGraphics
import Foundation
import Testing

@testable import sift

struct BestGuessTests {
  private let start = Date(timeIntervalSince1970: 1_793_581_200)

  private func photos(_ count: Int) -> [PhotoMeta] {
    (0..<count).map { PhotoMeta(id: "p\($0)", date: start.addingTimeInterval(Double($0)), location: nil) }
  }

  private func scores(_ values: [(sharpness: Double, face: Double?)]) -> [String: ShotScore] {
    Dictionary(
      uniqueKeysWithValues: values.enumerated().map {
        ("p\($0.offset)", ShotScore(sharpness: $0.element.sharpness, faceQuality: $0.element.face))
      })
  }

  @Test func noScoresMeansNoGuess() {
    #expect(BestGuess.pick(from: photos(3), scores: [:])?.photo.id == nil)
  }

  @Test func singleShotIsTheOnlyShot() throws {
    let guess = try #require(BestGuess.pick(from: photos(1), scores: scores([(10, nil)])))
    #expect(guess.photo.id == "p0")
    #expect(guess.reasons == [.onlyShot])
  }

  @Test func withoutFacesTheSharpestWins() throws {
    let guess = try #require(BestGuess.pick(from: photos(3), scores: scores([(40, nil), (90, nil), (10, nil)])))
    #expect(guess.photo.id == "p1")
    #expect(guess.reasons == [.sharpest])
  }

  @Test func clearFacesBeatASlightlySharperShot() throws {
    // p0 is sharpest but someone blinked. p1 is nearly as sharp with clear faces.
    let guess = try #require(BestGuess.pick(from: photos(2), scores: scores([(100, 0.2), (90, 0.9)])))
    #expect(guess.photo.id == "p1")
    #expect(guess.reasons == [.clearestFaces])
  }

  @Test func blurryShotLosesEvenWithGoodFaces() throws {
    // p1 has slightly better faces but is badly blurred.
    let guess = try #require(BestGuess.pick(from: photos(2), scores: scores([(100, 0.8), (10, 0.85)])))
    #expect(guess.photo.id == "p0")
    #expect(guess.reasons == [.sharpest])
  }

  @Test func bestOnBothGivesBothReasons() throws {
    let guess = try #require(BestGuess.pick(from: photos(2), scores: scores([(50, 0.4), (100, 0.9)])))
    #expect(guess.reasons == [.clearestFaces, .sharpest])
  }

  @Test func compromiseShotSaysSharpWithClearFaces() throws {
    // p0 is sharpest, p2 has the clearest faces, p1 is close on both.
    let guess = try #require(BestGuess.pick(from: photos(3), scores: scores([(100, 0.1), (95, 0.85), (20, 0.9)])))
    #expect(guess.photo.id == "p1")
    #expect(guess.reasons == [.sharpWithClearFaces])
  }

  @Test func tieGoesToTheEarlierShot() throws {
    let guess = try #require(BestGuess.pick(from: photos(2), scores: scores([(50, nil), (50, nil)])))
    #expect(guess.photo.id == "p0")
  }

  @Test func unscoredShotsAreSkipped() throws {
    var partial = scores([(10, nil), (20, nil)])
    partial["p1"] = nil
    let guess = try #require(BestGuess.pick(from: photos(2), scores: partial))
    #expect(guess.photo.id == "p0")
    #expect(guess.reasons == [.onlyShot])
  }

  @Test func coverIsTheBestGuessOnceScored() throws {
    var stack = try #require(Stack(photos: photos(5)))
    #expect(stack.coverPhoto.id == "p2")
    stack.bestGuess = BestGuess.pick(
      from: stack.photosOldestFirst, scores: scores([(1, nil), (1, nil), (1, nil), (9, nil), (1, nil)]))
    #expect(stack.coverPhoto.id == "p3")
  }

  // MARK: Sharpness

  /// A checkerboard, drawn crisp or blurred by scaling it down and back up.
  private func checkerboard(blurred: Bool) throws -> CGImage {
    let side = 128
    let context = try #require(
      CGContext(
        data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue))
    context.setFillColor(gray: 1, alpha: 1)
    context.fill(CGRect(x: 0, y: 0, width: side, height: side))
    context.setFillColor(gray: 0, alpha: 1)
    for x in stride(from: 0, to: side, by: 8) {
      for y in stride(from: 0, to: side, by: 8) where (x + y) / 8 % 2 == 0 {
        context.fill(CGRect(x: x, y: y, width: 8, height: 8))
      }
    }
    let crisp = try #require(context.makeImage())
    guard blurred else { return crisp }
    let small = try #require(
      CGContext(
        data: nil, width: side / 8, height: side / 8, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue))
    small.interpolationQuality = .high
    small.draw(crisp, in: CGRect(x: 0, y: 0, width: side / 8, height: side / 8))
    context.interpolationQuality = .high
    context.draw(try #require(small.makeImage()), in: CGRect(x: 0, y: 0, width: side, height: side))
    return try #require(context.makeImage())
  }

  @Test func crispImageScoresHigherThanBlurred() throws {
    let crisp = try #require(Sharpness.score(of: checkerboard(blurred: false)))
    let blurred = try #require(Sharpness.score(of: checkerboard(blurred: true)))
    #expect(crisp > blurred * 2)
  }
}
