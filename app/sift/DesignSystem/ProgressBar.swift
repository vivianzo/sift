import SwiftUI

/// A thin rose bar with a label and "61 of 106" above it, for work that counts up.
struct ProgressBar: View {
  let label: String
  let done: Int
  let total: Int

  var body: some View {
    VStack(alignment: .leading, spacing: Spacing.xs) {
      HStack {
        Text(label)
        Spacer()
        Text("\(done) of \(total)")
      }
      .font(.note)
      .foregroundStyle(.muted)
      ProgressView(value: Double(done), total: Double(max(total, 1)))
        .tint(.highlight)
    }
    .accessibilityElement(children: .combine)
  }
}

#Preview {
  VStack(spacing: Spacing.xl) {
    ProgressBar(label: "Finding similar shots", done: 61, total: 106)
    ProgressBar(label: "Stacks sorted", done: 20, total: 20)
  }
  .padding(Spacing.xl)
  .background(.canvas)
}
