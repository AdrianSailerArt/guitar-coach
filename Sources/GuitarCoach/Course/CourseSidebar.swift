import GuitarCore
import SwiftUI

struct CourseSidebar: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        List(selection: Binding(get: { model.page }, set: { if let page = $0 { model.page = page } })) {
            Label("Stimmgerät", systemImage: "tuningfork").tag(Page.tuner)
            ForEach(Course.levels) { level in
                Section("Stufe \(level.id): \(level.title)") {
                    ForEach(level.lessons) { row($0) }
                    if let first = level.lessons.first, !model.isUnlocked(first) {
                        Button("Hier einsteigen") { model.enter(level: level) }
                            .buttonStyle(.link)
                            .accessibilityLabel("Bei Stufe \(level.id) einsteigen")
                    }
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Toggle("Linkshänder", isOn: $model.leftHanded).font(.bodyText).padding(12)
        }
    }

    private func row(_ lesson: Lesson) -> some View {
        let isDone = model.completed.contains(lesson.id)
        let isOpen = model.isUnlocked(lesson)
        return Label {
            Text(lesson.title)
        } icon: {
            Image(systemName: isDone ? "checkmark.circle.fill" : isOpen ? "circle" : "lock.fill")
                .foregroundStyle(isDone ? Color.success : isOpen ? .accent : .fgMuted)
        }
            .foregroundStyle(isOpen ? Color.fg : .fgMuted)
            .tag(Page.lesson(lesson.id))
            .selectionDisabled(!isOpen)
            .accessibilityValue(isDone ? "erledigt" : isOpen ? "offen" : "gesperrt")
    }
}
