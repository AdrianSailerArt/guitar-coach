import GuitarCore
import SwiftUI

/// Alle Kapitel mit Fortschritt, ein Klick springt in der Liste dorthin.
struct ChapterSidebar: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let groups: [ChapterGroup]
    /// Kapitel, die nach Suche und Filter noch etwas zeigen.
    let available: Set<Int>
    @Binding var selection: Int?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(groups, id: \.title) { group in
                    Text(group.title).font(.meta).foregroundStyle(Color.fgMuted).accessibilityAddTraits(.isHeader)
                        .padding(EdgeInsets(top: group.title == groups.first?.title ? 0 : 18, leading: 12, bottom: 4, trailing: 12))
                    ForEach(group.levels) { level in
                        ChapterLink(level: level, isSelected: level.id == selection) {
                            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.25)) { selection = level.id }
                        }
                        .disabled(!available.contains(level.id))
                    }
                }
            }
            .padding(.bottom, 24)
        }
    }
}

private struct ChapterLink: View {
    @Environment(AppModel.self) private var model
    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovered = false
    let level: Level
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        let done = model.completedCount(in: level)
        let isComplete = done == level.lessons.count && done > 0
        let isActive = isSelected && isEnabled
        Button(action: action) {
            HStack(spacing: 8) {
                Text(level.heading).font(.bodyText).monospacedDigit().lineLimit(1)
                    .foregroundStyle(isActive ? Color.onAccent : isEnabled ? .fg : .fgMuted)
                Spacer(minLength: 0)
                if isComplete { Image(systemName: "checkmark").font(.meta) }
                Text("\(done)/\(level.lessons.count)").font(.meta).monospacedDigit()
            }
            .foregroundStyle(isActive ? Color.onAccent : isComplete ? .success : .fgMuted)
            .padding(.horizontal, 12)
            .frame(height: 36)
            .background(isActive ? Color.accent : isHovered && isEnabled ? .surface : .bg, in: .rect(cornerRadius: 10))
            .contentShape(.rect)
        }
        .buttonStyle(.steady)
        .onHover { isHovered = $0 }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(level.heading)
        .accessibilityValue(tr("\(done) von \(level.lessons.count) erledigt", "\(done) of \(level.lessons.count) done"))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

extension Level {
    /// Nur die Stufen im Kurs haben eine Nummer.
    var heading: String { Course.levels.contains { $0.id == id } ? "\(id)  \(title)" : title }
}
