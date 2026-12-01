import SwiftUI

/// Every shot in an opened stack, oldest first, with a button to close it again.
struct StackShots: View {
  let stack: Stack
  let close: () -> Void

  private let columns = Array(repeating: GridItem(.flexible(), spacing: Spacing.xxs), count: 3)
  /// The longest side a shot is shown at, in points. Used to request thumbnails.
  private let thumbnailSide: CGFloat = 160

  var body: some View {
    Card(padding: Spacing.md) {
      VStack(alignment: .leading, spacing: Spacing.md) {
        HStack {
          Text(String.counted(stack.photosOldestFirst.count, "shot"))
            .font(.label)
            .foregroundStyle(.ink)
          Text(stack.timeText)
            .font(.mono)
            .foregroundStyle(.muted)
          Spacer()
          Button("Close", systemImage: "chevron.up", action: close)
            .labelStyle(.iconOnly)
            .font(.label)
        }
        LazyVGrid(columns: columns, spacing: Spacing.xxs) {
          ForEach(stack.photosOldestFirst) { photo in
            PhotoThumbnail(id: photo.id, side: thumbnailSide)
              .aspectRatio(3 / 4, contentMode: .fit)
              .clipShape(RoundedRectangle(cornerRadius: Radius.small))
          }
        }
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityLabel("\(String.counted(stack.photosOldestFirst.count, "shot")) from \(stack.timeText)")
    .accessibilityIdentifier("opened-stack")
  }
}

#Preview {
  StackShots(stack: Stack.previewConcert[0], close: {})
    .padding(Spacing.xl)
    .background(.canvas)
    .environment(PhotoLibrary())
}
