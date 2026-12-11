import SwiftUI

/// A thin rose bar with a label and "61 of 106" above it, for work that counts up. A unit goes
/// after the count: "3 of 20 sorted".
struct ProgressBar: View {
  let label: String
  let done: Int
  let total: Int
  var unit: String?

  var body: some View {
    VStack(alignment: .leading, spacing: Spacing.xs) {
      HStack {
        Text(label)
        Spacer()
        Text(["\(done) of \(total)", unit].compactMap(\.self).joined(separator: " "))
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
    ProgressBar(label: "105 photos became 20 stacks", done: 3, total: 20, unit: "sorted")
  }
  .padding(Spacing.xl)
  .background(.canvas)
}
