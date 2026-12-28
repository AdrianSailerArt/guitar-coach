import SwiftUI

struct UiButton: View {
    /// quiet: nur Text und Symbol, für alles, was beim Spielen nicht ablenken soll.
    enum Kind { case primary, secondary, quiet }

    let title: String
    let icon: String
    var kind = Kind.secondary
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.label)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .foregroundStyle(kind == .primary ? Color.onAccent : kind == .quiet && !isHovered ? .fgMuted : .fg)
                .padding(.horizontal, kind == .quiet ? 10 : 18)
                .frame(minHeight: 38)
                .background(background, in: .capsule)
                .overlay { if kind == .secondary { Capsule().strokeBorder(Color.line) } }
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }

    private var background: Color {
        switch kind {
        case .primary: .accent
        case .secondary: .surface
        case .quiet: isHovered ? .surface : .bg
        }
    }
}
