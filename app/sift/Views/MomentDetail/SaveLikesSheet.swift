import Photos
import SwiftUI

/// Picks the album a moment's likes go to: a new one named after the moment, or one the user
/// already has. The album the moment saved to last comes first and starts chosen. Likes already
/// in the chosen album are skipped.
struct SaveLikesSheet: View {
  let likeCount: Int
  let momentName: String
  let lastAlbum: PHAssetCollection?
  let albums: [PHAssetCollection]
  let save: (Albums.Destination, _ addingToFavorites: Bool) async throws -> Void

  @Environment(\.dismiss) private var dismiss
  @AppStorage("addLikesToFavorites") private var addsToFavorites = false
  /// Nil for a new album.
  @State private var chosenAlbumID: String?
  @State private var newTitle = ""
  @State private var isSaving = false
  @State private var errorMessage: String?

  var body: some View {
    NavigationStack {
      List {
        Section {
          albumRow(id: nil) {
            TextField("Album name", text: $newTitle)
              .font(.bodyText)
          }
        } header: {
          Text("New album")
        }
        if !orderedAlbums.isEmpty {
          Section {
            ForEach(orderedAlbums, id: \.localIdentifier) { album in
              albumRow(id: album.localIdentifier) {
                Text(album.localizedTitle ?? "Untitled album")
                  .font(.bodyText)
              }
            }
          } header: {
            Text("Your albums")
          }
        }
        Section {
          Toggle("Also add to Favorites", isOn: $addsToFavorites)
            .font(.bodyText)
            .tint(.highlight)
        } footer: {
          Text("Albums link to the photos in your library, so nothing is copied.")
        }
      }
      .scrollContentBackground(.hidden)
      .background(.canvas)
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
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
            Button("Add", action: add)
              .disabled(destination == nil)
          }
        }
      }
      .alert("Couldn't save to Photos", isPresented: .constant(errorMessage != nil)) {
        Button("OK") { errorMessage = nil }
      } message: {
        Text(errorMessage ?? "")
      }
    }
    .onAppear {
      newTitle = momentName
      chosenAlbumID = lastAlbum?.localIdentifier
    }
    .interactiveDismissDisabled(isSaving)
  }

  /// The last album first, then the rest in Photos' order.
  private var orderedAlbums: [PHAssetCollection] {
    let others = albums.filter { $0.localIdentifier != lastAlbum?.localIdentifier }
    return (lastAlbum.map { [$0] } ?? []) + others
  }

  private var destination: Albums.Destination? {
    if let chosenAlbumID {
      return orderedAlbums.first { $0.localIdentifier == chosenAlbumID }.map { .existing($0) }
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

  private func add() {
    guard let destination else { return }
    isSaving = true
    Task {
      do {
        try await save(destination, addsToFavorites)
        dismiss()
      } catch {
        errorMessage = error.localizedDescription
      }
      isSaving = false
    }
  }
}

#Preview {
  Color.canvas
    .sheet(isPresented: .constant(true)) {
      SaveLikesSheet(likeCount: 12, momentName: "TD Garden, Boston", lastAlbum: nil, albums: []) { _, _ in }
    }
}
