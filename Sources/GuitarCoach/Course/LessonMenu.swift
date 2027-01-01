import GuitarCore
import SwiftUI

enum LessonFilter: Hashable {
    case all, open, done, songs
}

/// Alle Lektionen und Songs, liegt über der ganzen App: links die Kapitel, rechts eine durchgehende Liste.
struct LessonMenu: View {
    private static let supportPage = URL(string: "https://ko-fi.com/adriansailerart")!

    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @State private var search = ""
    @State private var filter = LessonFilter.all
    /// Kapitel am oberen Rand der Liste. Ein Klick in der Seitenleiste setzt es, Scrollen auch.
    @State private var chapter: Int?

    var body: some View {
        let groups = [
            ChapterGroup(title: tr("Kurs", "Course"), levels: Course.levels),
            ChapterGroup(title: tr("Technik und Stile", "Technique and styles"), levels: [Course.techniques, Course.rock, Course.metal]),
            ChapterGroup(title: "Songs", levels: [Course.songBook, Course.songs, model.importedLevel]),
        ]
        let chapters = groups.flatMap(\.levels)
            .map { Chapter(level: $0, visible: $0.lessons.filter(matches)) }
            .filter { !$0.visible.isEmpty || ($0.level.id == Course.importedID && !isFiltering) }
        VStack(alignment: .leading, spacing: 20) {
            header
            // Oben, damit die Meldung auch im kleinen Fenster sofort zu sehen ist.
            if let message = model.importError { Notice(tone: .danger, text: message, font: .bodyText) }
            HStack(alignment: .top, spacing: 32) {
                VStack(alignment: .leading, spacing: 8) {
                    ChapterSidebar(groups: groups, available: Set(chapters.map(\.id)), selection: $chapter)
                    UiButton(title: tr("Einführung ansehen", "Show introduction"), icon: "hand.wave", kind: .quiet) { model.startOnboarding() }
                    UiButton(title: tr("Auf Ko-fi unterstützen", "Support on Ko-fi"), icon: "heart", kind: .quiet) { openURL(Self.supportPage) }
                        .accessibilityRemoveTraits(.isButton)
                        .accessibilityAddTraits(.isLink)
                        .help(tr("Öffnet ko-fi.com im Browser", "Opens ko-fi.com in your browser"))
                        .padding(.bottom, 16)
                }
                .frame(width: 250)
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 12) {
                        UiSearchField(label: tr("Lektion oder Song suchen", "Search lessons and songs"), text: $search)
                        UiSegment(label: "Filter", options: [(LessonFilter.all, tr("Alle", "All")), (.open, tr("Offen", "Open")), (.done, tr("Erledigt", "Done")), (.songs, "Songs")],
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

    /// Im schmalen Fenster passt der Titel der nächsten Lektion nicht immer neben die übrigen Knöpfe.
    private var header: some View {
        ViewThatFits(in: .horizontal) {
            header(showsNextTitle: true)
            header(showsNextTitle: false)
        }
    }

    private func header(showsNextTitle: Bool) -> some View {
        @Bindable var model = model
        return HStack(spacing: 12) {
            Text(tr("Lektionen", "Lessons")).fixedSize().font(.headline1).foregroundStyle(Color.fg).accessibilityAddTraits(.isHeader)
            Spacer()
            // Jede Sprache steht in sich selbst da, damit man sie auch in der falschen findet.
            UiSegment(label: "Sprache / Language", options: [(Language.de, "Deutsch"), (.en, "English")], selection: $model.language)
            Toggle(tr("Linkshänder", "Left-handed"), isOn: $model.leftHanded).fixedSize().font(.bodyText).foregroundStyle(Color.fg).toggleStyle(.switch)
            UiButton(title: tr("Stimmgerät", "Tuner"), icon: "tuningfork") { model.open(.tuner) }
            if let next = model.nextLesson {
                UiButton(title: tr("Weiter", "Next") + (showsNextTitle ? ": \(next.title)" : ""), icon: "arrow.right", kind: .primary) { model.open(.lesson(next.id)) }
            }
            UiButton(title: tr("Schließen", "Close"), icon: "xmark") { model.isMenuOpen = false }.keyboardShortcut(.cancelAction)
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
            Text(tr("Nichts gefunden", "Nothing found")).font(.heading).foregroundStyle(Color.fg)
            Text(tr("Zu dieser Suche und diesem Filter gibt es keine Lektion.", "No lesson matches this search and filter.")).font(.bodyText).foregroundStyle(Color.fgMuted)
            UiButton(title: tr("Alle anzeigen", "Show all"), icon: "arrow.counterclockwise") {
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
        let isDone = model.isMastered(lesson)
        let passes = switch filter {
        case .all: true
        case .open: !isDone && model.isUnlocked(lesson)
        case .done: isDone
        case .songs: lesson.song != nil || lesson.singAlong != nil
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
