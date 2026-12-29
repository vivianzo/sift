import Foundation
import Testing

@testable import sift

struct StackSortingTests {
  private let start = Date(timeIntervalSince1970: 1_793_581_200)

  /// Three shots, p0 to p2, with p1 as the best guess.
  private func stack() throws -> Stack {
    let photos = (0..<3).map {
      PhotoMeta(id: "p\($0)", date: start.addingTimeInterval(Double($0)), location: nil)
    }
    var stack = try #require(Stack(photos: photos))
    stack.bestGuess = BestGuess(photo: photos[1], reasons: [.sharpest])
    return stack
  }

  @Test func untouchedShotsShowTheirSuggestion() throws {
    let stack = try stack()
    let picks: [PhotoMeta.ID: Mark] = ["p0": .delete]
    #expect(stack.photosOldestFirst.map { stack.mark(of: $0, picks: { picks[$0] }) } == [.delete, .like, .keep])
  }

  @Test func sortedOnceEveryShotHasAPick() throws {
    let stack = try stack()
    let some: [PhotoMeta.ID: Mark] = ["p0": .like, "p1": .keep]
    let all: [PhotoMeta.ID: Mark] = ["p0": .like, "p1": .keep, "p2": .keep]
    #expect(!stack.isSorted(picks: { _ in nil }))
    #expect(!stack.isSorted(picks: { some[$0] }))
    #expect(stack.isSorted(picks: { all[$0] }))
  }

  @Test func likeCountIncludesTheSuggestedLike() throws {
    let stack = try stack()
    #expect(stack.likeCount(picks: { _ in nil }) == 1)
    let picks: [PhotoMeta.ID: Mark] = ["p0": .like, "p1": .delete]
    #expect(stack.likeCount(picks: { picks[$0] }) == 1)
    let both: [PhotoMeta.ID: Mark] = ["p2": .like]
    #expect(stack.likeCount(picks: { both[$0] }) == 2)
  }

  @Test func sortedStacksGoLastInTheirOrder() throws {
    let stacks = try (0..<4).map { i in
      try #require(Stack(photos: [PhotoMeta(id: "s\(i)", date: start.addingTimeInterval(Double(i)), location: nil)]))
    }
    let picks: [PhotoMeta.ID: Mark] = ["s0": .keep, "s2": .like]
    let ordered = stacks.unsortedFirst { $0.isSorted(picks: { picks[$0] }) }
    #expect(ordered.map(\.photosOldestFirst[0].id) == ["s1", "s3", "s0", "s2"])
  }
}
