import SwiftUI

/// A stack drawn as a pile of up to three photos, the cover on top, with a count badge. Smaller
/// stacks draw what they have: two photos make a pile of two, and a single photo lies flat with
/// no badge.
struct StackPile: View {
  let stack: Stack

  /// Tilts for the photos under the cover, bottom first.
  private let tilts: [Angle] = [.degrees(-5), .degrees(4)]
  /// The longest side a pile is shown at, in points. Used to request thumbnails.
  private let thumbnailSide: CGFloat = 240

  var body: some View {
    VStack(alignment: .leading, spacing: Spacing.sm) {
      pile
        .overlay(alignment: .topTrailing) { countBadge }
      HStack {
        Text(stack.timeText)
        Spacer()
        Text(String.counted(stack.photosOldestFirst.count, "shot"))
      }
      .font(.mono)
      .foregroundStyle(.muted)
    }
    // The tilted photos poke out past the frame. Keep taps inside it.
    .contentShape(Rectangle())
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("\(String.counted(stack.photosOldestFirst.count, "similar shot")) from \(stack.timeText)")
  }

  private var pile: some View {
    let photos = stack.pilePhotos
    return ZStack {
      ForEach(Array(photos.enumerated()), id: \.element.id) { index, photo in
        pilePhoto(photo)
          .rotationEffect(index < photos.count - 1 ? tilts[index] : .zero)
      }
    }
    .aspectRatio(3 / 4, contentMode: .fit)
  }

  private func pilePhoto(_ photo: PhotoMeta) -> some View {
    PhotoThumbnail(id: photo.id, side: thumbnailSide)
      .clipShape(RoundedRectangle(cornerRadius: Radius.small))
      .padding(Spacing.xxs)
      .background(.paper, in: RoundedRectangle(cornerRadius: Radius.small))
      .overlay(RoundedRectangle(cornerRadius: Radius.small).stroke(.hairline))
  }

  @ViewBuilder private var countBadge: some View {
    if stack.photosOldestFirst.count > 1 {
      Text("×\(stack.photosOldestFirst.count)")
        .font(.mono)
        .foregroundStyle(.canvas)
        .padding(.horizontal, Spacing.xs)
        .padding(.vertical, Spacing.xxs)
        .background(.ink, in: RoundedRectangle(cornerRadius: Radius.small))
        .offset(x: Spacing.xs, y: -Spacing.sm)
    }
  }
}

#Preview {
  // Previews have no photo library, so thumbnails show their placeholder.
  // 5 shots, 2 shots, and a single photo.
  HStack(alignment: .top, spacing: Spacing.lg) {
    StackPile(stack: Stack.previewConcert[0])
    StackPile(stack: Stack.previewConcert[4])
    StackPile(stack: Stack.previewConcert[2])
  }
  .padding(Spacing.xl)
  .background(.canvas)
  .environment(PhotoLibrary())
}
