import SwiftUI

/// One moment: why its photos are together, and its stacks drawn as piles. Stacks show up as
/// they're found. Tapping a pile opens it full screen to show every shot.
struct MomentDetailView: View {
  let moment: Moment
  let name: String

  @Environment(PhotoStacks.self) private var photoStacks
  @State private var openStack: Stack?
  @Namespace private var pileZoom

  private let columns = Array(repeating: GridItem(.flexible(), spacing: Spacing.lg), count: 2)

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: Spacing.xl) {
        ScreenHeader(eyebrow: moment.dateText, title: name, subtitle: moment.timeRangeText)
        Banner(systemImage: "mappin.and.ellipse", title: "Why these are together.", message: moment.whyTogether())
        progress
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
    .fullScreenCover(item: $openStack) { stack in
      OpenStackView(stack: stack)
        .navigationTransition(.zoom(sourceID: stack.id, in: pileZoom))
    }
  }

  @ViewBuilder private var progress: some View {
    if let stacks = photoStacks.finishedStacks(for: moment) {
      Text("\(String.counted(moment.photos.count, "photo")) became \(String.counted(stacks.count, "stack"))")
        .font(.note)
        .foregroundStyle(.muted)
    } else {
      ProgressBar(
        label: "Finding similar shots", done: photoStacks.sortedPhotoCount(in: moment), total: moment.photos.count)
    }
  }

  private var piles: some View {
    LazyVGrid(columns: columns, spacing: Spacing.xxl) {
      ForEach(photoStacks.stacksByMoment[moment.id, default: []]) { stack in
        Button {
          openStack = stack
        } label: {
          StackPile(stack: stack)
        }
        .buttonStyle(.plain)
        .matchedTransitionSource(id: stack.id, in: pileZoom)
        .accessibilityHint("Shows every shot")
      }
    }
  }
}

#Preview("Stacks found") {
  NavigationStack {
    MomentDetailView(moment: .previewConcert, name: "TD Garden, Boston")
  }
  .environment(PhotoLibrary())
  .environment(PhotoStacks(library: PhotoLibrary(), stacksByMoment: [Moment.previewConcert.id: Stack.previewConcert]))
}

#Preview("Finding stacks") {
  // Previews have no photo library, so Vision can't read the photos and each one ends up alone.
  let library = PhotoLibrary()
  NavigationStack {
    MomentDetailView(moment: .previewConcert, name: "TD Garden, Boston")
  }
  .environment(library)
  .environment(PhotoStacks(library: library))
}
