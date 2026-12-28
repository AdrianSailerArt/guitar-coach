import GuitarCore
import SwiftUI

/// Ein Kapitel der Liste: Titel, Fortschritt, Aktion und die Lektionen, die zu Suche und Filter passen.
struct ChapterSection: View {
    @Environment(AppModel.self) private var model
    @State private var songToDelete: Song?
    let level: Level
    let lessons: [Lesson]

    private var isImported: Bool { level.id == Course.importedID }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            header
            if level.lessons.isEmpty {
                Text("Importiere eine Tab-Datei oder ziehe sie ins Fenster: Guitar Pro 7 und 8 (.gp) oder MusicXML.")
                    .font(.bodyText).foregroundStyle(Color.fgMuted).fixedSize(horizontal: false, vertical: true)
            }
            VStack(spacing: 0) {
                ForEach(lessons) { lesson in
                    HStack(spacing: 4) {
                        LessonRow(lesson: lesson)
                        if isImported, let song = lesson.song { deleteButton(song) }
                    }
                    .overlay(alignment: .top) { Color.line.frame(height: 1) }
                }
            }
        }
        .confirmationDialog("„\(songToDelete?.title ?? "")“ löschen?", isPresented: Binding(get: { songToDelete != nil }, set: { if !$0 { songToDelete = nil } }),
                            presenting: songToDelete) { song in
            Button("Löschen", role: .destructive) { model.delete(song) }
            Button("Abbrechen", role: .cancel) {}
        } message: { _ in
            Text("Der Song verschwindet aus der App. Deine ursprüngliche Tab-Datei bleibt erhalten.")
        }
    }

    private var header: some View {
        let done = model.completedCount(in: level)
        return HStack(spacing: 16) {
            Text(level.heading).font(.heading).foregroundStyle(Color.fg).lineLimit(1).fixedSize().accessibilityAddTraits(.isHeader)
            if level.lessons.isEmpty {
                Spacer(minLength: 0)
            } else {
                ProgressLine(value: Double(done) / Double(level.lessons.count), track: .line).clipShape(.capsule)
                Text("\(done) von \(level.lessons.count)").font(.meta).monospacedDigit().foregroundStyle(Color.fgMuted).fixedSize()
            }
            if isImported {
                UiButton(title: "Importieren", icon: "square.and.arrow.down") { model.isChoosingFile = true }
            } else if let first = level.lessons.first, !model.isUnlocked(first) {
                UiButton(title: "Einsteigen", icon: "arrow.right", kind: .quiet) { model.enter(level: level) }
                    .accessibilityLabel("Bei Stufe \(level.id) einsteigen")
            }
        }
        .frame(minHeight: 38)
    }

    private func deleteButton(_ song: Song) -> some View {
        Button { songToDelete = song } label: {
            Image(systemName: "trash").font(.bodyText).foregroundStyle(Color.fgMuted).frame(width: 36, height: 36).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(song.title) löschen")
        .help("Song löschen")
    }
}

private struct LessonRow: View {
    @Environment(AppModel.self) private var model
    @State private var isHovered = false
    let lesson: Lesson

    var body: some View {
        let isDone = model.completed.contains(lesson.id)
        let isOpen = model.isUnlocked(lesson)
        let isCurrent = model.page == .lesson(lesson.id)
        Button { model.open(.lesson(lesson.id)) } label: {
            HStack(spacing: 12) {
                Image(systemName: isDone ? "checkmark.circle.fill" : isOpen ? "circle" : "lock.fill")
                    .foregroundStyle(isCurrent ? Color.onAccent : isDone ? .success : .fgMuted)
                    .frame(width: 18)
                Text(lesson.title).foregroundStyle(isCurrent ? Color.onAccent : isOpen ? .fg : .fgMuted).layoutPriority(1)
                Spacer(minLength: 12)
                Text(lesson.goal).foregroundStyle(isCurrent ? Color.onAccent : .fgMuted)
            }
            .font(.bodyText)
            .lineLimit(1)
            .padding(.horizontal, 12)
            .frame(height: 36)
            .background(isCurrent ? Color.accent : isHovered && isOpen ? .surface : .bg, in: .rect(cornerRadius: 10))
            .padding(.vertical, 3)
            .contentShape(.rect)
        }
        .buttonStyle(.steady)
        .disabled(!isOpen)
        .onHover { isHovered = $0 }
        .accessibilityValue(isDone ? "erledigt" : isOpen ? "offen" : "gesperrt")
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }
}
