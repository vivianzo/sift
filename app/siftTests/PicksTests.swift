import Foundation
import SwiftData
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

  private func newPicks() throws -> Picks {
    Picks(context: ModelContext(try ModelContainer.sift(inMemory: true)))
  }

  /// Sift's store in a file, so a second container can read what the first saved.
  private func container(at url: URL) throws -> ModelContainer {
    try ModelContainer(
      for: Schema(versionedSchema: SiftSchemaV1.self), migrationPlan: SiftMigrationPlan.self,
      configurations: ModelConfiguration(url: url))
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
    let picks = try newPicks()
    picks.setMark(.delete, of: stack.photosOldestFirst[1])
    picks.setMark(.like, of: stack.photosOldestFirst[2])
    #expect(stack.photosOldestFirst.map { picks.mark(of: $0, in: stack) } == [.keep, .delete, .like])
  }

  @Test func untouchedShotsFollowALaterBestGuess() throws {
    var stack = try stack(3, bestGuess: nil)
    let picks = try newPicks()
    #expect(picks.mark(of: stack.photosOldestFirst[2], in: stack) == .keep)
    stack.bestGuess = BestGuess(photo: stack.photosOldestFirst[2], reasons: [.sharpest])
    #expect(picks.mark(of: stack.photosOldestFirst[2], in: stack) == .like)
  }

  @Test func picksSurviveRelaunching() throws {
    let stack = try stack(3, bestGuess: 1)
    let url = URL.temporaryDirectory.appending(path: "PicksTests-\(UUID().uuidString).store")
    let picks = Picks(context: ModelContext(try container(at: url)))
    picks.setMark(.keep, of: stack.photosOldestFirst[1])
    picks.setMark(.delete, of: stack.photosOldestFirst[2])
    // Changing a mark again updates the saved pick instead of adding a second one.
    picks.setMark(.like, of: stack.photosOldestFirst[2])

    // A new container on the same file, like the next launch.
    let relaunched = Picks(context: ModelContext(try container(at: url)))
    #expect(stack.photosOldestFirst.map { relaunched.mark(of: $0, in: stack) } == [.keep, .keep, .like])
    #expect(relaunched.pickedPhotoIDs.count == 2)
  }

  @Test func picksOfDeletedPhotosDropOut() throws {
    let stack = try stack(3, bestGuess: 1)
    let store = try ModelContainer.sift(inMemory: true)
    let picks = Picks(context: ModelContext(store))
    picks.setMark(.delete, of: stack.photosOldestFirst[0])
    picks.setMark(.keep, of: stack.photosOldestFirst[1])

    // p0 was deleted in Photos.
    picks.removePicks(keepingOnly: ["p1", "p2"])
    #expect(picks.pickedPhotoIDs == ["p1"])
    // A deleted photo's pick is gone, so it would show its suggestion again.
    #expect(picks.mark(of: stack.photosOldestFirst[0], in: stack) == .keep)
    let relaunched = Picks(context: ModelContext(store))
    #expect(relaunched.pickedPhotoIDs == ["p1"])
  }

  @Test func finishingAStackSortsItAndKeepsItsSuggestions() throws {
    var stack = try stack(3, bestGuess: 1)
    let picks = try newPicks()
    picks.setMark(.delete, of: stack.photosOldestFirst[0])
    #expect(!picks.isSorted(stack))

    picks.finishSorting(stack)
    #expect(picks.isSorted(stack))
    #expect(stack.photosOldestFirst.map { picks.mark(of: $0, in: stack) } == [.delete, .like, .keep])
    #expect(picks.likeCount(in: stack) == 1)
    // The user saw p1 suggested as the like, so a later best guess doesn't move it.
    stack.bestGuess = BestGuess(photo: stack.photosOldestFirst[2], reasons: [.sharpest])
    #expect(stack.photosOldestFirst.map { picks.mark(of: $0, in: stack) } == [.delete, .like, .keep])
  }

  @Test func markingSomeShotsLeavesTheStackUnsorted() throws {
    let stack = try stack(3, bestGuess: 1)
    let picks = try newPicks()
    picks.setMark(.like, of: stack.photosOldestFirst[0])
    picks.setMark(.keep, of: stack.photosOldestFirst[1])
    #expect(!picks.isSorted(stack))
  }

  @Test func sortedStacksStaySortedAfterRelaunching() throws {
    let stack = try stack(3, bestGuess: 1)
    let store = try ModelContainer.sift(inMemory: true)
    Picks(context: ModelContext(store)).finishSorting(stack)

    let relaunched = Picks(context: ModelContext(store))
    #expect(relaunched.isSorted(stack))
    #expect(relaunched.likeCount(in: stack) == 1)
  }
}
