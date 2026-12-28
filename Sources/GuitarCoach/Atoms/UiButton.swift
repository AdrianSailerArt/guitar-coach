import SwiftUI

struct UiButton: View {
    enum Kind { case primary, secondary }

    let title: String
    let icon: String
    var kind = Kind.secondary
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.label)
                .foregroundStyle(kind == .primary ? Color.onAccent : .fg)
                .padding(.horizontal, 14)
                .frame(minHeight: 34)
                .background(kind == .primary ? Color.accent : .surface, in: .rect(cornerRadius: 8))
                .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(kind == .primary ? Color.accent : .line) }
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
