import SwiftData

/// The first saved format. A new version is needed only when a saved model changes: it gets its
/// own copy of the models, the typealiases point at it, and `SiftMigrationPlan` gets a stage from
/// the version before. Older versions stay, so SwiftData can upgrade a store from any of them.
enum SiftSchemaV1: VersionedSchema {
  static let versionIdentifier = Schema.Version(1, 0, 0)

  static var models: [any PersistentModel.Type] {
    [SavedMoment.self, SavedPick.self]
  }
}

enum SiftMigrationPlan: SchemaMigrationPlan {
  static var schemas: [any VersionedSchema.Type] {
    [SiftSchemaV1.self]
  }

  static var stages: [MigrationStage] {
    []
  }
}

extension ModelContainer {
  /// Sift's saved moments and picks. In memory for previews and tests.
  static func sift(inMemory: Bool = false) throws -> ModelContainer {
    try ModelContainer(
      for: Schema(versionedSchema: SiftSchemaV1.self),
      migrationPlan: SiftMigrationPlan.self,
      configurations: ModelConfiguration(isStoredInMemoryOnly: inMemory)
    )
  }
}
