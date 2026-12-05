import SwiftUI

struct BestGuessBadge: View {
  var body: some View {
    Label("Best guess", systemImage: "star.fill")
      .font(.mono)
      .foregroundStyle(.paper)
      .padding(.horizontal, Spacing.xs)
      .padding(.vertical, Spacing.xxs)
      .background(.highlight, in: RoundedRectangle(cornerRadius: Radius.small))
  }
}

#Preview {
  BestGuessBadge()
    .padding(Spacing.xl)
    .background(.dimmed)
}
