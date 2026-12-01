import SwiftUI

/// One moment: why its photos are together, and its stacks drawn as piles. Stacks show up as
/// they're found. Tapping a pile opens it below its row to show every shot.
struct MomentDetailView: View {
  let moment: Moment
  let name: String

  @Environment(PhotoStacks.self) private var photoStacks
  @State private var openStackID: Stack.ID?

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

  /// Two piles per row. An opened stack spans the full width under its row, so this isn't a
  /// `LazyVGrid`.
  private var piles: some View {
    let stacks = photoStacks.stacksByMoment[moment.id, default: []]
    let rows = stride(from: 0, to: stacks.count, by: 2).map { Array(stacks[$0..<min($0 + 2, stacks.count)]) }
    return LazyVStack(spacing: Spacing.xxl) {
      ForEach(rows, id: \.first?.id) { row in
        HStack(alignment: .top, spacing: Spacing.lg) {
          ForEach(row) { stack in
            pileButton(stack)
          }
          if row.count == 1 {
            Color.clear.frame(maxWidth: .infinity)
          }
        }
        if let open = row.first(where: { $0.id == openStackID }) {
          StackShots(stack: open) { toggle(open) }
            .transition(.opacity.combined(with: .move(edge: .top)))
        }
      }
    }
  }

  @ViewBuilder private func pileButton(_ stack: Stack) -> some View {
    if stack.photosOldestFirst.count > 1 {
      Button {
        toggle(stack)
      } label: {
        StackPile(stack: stack)
      }
      .buttonStyle(.plain)
      .frame(maxWidth: .infinity)
      .accessibilityAddTraits(openStackID == stack.id ? .isSelected : [])
      .accessibilityHint(openStackID == stack.id ? "Closes the stack" : "Shows every shot")
    } else {
      // A single photo has nothing more to show.
      StackPile(stack: stack)
        .frame(maxWidth: .infinity)
    }
  }

  private func toggle(_ stack: Stack) {
    withAnimation(.snappy) {
      openStackID = openStackID == stack.id ? nil : stack.id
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
