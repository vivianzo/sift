import Foundation
import SwiftData
import Testing

@testable import sift

struct SavedStacksTests {
  /// Bursts of 3 and 2 shots, then a single photo.
  private let moment = Moment(
    photos: [0, 1, 2, 120, 121, 300].map {
      PhotoMeta(id: "p\($0)", date: Date(timeIntervalSince1970: 1_793_581_200 + Double($0)), location: nil)
    })!

  private var stacks: [Stack] {
    var stacks = [["p0", "p1", "p2"], ["p120", "p121"], ["p300"]].compactMap { ids in
      Stack(photos: moment.photos.filter { ids.contains($0.id) })
    }
    stacks[0].bestGuess = BestGuess(photo: moment.photos[1], reasons: [.clearestFaces, .sharpest])
    return stacks
  }

  private func ids(_ stacks: [Stack]?) -> [[String]]? {
    stacks?.map { $0.photosOldestFirst.map(\.id) }
  }

  @Test func savedStacksComeBackWithTheirBestGuess() throws {
    let restored = try #require(SavedMoment(moment: moment, stacks: stacks).stacks(for: moment))
    #expect(ids(restored) == [["p0", "p1", "p2"], ["p120", "p121"], ["p300"]])
    #expect(restored[0].bestGuess?.photo.id == "p1")
    #expect(restored[0].bestGuess?.reasons == [.clearestFaces, .sharpest])
    #expect(restored[1].bestGuess == nil)
  }

  @Test func changedPhotosMeanTheStacksAreFoundAgain() {
    let saved = SavedMoment(moment: moment, stacks: stacks)
    // p121 was deleted in Photos.
    let fewer = Moment(photos: moment.photos.filter { $0.id != "p121" })!
    #expect(saved.stacks(for: fewer) == nil)
    let more = Moment(
      photos: moment.photos + [PhotoMeta(id: "p301", date: moment.end.addingTimeInterval(1), location: nil)])!
    #expect(saved.stacks(for: more) == nil)
  }

  @MainActor @Test func savedStacksSkipVisionAfterRelaunch() async throws {
    let store = try ModelContainer.sift(inMemory: true)
    let earlier = ModelContext(store)
    earlier.insert(SavedMoment(moment: moment, stacks: stacks))
    try earlier.save()

    // Tests have no photo library, so if Vision ran, every photo would end up alone.
    let photoStacks = PhotoStacks(library: PhotoLibrary(), context: ModelContext(store))
    await photoStacks.sortMomentsIfNeeded([moment])
    #expect(ids(photoStacks.finishedStacks(for: moment)) == [["p0", "p1", "p2"], ["p120", "p121"], ["p300"]])
  }

  @MainActor @Test func savingAgainReplacesTheSavedStacks() throws {
    let context = ModelContext(try ModelContainer.sift(inMemory: true))
    context.saveStacks(stacks, of: moment)
    let merged = try #require(Stack(photos: Array(moment.photos.prefix(5))))
    context.saveStacks([merged, stacks[2]], of: moment)
    #expect(try context.fetchCount(FetchDescriptor<SavedMoment>()) == 1)
    #expect(
      ids(context.savedMoment(id: moment.id)?.stacks(for: moment)) == [["p0", "p1", "p2", "p120", "p121"], ["p300"]])
  }

  @MainActor @Test func newStacksAreSavedAndOldMomentsForgotten() async throws {
    let store = try ModelContainer.sift(inMemory: true)
    let photoStacks = PhotoStacks(library: PhotoLibrary(), context: ModelContext(store))
    await photoStacks.sortMomentsIfNeeded([moment])
    let saved = try ModelContext(store).fetch(FetchDescriptor<SavedMoment>())
    #expect(saved.map(\.id) == [moment.id])
    #expect(saved.first?.photoIDs.count == moment.photos.count)

    photoStacks.forgetMoments(otherThan: [])
    #expect(try ModelContext(store).fetchCount(FetchDescriptor<SavedMoment>()) == 0)
  }

  @Test func theSavedAlbumIsKeptWhenStacksAreSavedAgain() throws {
    let context = ModelContext(try ModelContainer.sift(inMemory: true))
    context.saveStacks(stacks, of: moment)
    #expect(context.albumID(of: moment) == nil)
    context.setAlbumID("album-1", of: moment)
    context.saveStacks(Array(stacks.prefix(2)), of: moment)
    #expect(context.albumID(of: moment) == "album-1")
  }

  @Test func likesAreOnlyShotsTheUserPicked() {
    let picks: [PhotoMeta.ID: Mark] = ["p0": .like, "p1": .delete, "p121": .like, "p300": .keep]
    #expect(moment.likedPhotos(picks: { picks[$0] }).map(\.id) == ["p0", "p121"])
  }
}
