import Foundation
import Testing

@testable import sift

struct MarkTests {
  private let start = Date(timeIntervalSince1970: 1_793_581_200)

  private func stack(_ count: Int, bestGuess: Int?) throws -> Stack {
    let photos = (0..<count).map {
      PhotoMeta(id: "p\($0)", date: start.addingTimeInterval(Double($0)), location: nil)
    }
    var stack = try #require(Stack(photos: photos))
    stack.bestGuess = bestGuess.map { BestGuess(photo: photos[$0], reasons: [.sharpest]) }
    return stack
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
    let marks = ShotMarks()
    marks.toggle(.delete, of: stack.photosOldestFirst[1], in: stack)
    marks.toggle(.like, of: stack.photosOldestFirst[2], in: stack)
    #expect(stack.photosOldestFirst.map { marks.mark(of: $0, in: stack) } == [.keep, .delete, .like])
  }

  @Test func togglingAMarkThatsOnGoesBackToKeep() throws {
    let stack = try stack(3, bestGuess: 1)
    let marks = ShotMarks()
    // The best guess starts liked, so its heart turns the like off.
    marks.toggle(.like, of: stack.photosOldestFirst[1], in: stack)
    marks.toggle(.delete, of: stack.photosOldestFirst[2], in: stack)
    marks.toggle(.delete, of: stack.photosOldestFirst[2], in: stack)
    #expect(stack.photosOldestFirst.map { marks.mark(of: $0, in: stack) } == [.keep, .keep, .keep])
  }

  @Test func untouchedShotsFollowALaterBestGuess() throws {
    var stack = try stack(3, bestGuess: nil)
    let marks = ShotMarks()
    #expect(marks.mark(of: stack.photosOldestFirst[2], in: stack) == .keep)
    stack.bestGuess = BestGuess(photo: stack.photosOldestFirst[2], reasons: [.sharpest])
    #expect(marks.mark(of: stack.photosOldestFirst[2], in: stack) == .like)
  }
}
