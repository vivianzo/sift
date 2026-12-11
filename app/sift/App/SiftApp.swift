import SwiftData
import SwiftUI

@main
struct SiftApp: App {
  @State private var photoAccess = PhotoLibraryAccess()
  @State private var photoLibrary: PhotoLibrary
  @State private var momentNames = MomentNames()
  @State private var photoStacks: PhotoStacks
  @State private var picks: Picks
  @State private var albums: Albums

  /// Held here for the app's lifetime. Services save through its main context.
  private let store: ModelContainer

  init() {
    // If the saved store can't be opened, Sift still runs, without saving. The file on disk is
    // left as it is.
    store = (try? ModelContainer.sift()) ?? (try! ModelContainer.sift(inMemory: true))
    let library = PhotoLibrary()
    _photoLibrary = State(initialValue: library)
    _photoStacks = State(initialValue: PhotoStacks(library: library, context: store.mainContext))
    _picks = State(initialValue: Picks(context: store.mainContext))
    _albums = State(initialValue: Albums(context: store.mainContext))
  }

  var body: some Scene {
    WindowGroup {
      RootView()
        .environment(photoAccess)
        .environment(photoLibrary)
        .environment(momentNames)
        .environment(photoStacks)
        .environment(picks)
        .environment(albums)
    }
  }
}
