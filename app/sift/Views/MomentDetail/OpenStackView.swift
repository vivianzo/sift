import SwiftUI

/// An opened stack: its shots scatter out of the pile into a grid over the dimmed moment, and
/// gather back into the pile when closed. Each shot can be marked like, keep, or delete, and
/// shots already saved to the moment's album say so.
struct OpenStackView: View {
  let stack: Stack
  let albumPhotoIDs: Set<PhotoMeta.ID>
  /// In screen coordinates.
  let pileFrame: CGRect
  @Binding var isPileHidden: Bool
  let close: () -> Void

  @Environment(Picks.self) private var picks

  @State private var isOpen = false
  @State private var hasScattered = false
  /// Set once the shots are back on the pile. The real pile shows from then on, and the shots
  /// would otherwise linger over it while the cover goes away.
  @State private var hasGathered = false
  @State private var slotFrames: [PhotoMeta.ID: CGRect] = [:]
  @State private var loadedPhotos: Set<PhotoMeta.ID> = []
  /// Seconds into the scatter and the gather. Each runs once, linearly, and every shot reads its
  /// own position from it.
  @State private var scatterTime: Double = 0
  @State private var gatherTime: Double = 0
  @State private var scrollHeight: CGFloat = 0

  private let columns = Array(repeating: GridItem(.flexible(), spacing: Spacing.lg, alignment: .top), count: 2)
  private let thumbnailSide: CGFloat = 240

  var body: some View {
    ZStack {
      // Tapping the gray around the shots closes the stack, like the X. It's on the layers behind
      // the shots, since a tap gesture above them would also fire for their buttons.
      Color.dimmed
        .opacity(isOpen ? 1 : 0)
        .ignoresSafeArea()
        .onTapGesture(perform: gather)
      VStack(spacing: Spacing.lg) {
        header
        shotGrid
      }
      .opacity(hasGathered ? 0 : 1)
    }
    // Like closing, the pile only goes once what replaces it is fully drawn.
    .onChange(of: isReadyToScatter) { scatter() }
  }

  private var shotGrid: some View {
    ScrollView {
      LazyVGrid(columns: columns, spacing: Spacing.xxl) {
        // Top of the pile first, so the cover leads.
        ForEach(Array(stack.pilePhotos.reversed().enumerated()), id: \.element.id) { depth, photo in
          shot(photo, depth: depth)
        }
      }
      .padding(.horizontal, Spacing.xl)
      .padding(.bottom, Spacing.xxl)
      // The scroll view keeps taps on its empty space from the gray, so the space between and
      // under the shots closes it here.
      .frame(minHeight: scrollHeight, alignment: .top)
      .background {
        Color.clear
          .contentShape(Rectangle())
          .onTapGesture(perform: gather)
      }
    }
    .onGeometryChange(for: CGFloat.self) {
      $0.size.height
    } action: {
      scrollHeight = $0
    }
    .scrollDisabled(!isOpen)
    // Shots fly in from the pile, which can sit outside the scroll area.
    .scrollClipDisabled(!isOpen)
  }

  /// Every shot on screen has its place measured and its image loaded, so the shots cover the
  /// pile exactly.
  private var isReadyToScatter: Bool {
    !slotFrames.isEmpty && slotFrames.keys.allSatisfy(loadedPhotos.contains)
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
      Button("Close", systemImage: "xmark", action: gather)
        .labelStyle(.iconOnly)
        .font(.bodyEmphasis)
        .foregroundStyle(.ink)
        .frame(width: 36, height: 36)
        .background(.paper, in: Circle())
    }
    .padding(.horizontal, Spacing.xl)
    .padding(.vertical, Spacing.sm)
    .opacity(isOpen ? 1 : 0)
  }

  private func scatter() {
    guard isReadyToScatter, !hasScattered else { return }
    hasScattered = true
    let duration = Scatter.totalDuration(shotCount: stack.photosOldestFirst.count)
    isPileHidden = true
    withAnimation(.smooth) { isOpen = true }
    withAnimation(.linear(duration: duration)) { scatterTime = duration }
  }

  private func gather() {
    guard isOpen else { return }
    let duration = Gather.totalDuration(shotCount: stack.photosOldestFirst.count)
    withAnimation(.smooth) { isOpen = false }
    withAnimation(.linear(duration: duration)) {
      gatherTime = duration
    } completion: {
      hasGathered = true
      isPileHidden = false
      close()
    }
  }

  /// A place in the grid, with its photo drawn on the pile until the stack opens.
  private func shot(_ photo: PhotoMeta, depth: Int) -> some View {
    let mark = picks.mark(of: photo, in: stack)
    return Color.clear
      .aspectRatio(StackPile.photoAspectRatio, contentMode: .fit)
      .onGeometryChange(for: CGRect.self) {
        $0.frame(in: .global)
      } action: {
        slotFrames[photo.id] = $0
      }
      .overlay {
        // Everything is on the photo, so it all flies to and from the pile with it.
        framedPhoto(photo)
          // A wash rather than opacity, so the moment behind doesn't show through.
          .overlay {
            RoundedRectangle(cornerRadius: Radius.small)
              .fill(.paper.opacity(isOpen && mark == .delete ? 0.55 : 0))
          }
          .accessibilityElement(children: .ignore)
          .accessibilityLabel(stack.isBestGuess(photo) ? "Best guess, \(stack.bestGuess?.reasonsText ?? "")" : "Shot")
          .accessibilityValue(accessibilityValue(of: mark, isInAlbum: albumPhotoIDs.contains(photo.id)))
          .overlay(alignment: .topLeading) { bestGuessLabel(for: photo) }
          .overlay(alignment: .topTrailing) {
            if albumPhotoIDs.contains(photo.id) {
              Badge(content: .text("In album"), color: .ink, fill: .paper, side: 20)
                .padding(Spacing.xs)
                .opacity(isOpen ? 1 : 0)
                .accessibilityHidden(true)
            }
          }
          .overlay(alignment: .bottom) {
            HStack {
              markButton(.like, of: photo, current: mark)
              Spacer()
              markButton(.delete, of: photo, current: mark)
            }
            .padding(Spacing.xxs)
            .opacity(isOpen ? 1 : 0)
            .allowsHitTesting(isOpen)
          }
          .modifier(
            FlyFromPile(
              scatterTime: scatterTime, gatherTime: gatherTime, index: depth,
              shotCount: stack.photosOldestFirst.count, placement: placementOnPile(photo, depth: depth)))
      }
      // Keeps the pile's order while the shots are on it.
      .zIndex(Double(-depth))
  }

  /// The best guess badge, with its reasons under it.
  @ViewBuilder private func bestGuessLabel(for photo: PhotoMeta) -> some View {
    if stack.isBestGuess(photo), let bestGuess = stack.bestGuess {
      VStack(alignment: .leading, spacing: Spacing.xxs) {
        BestGuessBadge()
        reasons(of: bestGuess)
      }
      .padding(Spacing.xs)
      .opacity(isOpen ? 1 : 0)
      // Read as part of the photo's label.
      .accessibilityHidden(true)
    }
  }

  private func markButton(_ kind: MarkButton.Kind, of photo: PhotoMeta, current: Mark) -> some View {
    let isOn = current == kind.mark
    return MarkButton(kind: kind, isOn: isOn) {
      withAnimation(.snappy) { picks.setMark(isOn ? .keep : kind.mark, of: photo) }
    }
  }

  private func accessibilityValue(of mark: Mark, isInAlbum: Bool) -> String {
    let value =
      switch mark {
      case .like: "Liked"
      case .keep: ""
      case .delete: "Marked delete"
      }
    return isInAlbum ? [value, "In album"].filter { !$0.isEmpty }.joined(separator: ", ") : value
  }

  private func reasons(of bestGuess: BestGuess) -> some View {
    Text(bestGuess.reasonsText)
      .font(.mono)
      .foregroundStyle(.ink)
      .padding(.horizontal, Spacing.xs)
      .padding(.vertical, Spacing.xxs)
      .background(.paper, in: RoundedRectangle(cornerRadius: Radius.small))
  }

  /// Where a shot sits on the pile, relative to its place in the grid. `depth` counts down from
  /// the cover, and shots below the top three lie flat. Nil, which hides the shot, until its place
  /// is measured and its image has loaded.
  private func placementOnPile(_ photo: PhotoMeta, depth: Int) -> PilePlacement? {
    guard let slot = slotFrames[photo.id], slot.width > 0, isOpen || loadedPhotos.contains(photo.id)
    else { return nil }
    let tilts = StackPile.tiltsUnderCover
    let tilt = depth >= 1 && depth <= tilts.count ? tilts[depth - 1] : .zero
    return PilePlacement(
      offset: CGSize(width: pileFrame.midX - slot.midX, height: pileFrame.midY - slot.midY),
      scale: pileFrame.width / slot.width, tilt: tilt)
  }

  private func framedPhoto(_ photo: PhotoMeta) -> some View {
    PhotoThumbnail(id: photo.id, side: thumbnailSide) { loadedPhotos.insert(photo.id) }
      .clipShape(RoundedRectangle(cornerRadius: Radius.small))
      .padding(Spacing.xxs)
      .background(.paper, in: RoundedRectangle(cornerRadius: Radius.small))
      .overlay(RoundedRectangle(cornerRadius: Radius.small).stroke(.hairline))
  }
}

private struct PilePlacement {
  let offset: CGSize
  let scale: CGFloat
  let tilt: Angle
}

/// Shots leave the pile one after another with a little bounce.
private enum Scatter {
  static let spring = Spring(duration: 0.5, bounce: 0.15)
  static let delayBetweenShots = 0.03

  static func totalDuration(shotCount: Int) -> Double {
    spring.settlingDuration + delayBetweenShots * Double(shotCount - 1)
  }

  /// 0 on the pile, 1 in the grid.
  static func progress(at time: Double, index: Int) -> Double {
    let ownTime = max(0, time - delayBetweenShots * Double(index))
    return ownTime >= spring.settlingDuration ? 1 : spring.value(target: 1.0, time: ownTime)
  }
}

/// Shots come back last to first and speed up into the pile.
private enum Gather {
  static let duration = 0.35
  static let delayBetweenShots = 0.03

  static func totalDuration(shotCount: Int) -> Double {
    duration + delayBetweenShots * Double(shotCount - 1)
  }

  /// 0 in the grid, 1 on the pile.
  static func progress(at time: Double, index: Int, shotCount: Int) -> Double {
    let ownTime = max(0, time - delayBetweenShots * Double(shotCount - 1 - index))
    return UnitCurve.easeIn.value(at: min(1, ownTime / duration))
  }
}

/// Draws a shot between the pile and its place in the grid, from how far the scatter and gather
/// have run.
private struct FlyFromPile: ViewModifier, Animatable {
  var scatterTime: Double
  var gatherTime: Double
  let index: Int
  let shotCount: Int
  let placement: PilePlacement?

  var animatableData: AnimatablePair<Double, Double> {
    get { AnimatablePair(scatterTime, gatherTime) }
    set {
      scatterTime = newValue.first
      gatherTime = newValue.second
    }
  }

  func body(content: Content) -> some View {
    let spread =
      Scatter.progress(at: scatterTime, index: index)
      * (1 - Gather.progress(at: gatherTime, index: index, shotCount: shotCount))
    let onPile = 1 - spread
    let placement = placement ?? PilePlacement(offset: .zero, scale: 1, tilt: .zero)
    return
      content
      .scaleEffect(1 + (placement.scale - 1) * onPile)
      .rotationEffect(.degrees(placement.tilt.degrees * onPile))
      .offset(x: placement.offset.width * onPile, y: placement.offset.height * onPile)
      .opacity(self.placement == nil ? 0 : 1)
  }
}

#Preview {
  // Previews have no photo library, so thumbnails show their placeholder.
  OpenStackView(
    stack: Stack.previewConcert[0], albumPhotoIDs: [Stack.previewConcert[0].photosOldestFirst[0].id],
    pileFrame: CGRect(x: 20, y: 400, width: 170, height: 227),
    isPileHidden: .constant(false), close: {}
  )
  .environment(PhotoLibrary())
  .environment(Picks(context: .preview))
}
