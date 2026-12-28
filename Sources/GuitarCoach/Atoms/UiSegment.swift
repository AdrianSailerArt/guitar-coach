import SwiftUI

/// Umschalter mit zwei oder mehr festen Möglichkeiten.
struct UiSegment<Value: Hashable>: View {
    let label: String
    let options: [(value: Value, title: String)]
    @Binding var selection: Value

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.value) { option in
                let isSelected = option.value == selection
                Button { selection = option.value } label: {
                    Text(option.title)
                        .font(.label)
                        .foregroundStyle(isSelected ? Color.onAccent : .fgMuted)
                        .padding(.horizontal, 18)
                        .frame(minHeight: 30)
                        .background(isSelected ? Color.accent : .surface, in: .capsule)
                        .contentShape(.capsule)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(3)
        .background(Color.surface, in: .capsule)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label)
    }
}
