import SwiftUI

/// A round button on a shot that turns like or delete on and off. With neither on, the shot is
/// kept.
struct MarkButton: View {
  enum Kind {
    case like
    case delete

    var mark: Mark {
      switch self {
      case .like: .like
      case .delete: .delete
      }
    }

    /// Not shown: VoiceOver reads it for the icon.
    var title: String {
      switch self {
      case .like: "Like"
      case .delete: "Delete"
      }
    }

    var systemImage: String {
      switch self {
      case .like: "heart.fill"
      case .delete: "trash.fill"
      }
    }

    var onColor: Color {
      switch self {
      case .like: .highlight
      case .delete: .ink
      }
    }
  }

  let kind: Kind
  let isOn: Bool
  let toggle: () -> Void

  private let circleSide: CGFloat = 32
  /// Apple's minimum tap target.
  private let tapTargetSide: CGFloat = 44

  var body: some View {
    Button(kind.title, systemImage: kind.systemImage, action: toggle)
      .labelStyle(.iconOnly)
      .font(.label)
      .foregroundStyle(isOn ? .paper : .muted)
      .frame(width: circleSide, height: circleSide)
      .background(isOn ? kind.onColor : .paper, in: Circle())
      .frame(width: tapTargetSide, height: tapTargetSide)
      .contentShape(Circle())
      .buttonStyle(.plain)
      .accessibilityAddTraits(isOn ? .isSelected : [])
  }
}

#Preview {
  HStack {
    MarkButton(kind: .like, isOn: true) {}
    MarkButton(kind: .like, isOn: false) {}
    MarkButton(kind: .delete, isOn: true) {}
    MarkButton(kind: .delete, isOn: false) {}
  }
  .padding(Spacing.xl)
  .background(.dimmed)
}
