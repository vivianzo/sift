import SwiftUI

/// An opened stack: its shots scatter out of the pile into a grid over the dimmed moment, and
/// gather back into the pile when closed.
struct OpenStackView: View {
  let stack: Stack
  /// In screen coordinates.
  let pileFrame: CGRect
  @Binding var isPileHidden: Bool
  let close: () -> Void

  @State private var isOpen = false
  @State private var slotFrames: [PhotoMeta.ID: CGRect] = [:]
  /// Seconds into the scatter and the gather. Each runs once, linearly, and every shot reads its
  /// own position from it.
  @State private var scatterTime: Double = 0
  @State private var gatherTime: Double = 0

  private let columns = Array(repeating: GridItem(.flexible(), spacing: Spacing.lg, alignment: .top), count: 2)
  private let thumbnailSide: CGFloat = 240
  private let pileTilts: [Angle] = [.degrees(-5), .degrees(4)]

  var body: some View {
    ZStack {
      Color.dimmed
        .opacity(isOpen ? 1 : 0)
        .ignoresSafeArea()
      VStack(spacing: Spacing.lg) {
        header
        ScrollView {
          LazyVGrid(columns: columns, spacing: Spacing.xxl) {
            ForEach(Array(stack.photosBestFirst.enumerated()), id: \.element.id) { index, photo in
              shot(photo, index: index)
            }
          }
          .padding(.horizontal, Spacing.xl)
          .padding(.bottom, Spacing.xxl)
        }
        .scrollDisabled(!isOpen)
        // Shots fly in from the pile, which can sit outside the scroll area.
        .scrollClipDisabled(!isOpen)
      }
    }
    // Starts once the shots are measured, so they're drawn exactly over the pile before it hides.
    .onChange(of: slotFrames.isEmpty) { scatter() }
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
    let duration = Scatter.totalDuration(shotCount: stack.photosOldestFirst.count)
    isPileHidden = true
    withAnimation(.smooth) { isOpen = true }
    withAnimation(.linear(duration: duration)) { scatterTime = duration }
  }

  private func gather() {
    let duration = Gather.totalDuration(shotCount: stack.photosOldestFirst.count)
    withAnimation(.smooth) { isOpen = false }
    withAnimation(.linear(duration: duration)) {
      gatherTime = duration
    } completion: {
      isPileHidden = false
      close()
    }
  }

  /// A place in the grid, with its photo drawn on the pile until the stack opens.
  private func shot(_ photo: PhotoMeta, index: Int) -> some View {
    VStack(alignment: .leading, spacing: Spacing.sm) {
      Color.clear
        .aspectRatio(StackPile.photoAspectRatio, contentMode: .fit)
        .onGeometryChange(for: CGRect.self) {
          $0.frame(in: .global)
        } action: {
          slotFrames[photo.id] = $0
        }
        .overlay {
          framedPhoto(photo)
            .overlay(alignment: .topLeading) {
              if isBestGuess(photo) {
                BestGuessBadge()
                  .padding(Spacing.xs)
                  .opacity(isOpen ? 1 : 0)
              }
            }
            .modifier(
              FlyFromPile(
                scatterTime: scatterTime, gatherTime: gatherTime, index: index,
                shotCount: stack.photosOldestFirst.count, placement: placementOnPile(photo)))
        }
      if isBestGuess(photo), let bestGuess = stack.bestGuess {
        reasons(of: bestGuess)
      }
    }
    // The pile's cover is drawn on top while the shots are on the pile.
    .zIndex(Double(pileIndex(of: photo).map { $0 + 1 } ?? 0))
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(isBestGuess(photo) ? "Best guess, \(stack.bestGuess?.reasonsText ?? "")" : "Shot")
  }

  private func reasons(of bestGuess: BestGuess) -> some View {
    Text(bestGuess.reasonsText)
      .font(.mono)
      .foregroundStyle(.paper)
      .opacity(isOpen ? 1 : 0)
  }

  /// A stack of one has nothing to choose between, so its only photo isn't marked.
  private func isBestGuess(_ photo: PhotoMeta) -> Bool {
    stack.photosOldestFirst.count > 1 && stack.bestGuess?.photo.id == photo.id
  }

  private func pileIndex(of photo: PhotoMeta) -> Int? {
    stack.pilePhotos.firstIndex { $0.id == photo.id }
  }

  /// Where a shot sits on the pile, relative to its place in the grid. Shots that aren't drawn
  /// in the pile lie flat under it. Nil until the shot's place is measured.
  private func placementOnPile(_ photo: PhotoMeta) -> PilePlacement? {
    guard let slot = slotFrames[photo.id], slot.width > 0 else { return nil }
    let tilt = pileIndex(of: photo).map { $0 < stack.pilePhotos.count - 1 ? pileTilts[$0] : .zero } ?? .zero
    return PilePlacement(
      offset: CGSize(width: pileFrame.midX - slot.midX, height: pileFrame.midY - slot.midY),
      scale: pileFrame.width / slot.width, tilt: tilt)
  }

  private func framedPhoto(_ photo: PhotoMeta) -> some View {
    PhotoThumbnail(id: photo.id, side: thumbnailSide)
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
    stack: Stack.previewConcert[0], pileFrame: CGRect(x: 20, y: 400, width: 170, height: 227),
    isPileHidden: .constant(false), close: {}
  )
  .environment(PhotoLibrary())
}
