import GuitarCore
import SwiftUI

struct UiSearchField: View {
    let label: String
    @Binding var text: String
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(Color.fgMuted).accessibilityHidden(true)
            TextField(label, text: $text, prompt: Text(""))
                .textFieldStyle(.plain)
                .foregroundStyle(Color.fg)
                .focused($isFocused)
                // Eigener Hinweistext, der von macOS ist auf Schwarz zu dunkel.
                .overlay(alignment: .leading) {
                    if text.isEmpty { Text(label).foregroundStyle(Color.fgMuted).allowsHitTesting(false).accessibilityHidden(true) }
                }
            if !text.isEmpty {
                Button { text = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(Color.fgMuted).frame(width: 24, height: 24).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tr("Suche leeren", "Clear search"))
                .help(tr("Suche leeren", "Clear search"))
            }
        }
        .font(.bodyText)
        .padding(.horizontal, 14)
        .frame(height: 38)
        .background(Color.surface, in: .capsule)
        .overlay { Capsule().strokeBorder(isFocused ? Color.accent : .line) }
    }
}
