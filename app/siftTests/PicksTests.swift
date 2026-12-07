import Foundation
import Testing

@testable import sift

struct PicksTests {
  private let start = Date(timeIntervalSince1970: 1_793_581_200)

  private func stack(_ count: Int, bestGuess: Int?) throws -> Stack {
    let photos = (0..<count).map {
      PhotoMeta(id: "p\($0)", date: start.addingTimeInterval(Double($0)), location: nil)
    }
    var stack = try #require(Stack(photos: photos))
    stack.bestGuess = bestGuess.map { BestGuess(photo: photos[$0], reasons: [.sharpest]) }
    return stack
  }

  /// A new suite for each test, since tests run in parallel.
  private func emptyDefaults() throws -> UserDefaults {
    try #require(UserDefaults(suiteName: "PicksTests-\(UUID().uuidString)"))
  }

  @Test func bestGuessStartsAsLikeAndTheRestAsKeep() throws {
    let stack = try stack(3, bestGuess: 1)
    let marks = stack.photosOldestFirst.map { Mark.suggestion(for: $0, in: stack) }
    #expect(marks == [.keep, .like, .keep])
  }

  @Test func unscoredStackStartsAllKeep() throws {
    let stack = try stack(3, bestGuess: nil)
    #expect(stack.photosOldestFirst.allSatisfy { Mark.suggestion(for: $0, in: stack) == .keep })
  }

  @Test func singlePhotoStartsAsKeep() throws {
    // A stack of one has no best guess to suggest.
    let stack = try stack(1, bestGuess: 0)
    #expect(Mark.suggestion(for: stack.photosOldestFirst[0], in: stack) == .keep)
  }

  @Test func chosenMarkReplacesTheSuggestion() throws {
    let stack = try stack(3, bestGuess: 1)
    let picks = Picks(defaults: try emptyDefaults())
    picks.setMark(.delete, of: stack.photosOldestFirst[1])
    picks.setMark(.like, of: stack.photosOldestFirst[2])
    #expect(stack.photosOldestFirst.map { picks.mark(of: $0, in: stack) } == [.keep, .delete, .like])
  }

  @Test func untouchedShotsFollowALaterBestGuess() throws {
    var stack = try stack(3, bestGuess: nil)
    let picks = Picks(defaults: try emptyDefaults())
    #expect(picks.mark(of: stack.photosOldestFirst[2], in: stack) == .keep)
    stack.bestGuess = BestGuess(photo: stack.photosOldestFirst[2], reasons: [.sharpest])
    #expect(picks.mark(of: stack.photosOldestFirst[2], in: stack) == .like)
  }

  @Test func picksSurviveRelaunching() throws {
    let stack = try stack(3, bestGuess: 1)
    let defaults = try emptyDefaults()
    let picks = Picks(defaults: defaults)
    picks.setMark(.keep, of: stack.photosOldestFirst[1])
    picks.setMark(.delete, of: stack.photosOldestFirst[2])

    let relaunched = Picks(defaults: defaults)
    #expect(stack.photosOldestFirst.map { relaunched.mark(of: $0, in: stack) } == [.keep, .keep, .delete])
  }
}
