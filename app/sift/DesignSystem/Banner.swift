import SwiftUI

/// A one-line notice on paper, with an icon and an optional bold lead-in and button.
struct Banner: View {
  let systemImage: String
  var title: String? = nil
  let message: String
  var button: (title: String, action: () -> Void)? = nil

  var body: some View {
    Card(padding: Spacing.md) {
      HStack(spacing: Spacing.md) {
        Image(systemName: systemImage)
          .foregroundStyle(.highlight)
        messageText
          .font(.note)
          .foregroundStyle(.muted)
          .frame(maxWidth: .infinity, alignment: .leading)
        if let button {
          Button(button.title, action: button.action)
            .font(.label)
        }
      }
    }
  }

  private var messageText: Text {
    guard let title else { return Text(message) }
    return Text("\(Text(title).font(.label).foregroundStyle(.ink)) \(message)")
  }
}

#Preview {
  VStack(spacing: Spacing.md) {
    Banner(systemImage: "info.circle", message: "A banner with only a message.")
    Banner(
      systemImage: "mappin.and.ellipse",
      title: "Why these are together.",
      message: "Taken over 2 hr, 52 min, all within 500 ft of each other."
    )
    Banner(
      systemImage: "photo.badge.exclamationmark",
      message: "Sift can only see the photos you selected.",
      button: ("Allow all", {})
    )
  }
  .padding(Spacing.lg)
  .background(.canvas)
}
