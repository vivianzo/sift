import Photos
import SwiftUI

/// The two top-level tabs: Moments (sorting) and Vault (favorites).
/// Until Sift can read photos, shows the photo access screen instead.
struct RootView: View {
  @Environment(PhotoLibraryAccess.self) private var photoAccess
  @Environment(PhotoLibrary.self) private var photoLibrary
  @Environment(MomentNames.self) private var momentNames
  @Environment(PhotoStacks.self) private var photoStacks
  @Environment(Picks.self) private var picks

  var body: some View {
    Group {
      switch photoAccess.status {
      case .authorized, .limited:
        tabs
      default:
        PhotoAccessView()
      }
    }
    .task(id: photoAccess.status) {
      await loadPhotosIfAllowed()
    }
    // Access and photos can both change while the app is in the background, e.g. in Settings.
    // Unlike `scenePhase`, this doesn't fire at launch or after the permission prompt.
    .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
      photoAccess.refresh()
      Task { await loadPhotosIfAllowed() }
    }
  }

  private var tabs: some View {
    TabView {
      Tab("Moments", systemImage: "square.stack") {
        tabRoot { MomentsView() }
          .safeAreaInset(edge: .bottom) {
            if photoAccess.status == .limited {
              Banner(
                systemImage: "photo.badge.exclamationmark",
                message: "Sift can only see the photos you selected.",
                button: ("Allow all", photoAccess.openSettings)
              )
              .padding(.horizontal, Spacing.lg)
              .padding(.bottom, Spacing.sm)
            }
          }
      }
      Tab("Vault", systemImage: "heart.text.square") {
        tabRoot { VaultView() }
      }
    }
  }

  private func loadPhotosIfAllowed() async {
    guard photoAccess.status == .authorized || photoAccess.status == .limited else { return }
    photoLibrary.loadRecent()
    photoStacks.forgetMoments(otherThan: photoLibrary.moments)
    // With limited access, photos outside the selection would look deleted.
    if photoAccess.status == .authorized {
      picks.removePicks(keepingOnly: photoLibrary.existingPhotoIDs(among: picks.pickedPhotoIDs))
    }
    // Newest first, matching the Moments list.
    async let stacks: Void = photoStacks.sortMomentsIfNeeded(photoLibrary.moments.reversed())
    await momentNames.lookUp(photoLibrary.moments)
    await stacks
  }

  // SwiftUI doesn't carry this background over to pushed screens, so those set their own.
  private func tabRoot(@ViewBuilder _ content: () -> some View) -> some View {
    NavigationStack {
      content().background(.canvas)
    }
  }
}

#Preview {
  RootView()
    .environment(PhotoLibraryAccess())
    .environment(PhotoLibrary())
    .environment(MomentNames())
    .environment(PhotoStacks(library: PhotoLibrary(), context: .preview))
    .environment(Picks(context: .preview))
    .environment(Albums(context: .preview))
}
