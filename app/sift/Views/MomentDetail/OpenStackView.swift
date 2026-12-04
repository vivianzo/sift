import SwiftUI

/// An opened stack: every shot, laid out like the piles on the moment screen, over a dimmed
/// moment. The best guess comes first, then the rest oldest first. The shots fly out of their pile when it opens and back into it when it closes.
struct OpenStackView: View {
  let stack: Stack
  /// Where the pile's photos are drawn, in screen coordinates.
  let pileFrame: CGRect
  let close: () -> Void

  @State private var isOpen = false
  @State private var slotFrames: [PhotoMeta.ID: CGRect] = [:]

  private let columns = Array(repeating: GridItem(.flexible(), spacing: Spacing.lg, alignment: .top), count: 2)
  /// The longest side a shot is shown at, in points. Used to request thumbnails.
  private let thumbnailSide: CGFloat = 240
  /// Tilts for the photos under the pile's cover, matching `StackPile`.
  private let tilts: [Angle] = [.degrees(-5), .degrees(4)]
  /// How long each shot waits after the one before it.
  private let stagger = 0.03
  private let closeDuration = 0.35

  var body: some View {
    ZStack {
      Color.dimmed
        .opacity(isOpen ? 1 : 0)
        .ignoresSafeArea()
      VStack(spacing: Spacing.lg) {
        header
        ScrollView {
          LazyVGrid(columns: columns, spacing: Spacing.xxl) {
            ForEach(Array(shots.enumerated()), id: \.element.id) { index, photo in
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
    .task {
      // Wait a frame so every shot has measured its place and starts out on the pile.
      try? await Task.sleep(for: .milliseconds(20))
      withAnimation(.spring(duration: 0.5, bounce: 0.2)) { isOpen = true }
    }
  }

  private var shots: [PhotoMeta] {
    guard let best = stack.bestGuess?.photo else { return stack.photosOldestFirst }
    return [best] + stack.photosOldestFirst.filter { $0.id != best.id }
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
      Button("Close", systemImage: "xmark") {
        withAnimation(.smooth(duration: closeDuration)) { isOpen = false }
        Task {
          // Every shot has its own delay, so wait for the last one to land on the pile.
          let lastLanding = closeDuration + stagger * Double(shots.count - 1) + 0.05
          try? await Task.sleep(for: .seconds(lastLanding))
          close()
        }
      }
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

  /// A place in the grid, with its photo drawn on the pile until the stack opens.
  private func shot(_ photo: PhotoMeta, index: Int) -> some View {
    let isBestGuess = stack.photosOldestFirst.count > 1 && stack.bestGuess?.photo.id == photo.id
    let reasons = stack.bestGuess?.reasons.map(\.rawValue).joined(separator: " · ") ?? ""
    let pileIndex = stack.pilePhotos.firstIndex { $0.id == photo.id }
    return VStack(alignment: .leading, spacing: Spacing.sm) {
      Color.clear
        .aspectRatio(3 / 4, contentMode: .fit)
        .onGeometryChange(for: CGRect.self) {
          $0.frame(in: .global)
        } action: {
          slotFrames[photo.id] = $0
        }
        .overlay {
          framedPhoto(photo)
            .overlay(alignment: .topLeading) {
              if isBestGuess { bestGuessBadge.opacity(isOpen ? 1 : 0) }
            }
            .modifier(onPile(photo, pileIndex: pileIndex))
        }
      if isBestGuess {
        Text(reasons)
          .font(.mono)
          .foregroundStyle(.paper)
          .opacity(isOpen ? 1 : 0)
      }
    }
    // The pile's cover is drawn on top while the shots are on the pile.
    .zIndex(Double(pileIndex.map { $0 + 1 } ?? 0))
    // Shots leave the pile first to last and come back last to first.
    .animation(
      isOpen
        ? .spring(duration: 0.5, bounce: 0.2).delay(Double(index) * stagger)
        : .smooth(duration: closeDuration).delay(Double(shots.count - 1 - index) * stagger),
      value: isOpen
    )
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(isBestGuess ? "Best guess, \(reasons)" : "Shot")
  }

  /// Moves a shot from its place in the grid onto the pile while the stack is closed. Shots that
  /// aren't drawn in the pile sit flat under it.
  private func onPile(_ photo: PhotoMeta, pileIndex: Int?) -> OnPile {
    guard !isOpen else { return OnPile() }
    guard let slot = slotFrames[photo.id], slot.width > 0 else { return OnPile(opacity: 0) }
    let tilt = pileIndex.map { $0 < stack.pilePhotos.count - 1 ? tilts[$0] : .zero } ?? .zero
    return OnPile(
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

  private var bestGuessBadge: some View {
    Label("Best guess", systemImage: "star.fill")
      .font(.mono)
      .foregroundStyle(.paper)
      .padding(.horizontal, Spacing.xs)
      .padding(.vertical, Spacing.xxs)
      .background(.highlight, in: RoundedRectangle(cornerRadius: Radius.small))
      .padding(Spacing.xs)
  }
}

private struct OnPile: ViewModifier {
  var offset: CGSize = .zero
  var scale: CGFloat = 1
  var tilt: Angle = .zero
  var opacity: Double = 1

  func body(content: Content) -> some View {
    content
      .scaleEffect(scale)
      .rotationEffect(tilt)
      .offset(offset)
      .opacity(opacity)
  }
}

#Preview {
  // Previews have no photo library, so thumbnails show their placeholder.
  OpenStackView(stack: Stack.previewConcert[0], pileFrame: CGRect(x: 20, y: 400, width: 170, height: 227), close: {})
    .environment(PhotoLibrary())
}
