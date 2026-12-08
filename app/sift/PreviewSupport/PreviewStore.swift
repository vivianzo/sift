import SwiftData

// Not inside `#if DEBUG`, like the rest of PreviewSupport.
extension ModelContainer {
  /// An empty store in memory, so previews never read or change saved data.
  static let preview = try! ModelContainer.sift(inMemory: true)
}

extension ModelContext {
  static var preview: ModelContext {
    ModelContainer.preview.mainContext
  }
}
