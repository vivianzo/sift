import Foundation
import SwiftData
import Testing

@testable import sift

struct SchemaMigrationTests {
  @Test func aVersion1StoreOpensWithEverythingInIt() throws {
    let url = URL.temporaryDirectory.appending(path: "SchemaMigrationTests-\(UUID().uuidString).store")
    let stack = SiftSchemaV1.SavedStack(photoIDs: ["p0", "p1"], bestGuessID: "p1", bestGuessReasons: [.sharpest])
    do {
      let v1 = try ModelContainer(
        for: Schema(versionedSchema: SiftSchemaV1.self), configurations: ModelConfiguration(url: url))
      let context = ModelContext(v1)
      context.insert(SiftSchemaV1.SavedMoment(id: "p0", photoIDs: ["p0", "p1"], stacks: [stack]))
      context.insert(SiftSchemaV1.SavedPick(photoID: "p0", markRawValue: "delete"))
      try context.save()
    }

    // The app's container upgrades the file to the current version.
    let current = try ModelContainer(
      for: Schema(versionedSchema: SiftSchemaV2.self), migrationPlan: SiftMigrationPlan.self,
      configurations: ModelConfiguration(url: url))
    let context = ModelContext(current)
    let moment = try #require(context.savedMoment(id: "p0"))
    #expect(moment.photoIDs == ["p0", "p1"])
    #expect(moment.stacks.map(\.photoIDs) == [["p0", "p1"]])
    #expect(moment.stacks.first?.bestGuessID == "p1")
    #expect(moment.albumID == nil)
    #expect(moment.albumTitle == nil)
    let picks = try context.fetch(FetchDescriptor<SavedPick>())
    #expect(picks.map(\.photoID) == ["p0"])
    #expect(picks.first?.mark == .delete)
  }
}
