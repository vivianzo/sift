import SwiftUI

/// Like, keep, or delete for one shot, as three buttons with the chosen one filled.
struct MarkPicker: View {
  let mark: Mark
  let choose: (Mark) -> Void

  var body: some View {
    HStack(spacing: Spacing.xxs) {
      ForEach(Mark.allCases, id: \.self) { option in
        let isChosen = option == mark
        Button(option.title, systemImage: option.systemImage) { choose(option) }
          .labelStyle(.iconOnly)
          .font(.label)
          .foregroundStyle(isChosen ? .paper : .muted)
          .frame(maxWidth: .infinity, minHeight: 32)
          .background(
            isChosen ? option.chosenColor : .clear, in: RoundedRectangle(cornerRadius: Radius.small)
          )
          .contentShape(Rectangle())
          .accessibilityAddTraits(isChosen ? .isSelected : [])
      }
    }
    .buttonStyle(.plain)
    .padding(Spacing.xxs)
    .background(.paper, in: RoundedRectangle(cornerRadius: Radius.medium))
  }
}

extension Mark {
  var title: String {
    switch self {
    case .like: "Like"
    case .keep: "Keep"
    case .delete: "Delete"
    }
  }

  var systemImage: String {
    switch self {
    case .like: "heart.fill"
    case .keep: "checkmark"
    case .delete: "trash"
    }
  }

  fileprivate var chosenColor: Color {
    self == .like ? .highlight : .ink
  }
}

#Preview {
  VStack(spacing: Spacing.lg) {
    ForEach(Mark.allCases, id: \.self) { mark in
      MarkPicker(mark: mark) { _ in }
    }
  }
  .frame(width: 170)
  .padding(Spacing.xl)
  .background(.dimmed)
}
