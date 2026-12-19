import SwiftData

/// The current saved format. Adds the album each moment's likes were saved to.
///
/// A new version is needed only when a saved model changes: it gets its own copy of the models,
/// the typealiases point at it, and `SiftMigrationPlan` gets a stage from the version before.
/// Older versions stay, frozen, so SwiftData can upgrade a store from any of them.
enum SiftSchemaV2: VersionedSchema {
  static let versionIdentifier = Schema.Version(2, 0, 0)

  static var models: [any PersistentModel.Type] {
    [SavedMoment.self, SavedPick.self]
  }
}

enum SiftMigrationPlan: SchemaMigrationPlan {
  static var schemas: [any VersionedSchema.Type] {
    [SiftSchemaV1.self, SiftSchemaV2.self]
  }

  static var stages: [MigrationStage] {
    // Only adds an optional field, so SwiftData can do it on its own.
    [.lightweight(fromVersion: SiftSchemaV1.self, toVersion: SiftSchemaV2.self)]
  }
}

extension ModelContainer {
  /// Sift's saved moments and picks. In memory for previews and tests.
  static func sift(inMemory: Bool = false) throws -> ModelContainer {
    try ModelContainer(
      for: Schema(versionedSchema: SiftSchemaV2.self),
      migrationPlan: SiftMigrationPlan.self,
      configurations: ModelConfiguration(isStoredInMemoryOnly: inMemory)
    )
  }
}
