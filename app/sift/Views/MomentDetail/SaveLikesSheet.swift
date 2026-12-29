import Photos
import SwiftUI

/// Picks the album a moment's likes go to: a new one, or one the user already has. The album the
/// moment saved to last comes first and starts chosen. Likes already in the chosen album are
/// skipped.
struct SaveLikesSheet: View {
  let likeCount: Int
  /// The name a new album starts with.
  let newAlbumTitle: String
  let lastAlbum: PHAssetCollection?
  let albums: [PHAssetCollection]
  let save: (Albums.Destination, _ addingToFavorites: Bool) async throws -> Void

  @Environment(\.dismiss) private var dismiss
  /// Remembered between saves, so it stays the way the user last set it.
  @AppStorage("addLikesToFavorites") private var addsToFavorites = false
  /// Nil for a new album.
  @State private var chosenAlbumID: String?
  @State private var newTitle = ""
  @State private var isSaving = false
  @State private var errorMessage: String?

  var body: some View {
    NavigationStack {
      List {
        newAlbumSection
        yourAlbumsSection
        favoritesSection
      }
      .scrollContentBackground(.hidden)
      .background(.canvas)
      .navigationBarTitleDisplayMode(.inline)
      .toolbar { toolbar }
      .alert("Couldn't save to Photos", isPresented: .constant(errorMessage != nil)) {
        Button("OK") { errorMessage = nil }
      } message: {
        Text(errorMessage ?? "")
      }
    }
    .onAppear {
      newTitle = newAlbumTitle
      chosenAlbumID = lastAlbum?.localIdentifier
    }
    .interactiveDismissDisabled(isSaving)
  }

  private var newAlbumSection: some View {
    Section("New album") {
      albumRow(id: nil) {
        TextField("Album name", text: $newTitle)
          .font(.bodyText)
      }
    }
  }

  @ViewBuilder private var yourAlbumsSection: some View {
    if !orderedAlbums.isEmpty {
      Section("Your albums") {
        ForEach(orderedAlbums, id: \.localIdentifier) { album in
          albumRow(id: album.localIdentifier) {
            Text(album.localizedTitle ?? "Untitled album")
              .font(.bodyText)
          }
        }
      }
    }
  }

  private var favoritesSection: some View {
    Section {
      Toggle("Also add to Favorites", isOn: $addsToFavorites)
        .font(.bodyText)
        .tint(.highlight)
    } footer: {
      Text("Albums link to the photos in your library, so nothing is copied.")
    }
  }

  @ToolbarContentBuilder private var toolbar: some ToolbarContent {
    ToolbarItem(placement: .principal) {
      Text("Save \(String.counted(likeCount, "like"))").font(.heading)
    }
    ToolbarItem(placement: .cancellationAction) {
      Button("Cancel") { dismiss() }
    }
    ToolbarItem(placement: .confirmationAction) {
      if isSaving {
        ProgressView()
      } else {
        Button("Add") {
          Task { await add() }
        }
        .disabled(destination == nil)
      }
    }
  }

  /// The last album first, then the rest in Photos' order.
  private var orderedAlbums: [PHAssetCollection] {
    let others = albums.filter { $0.localIdentifier != lastAlbum?.localIdentifier }
    return (lastAlbum.map { [$0] } ?? []) + others
  }

  private var destination: Albums.Destination? {
    if let chosenAlbumID {
      return .existing(albumID: chosenAlbumID)
    }
    let title = newTitle.trimmingCharacters(in: .whitespaces)
    return title.isEmpty ? nil : .new(title: title)
  }

  private func albumRow(id: String?, @ViewBuilder label: () -> some View) -> some View {
    let isChosen = chosenAlbumID == id
    return HStack {
      Image(systemName: isChosen ? "checkmark.circle.fill" : "circle")
        .foregroundStyle(isChosen ? .highlight : .muted)
      label()
    }
    .contentShape(Rectangle())
    .onTapGesture { chosenAlbumID = id }
    .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
  }

  /// The saving itself is in `Albums`. This only shows the spinner and any error.
  private func add() async {
    guard let destination else { return }
    isSaving = true
    defer { isSaving = false }
    do {
      try await save(destination, addsToFavorites)
      dismiss()
    } catch {
      errorMessage = error.localizedDescription
    }
  }
}

#Preview {
  Color.canvas
    .sheet(isPresented: .constant(true)) {
      SaveLikesSheet(likeCount: 12, newAlbumTitle: "TD Garden, Boston", lastAlbum: nil, albums: []) { _, _ in }
    }
}
