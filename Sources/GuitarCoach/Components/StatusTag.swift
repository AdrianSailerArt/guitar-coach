import SwiftUI

/// Zustand als kurzer farbiger Text, nach Ampel. Der Text trägt die Bedeutung, die Farbe hilft nur.
struct StatusTag: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text).font(.meta).foregroundStyle(color).lineLimit(1).fixedSize()
            .padding(.horizontal, 10)
            .frame(minHeight: 24)
            .overlay { Capsule().strokeBorder(color) }
    }
}
