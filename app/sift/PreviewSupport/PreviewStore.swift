import SwiftData

extension ModelContext {
  /// An empty store in memory, so previews never read or change saved data.
  static let preview = ModelContext(try! ModelContainer.sift(inMemory: true))
}
