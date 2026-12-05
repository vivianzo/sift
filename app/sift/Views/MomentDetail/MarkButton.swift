import SwiftUI

/// A round button on a shot that turns one mark on and off: a heart for like, a trash can for
/// delete. With neither on, the shot is kept.
struct MarkButton: View {
  let mark: Mark
  let isOn: Bool
  let toggle: () -> Void

  var body: some View {
    Button(mark.title, systemImage: mark.systemImage, action: toggle)
      .labelStyle(.iconOnly)
      .font(.label)
      .foregroundStyle(isOn ? .paper : .muted)
      .frame(width: 32, height: 32)
      .background(isOn ? mark.onColor : .paper, in: Circle())
      // A full-size tap target around the smaller circle.
      .frame(width: 44, height: 44)
      .contentShape(Circle())
      .buttonStyle(.plain)
      .accessibilityAddTraits(isOn ? .isSelected : [])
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
    case .delete: "trash.fill"
    }
  }

  fileprivate var onColor: Color {
    self == .like ? .highlight : .ink
  }
}

#Preview {
  HStack {
    MarkButton(mark: .like, isOn: true) {}
    MarkButton(mark: .like, isOn: false) {}
    MarkButton(mark: .delete, isOn: true) {}
    MarkButton(mark: .delete, isOn: false) {}
  }
  .padding(Spacing.xl)
  .background(.dimmed)
}
