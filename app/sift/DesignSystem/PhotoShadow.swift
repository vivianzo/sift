import SwiftUI

extension View {
  /// The one real shadow in the app, for photos lying on top of each other (stacks, polaroids).
  /// Everything else uses hairline borders.
  func photoShadow() -> some View {
    shadow(color: .ink.opacity(0.18), radius: Spacing.md, y: Spacing.sm)
  }
}

#Preview {
  Rectangle()
    .fill(.paper)
    .frame(width: 120, height: 160)
    .photoShadow()
    .padding(Spacing.xxxl)
    .background(.canvas)
}
