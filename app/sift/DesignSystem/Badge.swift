import SwiftUI

/// A symbol, a short text, or nothing in a filled capsule, for marks and badges on photos. A
/// symbol or nothing makes a circle, and text stretches it into a pill of the same height. A
/// paper ring sets it apart when it sits on a photo's edge.
struct Badge: View {
  enum Content {
    case symbol(String)
    case text(String)
    case dot
  }

  let content: Content
  let color: Color
  let fill: Color
  let side: CGFloat
  var hasRing = false

  var body: some View {
    label
      .foregroundStyle(color)
      .frame(minWidth: side, minHeight: side)
      .background(fill, in: Capsule())
      .overlay {
        if hasRing {
          Capsule().stroke(.paper, lineWidth: 2)
        }
      }
  }

  @ViewBuilder private var label: some View {
    switch content {
    case .symbol(let name):
      Image(systemName: name).font(.label)
    case .text(let text):
      Text(text).font(.mono).padding(.horizontal, Spacing.xs)
    case .dot:
      Color.clear.frame(width: 0, height: 0)
    }
  }
}

#Preview {
  HStack(spacing: Spacing.lg) {
    Badge(content: .symbol("heart.fill"), color: .paper, fill: .highlight, side: 32)
    Badge(content: .symbol("trash.fill"), color: .muted, fill: .paper, side: 32)
    Badge(content: .text("×7"), color: .canvas, fill: .ink, side: 24, hasRing: true)
    Badge(content: .symbol("checkmark"), color: .paper, fill: .highlight, side: 24, hasRing: true)
    Badge(content: .dot, color: .paper, fill: .highlight, side: 14, hasRing: true)
  }
  .padding(Spacing.xl)
  .background(.dimmed)
}
