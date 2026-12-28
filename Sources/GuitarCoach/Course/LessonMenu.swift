import GuitarCore
import SwiftUI

/// Alle Stufen auf einen Blick, liegt über der ganzen App.
struct LessonMenu: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text("Lektionen").font(.headline1).foregroundStyle(Color.fg).accessibilityAddTraits(.isHeader)
                Spacer()
                Toggle("Linkshänder", isOn: $model.leftHanded).font(.bodyText).foregroundStyle(Color.fg).toggleStyle(.switch)
                    .padding(.trailing, 12)
                UiButton(title: "Stimmgerät", icon: "tuningfork") { model.open(.tuner) }
                UiButton(title: "Schließen", icon: "xmark") { model.isMenuOpen = false }.keyboardShortcut(.cancelAction)
            }
            // Oben, damit die Meldung auch im kleinen Fenster sofort zu sehen ist.
            if let message = model.importError { Notice(tone: .danger, text: message, font: .bodyText) }
            ScrollView {
                VStack(spacing: 16) {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16, alignment: .top), count: 3), spacing: 16) {
                        ForEach(Course.levels) { LevelCard(level: $0) }
                    }
                    HStack(alignment: .top, spacing: 16) {
                        LevelCard(level: Course.songs, label: "S", columns: 2)
                        ImportedSongsCard()
                    }
                    HStack(alignment: .top, spacing: 16) {
                        LevelCard(level: Course.rock, label: "R", columns: 2)
                        LevelCard(level: Course.metal, label: "M", columns: 2)
                    }
                }
            }
        }
        .padding(EdgeInsets(top: 44, leading: 36, bottom: 24, trailing: 36))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.bg)
        .accessibilityAddTraits(.isModal)
    }
}

/// Rahmen jeder Karte im Menü: Ring, Titel, Aktion, Inhalt.
struct MenuCard<Action: View, Content: View>: View {
    let title: String
    let ring: ProgressRing?
    var minHeight: CGFloat?
    @ViewBuilder let action: Action
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 14) {
                ring
                Text(title).font(.heading).foregroundStyle(Color.fg).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                action
            }
            .frame(minHeight: 46)
            content
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .topLeading)
        .background(Color.surface, in: .rect(cornerRadius: 18))
    }
}

private struct LevelCard: View {
    @Environment(AppModel.self) private var model
    let level: Level
    var label: String?
    var columns = 1

    var body: some View {
        let done = level.lessons.filter { model.completed.contains($0.id) }.count
        MenuCard(title: level.title, ring: ProgressRing(value: done, total: level.lessons.count, label: label ?? "\(level.id)"),
                 minHeight: columns == 1 ? 242 : nil) {
            if let first = level.lessons.first, !model.isUnlocked(first) {
                UiButton(title: "Einsteigen", icon: "arrow.right", kind: .quiet) { model.enter(level: level) }
                    .accessibilityLabel("Bei Stufe \(level.id) einsteigen")
            }
        } content: {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: columns), spacing: 2) {
                ForEach(level.lessons) { LessonRow(lesson: $0) }
            }
        }
    }
}

struct LessonRow: View {
    @Environment(AppModel.self) private var model
    @State private var isHovered = false
    let lesson: Lesson

    var body: some View {
        let isDone = model.completed.contains(lesson.id)
        let isOpen = model.isUnlocked(lesson)
        let isCurrent = model.page == .lesson(lesson.id)
        Button { model.open(.lesson(lesson.id)) } label: {
            HStack(spacing: 10) {
                Image(systemName: isDone ? "checkmark.circle.fill" : isOpen ? "circle" : "lock.fill")
                    .foregroundStyle(isCurrent ? Color.onAccent : isDone ? .success : .fgMuted)
                    .frame(width: 18)
                Text(lesson.title).lineLimit(1).font(.bodyText).foregroundStyle(isCurrent ? Color.onAccent : isOpen ? .fg : .fgMuted)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .frame(height: 30)
            .background(isCurrent ? Color.accent : isHovered && isOpen ? .line : .surface, in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .disabled(!isOpen)
        .onHover { isHovered = $0 }
        .accessibilityValue(isDone ? "erledigt" : isOpen ? "offen" : "gesperrt")
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }
}
