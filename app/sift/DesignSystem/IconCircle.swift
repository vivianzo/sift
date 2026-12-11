import SwiftUI

/// An SF Symbol in a filled circle, for marks and badges on photos. A paper ring sets it apart
/// when it sits on a photo's edge.
struct IconCircle: View {
  let systemImage: String
  let color: Color
  let fill: Color
  let side: CGFloat
  var hasRing = false

  var body: some View {
    Image(systemName: systemImage)
      .font(.label)
      .foregroundStyle(color)
      .frame(width: side, height: side)
      .background(fill, in: Circle())
      .overlay {
        if hasRing {
          Circle().stroke(.paper, lineWidth: 2)
        }
      }
  }
}

#Preview {
  HStack(spacing: Spacing.lg) {
    IconCircle(systemImage: "heart.fill", color: .paper, fill: .highlight, side: 32)
    IconCircle(systemImage: "trash.fill", color: .muted, fill: .paper, side: 32)
    IconCircle(systemImage: "checkmark", color: .paper, fill: .highlight, side: 24, hasRing: true)
  }
  .padding(Spacing.xl)
  .background(.dimmed)
}
