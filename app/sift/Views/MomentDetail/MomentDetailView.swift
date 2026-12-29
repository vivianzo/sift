import SwiftUI

/// One moment: why its photos are together, and its stacks drawn as piles. Stacks show up as
/// they're found. Once shots are liked, a button in the navigation bar saves them to an album.
struct MomentDetailView: View {
  let moment: Moment
  let name: String

  @Environment(PhotoStacks.self) private var photoStacks
  @Environment(Picks.self) private var picks
  @Environment(Albums.self) private var albums
  @State private var openStack: Stack?
  @State private var pileFrames: [Stack.ID: CGRect] = [:]
  @State private var isOpenPileHidden = false
  @State private var isSavingLikes = false
  /// A pile that was just sorted, hidden while it moves down to the sorted ones.
  @State private var movingStack: Stack.ID?
  /// The open stack keeps its place until it's closed, even if marking its shots sorts it.
  @State private var heldStack: (id: Stack.ID, isSorted: Bool)?

  private let columns = Array(repeating: GridItem(.flexible(), spacing: Spacing.lg), count: 2)

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: Spacing.xl) {
        ScreenHeader(eyebrow: moment.dateText, title: name, subtitle: moment.timeRangeText)
        Banner(systemImage: "mappin.and.ellipse", title: "Why these are together.", message: moment.whyTogether())
        stackingStatus
        savedAlbumBanner
        piles
      }
      .padding(.horizontal, Spacing.xl)
      .padding(.bottom, Spacing.xxl)
    }
    .background(.canvas)
    .navigationBarTitleDisplayMode(.inline)
    .toolbar { toolbar }
    .task(id: moment.id) {
      albums.loadSavedAlbum(of: moment)
      await photoStacks.sortMomentsIfNeeded([moment])
    }
    .sheet(isPresented: $isSavingLikes) { saveLikesSheet }
    // Presented without the slide-up: the shots animate out of the pile themselves.
    .fullScreenCover(item: $openStack) { stack in
      OpenStackView(stack: stack, pileFrame: pileFrames[stack.id] ?? .zero, isPileHidden: $isOpenPileHidden) {
        close(stack, isDone: $0)
      }
      .presentationBackground(.clear)
    }
  }

  @ToolbarContentBuilder private var toolbar: some ToolbarContent {
    if unsavedLikeCount > 0 {
      ToolbarItem(placement: .topBarTrailing) { saveLikesButton }
    }
  }

  private var saveLikesSheet: some View {
    let lastAlbum = albums.savedAlbums[moment.id]?.album
    return SaveLikesSheet(
      likeCount: likedPhotoIDs.count,
      // Offers the old name again if the user deleted the album in Photos.
      newAlbumTitle: (lastAlbum == nil ? albums.lastAlbumTitle(of: moment) : nil) ?? name,
      lastAlbum: lastAlbum,
      albums: albums.editableAlbums()
    ) { destination, addingToFavorites in
      try await albums.save(likedPhotoIDs, to: destination, of: moment, addingToFavorites: addingToFavorites)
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

  private var likedPhotoIDs: [PhotoMeta.ID] {
    moment.photos.filter { picks.pick(of: $0.id) == .like }.map(\.id)
  }

  /// Likes that aren't in the album the moment saved to last.
  private var unsavedLikeCount: Int {
    let saved = albums.savedAlbums[moment.id]?.photoIDs ?? []
    return likedPhotoIDs.count { !saved.contains($0) }
  }

  @ViewBuilder private var savedAlbumBanner: some View {
    if let saved = albums.savedAlbums[moment.id] {
      Banner(
        systemImage: "checkmark.circle",
        title: "Saved to \u{201C}\(saved.title)\u{201D}.",
        message: "\(String.counted(likedPhotoIDs.count { saved.photoIDs.contains($0) }, "like")) in the album.")
    }
  }

  private var saveLikesButton: some View {
    Button {
      isSavingLikes = true
    } label: {
      // Not a Label: toolbars show those as the icon alone.
      HStack(spacing: Spacing.xs) {
        Image(systemName: "heart")
        Text("Add \(unsavedLikeCount)")
      }
      .font(.label)
      .padding(.horizontal, Spacing.xs)
    }
    .accessibilityLabel("Add \(String.counted(unsavedLikeCount, "like")) to an album")
  }

  private var piles: some View {
    LazyVGrid(columns: columns, spacing: Spacing.xxl) {
      ForEach(orderedStacks) { stack in
        pile(stack)
      }
    }
  }

  private var orderedStacks: [Stack] {
    photoStacks.stacksByMoment[moment.id, default: []].unsortedFirst { stack in
      if let heldStack, heldStack.id == stack.id {
        return heldStack.isSorted
      }
      return stack.isSorted(picks: picks.pick(of:))
    }
  }

  private func pile(_ stack: Stack) -> some View {
    let isHidden = (openStack?.id == stack.id && isOpenPileHidden) || movingStack == stack.id
    return Button {
      show(stack)
    } label: {
      StackPile(stack: stack)
        .onGeometryChange(for: CGRect.self, of: Self.photosFrame) { pileFrames[stack.id] = $0 }
    }
    .buttonStyle(.plain)
    .opacity(isHidden ? 0 : 1)
    .scaleEffect(movingStack == stack.id ? 0.9 : 1)
    .accessibilityHint("Shows every shot")
  }

  /// Just the photos: they're the top of the pile, 3:4 like the shots.
  private static func photosFrame(_ proxy: GeometryProxy) -> CGRect {
    let frame = proxy.frame(in: .global)
    return CGRect(x: frame.minX, y: frame.minY, width: frame.width, height: frame.width / StackPile.photoAspectRatio)
  }

  /// A stack that moves down once sorted fades out before the grid moves it, so it doesn't fly
  /// across the others. One that stays in place just loses its dot.
  private func close(_ stack: Stack, isDone: Bool) {
    show(nil)
    if isDone {
      picks.finishSorting(stack)
    }
    let placeBefore = orderedStacks.firstIndex { $0.id == stack.id }
    let isSorted = stack.isSorted(picks: picks.pick(of:))
    let placeAfter = photoStacks.stacksByMoment[moment.id, default: []]
      .unsortedFirst { $0.id == stack.id ? isSorted : $0.isSorted(picks: picks.pick(of:)) }
      .firstIndex { $0.id == stack.id }
    guard placeBefore != placeAfter else {
      heldStack = nil
      return
    }
    withAnimation(.easeOut(duration: 0.15)) { movingStack = stack.id }
    withAnimation(.smooth.delay(0.15)) {
      heldStack = nil
    } completion: {
      withAnimation(.easeIn(duration: 0.2)) { movingStack = nil }
    }
  }

  private func show(_ stack: Stack?) {
    if let stack {
      heldStack = (stack.id, stack.isSorted(picks: picks.pick(of:)))
    }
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
  .environment(Albums(context: .preview))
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
  .environment(Albums(context: .preview))
}
