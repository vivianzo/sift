import SwiftUI

/// One moment: why its photos are together, and its stacks drawn as piles. Stacks show up as
/// they're found.
struct MomentDetailView: View {
  let moment: Moment
  let name: String

  @Environment(PhotoStacks.self) private var photoStacks
  @Environment(Picks.self) private var picks
  @State private var openStack: Stack?
  @State private var pileFrames: [Stack.ID: CGRect] = [:]
  @State private var isOpenPileHidden = false

  private let columns = Array(repeating: GridItem(.flexible(), spacing: Spacing.lg), count: 2)

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: Spacing.xl) {
        ScreenHeader(eyebrow: moment.dateText, title: name, subtitle: moment.timeRangeText)
        Banner(systemImage: "mappin.and.ellipse", title: "Why these are together.", message: moment.whyTogether())
        stackingStatus
        piles
      }
      .padding(.horizontal, Spacing.xl)
      .padding(.bottom, Spacing.xxl)
    }
    .background(.canvas)
    .navigationBarTitleDisplayMode(.inline)
    .task(id: moment.id) {
      await photoStacks.sortMomentsIfNeeded([moment])
    }
    // Presented without the slide-up: the shots animate out of the pile themselves.
    .fullScreenCover(item: $openStack) { stack in
      OpenStackView(stack: stack, pileFrame: pileFrames[stack.id] ?? .zero, isPileHidden: $isOpenPileHidden) {
        picks.finishSorting(stack)
        show(nil)
      }
      .presentationBackground(.clear)
    }
  }

  @ViewBuilder private var stackingStatus: some View {
    if let stacks = photoStacks.finishedStacks(for: moment) {
      ProgressBar(
        label: "\(String.counted(moment.photos.count, "photo")) became \(String.counted(stacks.count, "stack"))",
        done: stacks.count { $0.isSorted(picks: picks.pick(of:)) }, total: stacks.count, unit: "sorted")
    } else {
      ProgressBar(
        label: "Finding similar shots", done: photoStacks.sortedPhotoCount(in: moment), total: moment.photos.count)
    }
  }

  private var piles: some View {
    LazyVGrid(columns: columns, spacing: Spacing.xxl) {
      ForEach(photoStacks.stacksByMoment[moment.id, default: []]) { stack in
        Button {
          show(stack)
        } label: {
          StackPile(stack: stack)
            .onGeometryChange(for: CGRect.self) { proxy in
              // Just the photos: they're the top of the pile, 3:4 like the shots.
              let frame = proxy.frame(in: .global)
              return CGRect(
                x: frame.minX, y: frame.minY, width: frame.width, height: frame.width / StackPile.photoAspectRatio)
            } action: { frame in
              pileFrames[stack.id] = frame
            }
        }
        .buttonStyle(.plain)
        .opacity(openStack?.id == stack.id && isOpenPileHidden ? 0 : 1)
        .accessibilityHint("Shows every shot")
      }
    }
  }

  private func show(_ stack: Stack?) {
    var transaction = Transaction()
    transaction.disablesAnimations = true
    withTransaction(transaction) { openStack = stack }
  }
}

#Preview("Stacks found") {
  NavigationStack {
    MomentDetailView(moment: .previewConcert, name: "TD Garden, Boston")
  }
  .environment(PhotoLibrary())
  .environment(
    PhotoStacks(
      library: PhotoLibrary(), context: .preview, stacksByMoment: [Moment.previewConcert.id: Stack.previewConcert])
  )
  .environment(Picks(context: .preview))
}

#Preview("Finding stacks") {
  // Previews have no photo library, so Vision can't read the photos and each one ends up alone.
  let library = PhotoLibrary()
  NavigationStack {
    MomentDetailView(moment: .previewConcert, name: "TD Garden, Boston")
  }
  .environment(library)
  .environment(PhotoStacks(library: library, context: .preview))
  .environment(Picks(context: .preview))
}
