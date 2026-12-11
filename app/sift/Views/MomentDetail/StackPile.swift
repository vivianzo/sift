import SwiftData
import SwiftUI

/// A stack drawn as a pile of up to three photos, the cover on top, with a count badge. Smaller
/// stacks draw what they have: two photos make a pile of two, and a single photo lies flat with
/// no badge. A sorted stack gets a check on the corner of its cover.
struct StackPile: View {
  static let photoAspectRatio: CGFloat = 3 / 4
  /// For the two photos under the cover, top down.
  static let tiltsUnderCover: [Angle] = [.degrees(4), .degrees(-5)]

  let stack: Stack

  @Environment(Picks.self) private var picks

  /// The longest side a pile is shown at, in points. Used to request thumbnails.
  private let thumbnailSide: CGFloat = 240
  private let checkSide: CGFloat = 24

  var body: some View {
    VStack(alignment: .leading, spacing: Spacing.sm) {
      pile
        .overlay(alignment: .topTrailing) { countBadge }
        .overlay(alignment: .bottomLeading) { sortedCheck }
      HStack {
        Text(stack.timeText)
        Spacer()
        Text(String.counted(stack.photosOldestFirst.count, "shot"))
      }
      .font(.mono)
      .foregroundStyle(.muted)
    }
    .contentShape(Rectangle())
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("\(String.counted(stack.photosOldestFirst.count, "similar shot")) from \(stack.timeText)")
    .accessibilityValue(picks.isSorted(stack) ? "Sorted, \(picks.likeCount(in: stack)) liked" : "")
  }

  private var pile: some View {
    let photos = Array(stack.pilePhotos.suffix(3))
    return ZStack {
      ForEach(Array(photos.enumerated()), id: \.element.id) { index, photo in
        let depth = photos.count - 1 - index
        pilePhoto(photo)
          .rotationEffect(depth == 0 ? .zero : Self.tiltsUnderCover[depth - 1])
      }
    }
    .aspectRatio(Self.photoAspectRatio, contentMode: .fit)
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

  @ViewBuilder private var sortedCheck: some View {
    if picks.isSorted(stack) {
      Image(systemName: "checkmark")
        .font(.label)
        .foregroundStyle(.paper)
        .frame(width: checkSide, height: checkSide)
        .background(.highlight, in: Circle())
        .overlay(Circle().stroke(.paper, lineWidth: 2))
        .offset(x: -Spacing.xs, y: Spacing.xs)
    }
  }
}

#Preview {
  // Previews have no photo library, so thumbnails show their placeholder.
  // 5 shots, 2 shots, a single photo, and a sorted stack.
  let picks = Picks(context: ModelContext(try! ModelContainer.sift(inMemory: true)))
  picks.finishSorting(Stack.previewConcert[1])
  return LazyVGrid(columns: [GridItem(), GridItem()], spacing: Spacing.xxl) {
    StackPile(stack: Stack.previewConcert[0])
    StackPile(stack: Stack.previewConcert[4])
    StackPile(stack: Stack.previewConcert[2])
    StackPile(stack: Stack.previewConcert[1])
  }
  .padding(Spacing.xl)
  .background(.canvas)
  .environment(PhotoLibrary())
  .environment(picks)
}
