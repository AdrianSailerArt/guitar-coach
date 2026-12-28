import GuitarCore
import SwiftUI

enum LessonFilter: Hashable {
    case all, open, done, songs
}

/// Alle Lektionen und Songs, liegt über der ganzen App: links die Kapitel, rechts eine durchgehende Liste.
struct LessonMenu: View {
    @Environment(AppModel.self) private var model
    @State private var search = ""
    @State private var filter = LessonFilter.all
    /// Kapitel am oberen Rand der Liste. Ein Klick in der Seitenleiste setzt es, Scrollen auch.
    @State private var chapter: Int?

    var body: some View {
        let groups = [
            ChapterGroup(title: "Kurs", levels: Course.levels),
            ChapterGroup(title: "Technik und Stile", levels: [Course.techniques, Course.rock, Course.metal]),
            ChapterGroup(title: "Songs", levels: [Course.songs, model.importedLevel]),
        ]
        let chapters = groups.flatMap(\.levels)
            .map { Chapter(level: $0, visible: $0.lessons.filter(matches)) }
            .filter { !$0.visible.isEmpty || ($0.level.id == Course.importedID && !isFiltering) }
        VStack(alignment: .leading, spacing: 20) {
            header
            // Oben, damit die Meldung auch im kleinen Fenster sofort zu sehen ist.
            if let message = model.importError { Notice(tone: .danger, text: message, font: .bodyText) }
            HStack(alignment: .top, spacing: 32) {
                ChapterSidebar(groups: groups, available: Set(chapters.map(\.id)), selection: $chapter)
                    .frame(width: 250)
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 12) {
                        UiSearchField(label: "Lektion oder Song suchen", text: $search)
                        UiSegment(label: "Filter", options: [(LessonFilter.all, "Alle"), (.open, "Offen"), (.done, "Erledigt"), (.songs, "Songs")],
                                  selection: $filter)
                    }
                    if chapters.isEmpty { noResults } else { list(chapters) }
                }
            }
        }
        .padding(EdgeInsets(top: 44, leading: 36, bottom: 0, trailing: 36))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.bg)
        .accessibilityAddTraits(.isModal)
        // Erst nach dem ersten Layout, vorher springt die Liste nicht.
        .task { chapter = currentChapter(in: groups) }
        .onChange(of: search) { chapter = chapters.first?.id }
        .onChange(of: filter) { chapter = chapters.first?.id }
    }

    private var header: some View {
        @Bindable var model = model
        return HStack(spacing: 12) {
            Text("Lektionen").font(.headline1).foregroundStyle(Color.fg).accessibilityAddTraits(.isHeader)
            Spacer()
            Toggle("Linkshänder", isOn: $model.leftHanded).font(.bodyText).foregroundStyle(Color.fg).toggleStyle(.switch)
            UiButton(title: "Stimmgerät", icon: "tuningfork") { model.open(.tuner) }
            if let next = model.nextLesson {
                UiButton(title: "Weiter: \(next.title)", icon: "arrow.right", kind: .primary) { model.open(.lesson(next.id)) }
            }
            UiButton(title: "Schließen", icon: "xmark") { model.isMenuOpen = false }.keyboardShortcut(.cancelAction)
        }
    }

    private func list(_ chapters: [Chapter]) -> some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(chapters) { item in
                        ChapterSection(level: item.level, lessons: item.visible)
                            .padding(.bottom, 32)
                            // Damit auch das letzte Kapitel bis nach oben rücken kann.
                            .frame(minHeight: item.id == chapters.last?.id ? proxy.size.height : nil, alignment: .top)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollPosition(id: $chapter, anchor: .top)
        }
    }

    private var noResults: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Nichts gefunden").font(.heading).foregroundStyle(Color.fg)
            Text("Zu dieser Suche und diesem Filter gibt es keine Lektion.").font(.bodyText).foregroundStyle(Color.fgMuted)
            UiButton(title: "Alle anzeigen", icon: "arrow.counterclockwise") {
                search = ""
                filter = .all
            }
        }
        .padding(.top, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var query: String { search.trimmingCharacters(in: .whitespaces) }
    private var isFiltering: Bool { !query.isEmpty || filter != .all }

    private func matches(_ lesson: Lesson) -> Bool {
        let isDone = model.completed.contains(lesson.id)
        let passes = switch filter {
        case .all: true
        case .open: !isDone && model.isUnlocked(lesson)
        case .done: isDone
        case .songs: lesson.song != nil
        }
        return passes && (query.isEmpty || lesson.title.localizedStandardContains(query) || lesson.goal.localizedStandardContains(query))
    }

    /// Kapitel der offenen Lektion, im Stimmgerät das der nächsten.
    private func currentChapter(in groups: [ChapterGroup]) -> Int? {
        let id = model.lesson?.id ?? model.nextLesson?.id
        return groups.flatMap(\.levels).first { $0.lessons.contains { $0.id == id } }?.id
    }
}

struct ChapterGroup {
    let title: String
    let levels: [Level]
}

private struct Chapter: Identifiable {
    let level: Level
    let visible: [Lesson]
    var id: Int { level.id }
}
