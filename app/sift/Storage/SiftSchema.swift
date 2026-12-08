import SwiftData

/// The first saved format. Changing a saved model means adding a new version and a migration
/// stage in `SiftMigrationPlan`, in the same change.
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
