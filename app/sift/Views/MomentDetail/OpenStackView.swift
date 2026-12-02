import SwiftUI

/// An opened stack: every shot, oldest first, laid out like the piles on the moment screen, over
/// a dimmed background. It grows out of its pile and shrinks back into it when closed.
struct OpenStackView: View {
  let stack: Stack

  @Environment(\.dismiss) private var dismiss

  private let columns = Array(repeating: GridItem(.flexible(), spacing: Spacing.lg), count: 2)
  /// The longest side a shot is shown at, in points. Used to request thumbnails.
  private let thumbnailSide: CGFloat = 240

  var body: some View {
    ScrollView {
      LazyVGrid(columns: columns, spacing: Spacing.xxl) {
        ForEach(stack.photosOldestFirst) { photo in
          shot(photo)
        }
      }
      .padding(.horizontal, Spacing.xl)
      .padding(.bottom, Spacing.xxl)
    }
    .safeAreaInset(edge: .top, spacing: Spacing.lg) { header }
    .background(.dimmed)
  }

  private var header: some View {
    HStack(alignment: .firstTextBaseline) {
      VStack(alignment: .leading, spacing: Spacing.xxs) {
        Text(String.counted(stack.photosOldestFirst.count, "shot"))
          .font(.heading)
          .foregroundStyle(.paper)
        Text(stack.timeText)
          .font(.mono)
          .foregroundStyle(.paper.opacity(0.7))
      }
      Spacer()
      Button("Close", systemImage: "xmark") { dismiss() }
        .labelStyle(.iconOnly)
        .font(.bodyEmphasis)
        .foregroundStyle(.ink)
        .frame(width: 36, height: 36)
        .background(.paper, in: Circle())
    }
    .padding(.horizontal, Spacing.xl)
    .padding(.top, Spacing.sm)
  }

  private func shot(_ photo: PhotoMeta) -> some View {
    PhotoThumbnail(id: photo.id, side: thumbnailSide)
      .aspectRatio(3 / 4, contentMode: .fit)
      .clipShape(RoundedRectangle(cornerRadius: Radius.small))
      .padding(Spacing.xxs)
      .background(.paper, in: RoundedRectangle(cornerRadius: Radius.small))
  }
}

#Preview {
  // Previews have no photo library, so thumbnails show their placeholder.
  OpenStackView(stack: Stack.previewConcert[0])
    .environment(PhotoLibrary())
}
