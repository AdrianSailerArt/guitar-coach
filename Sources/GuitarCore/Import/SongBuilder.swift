import Foundation

/// Macht aus einer Spur einen Song für die normale Stimmung E A D G H E.
public enum SongBuilder {
    public struct Result: Sendable {
        public let song: Song
        /// Töne, die in normaler Stimmung oder bis zum 15. Bund nicht spielbar sind und deshalb woanders liegen.
        public let moved: Int
    }

    private static let barLimit = 2_000

    public static func build(_ file: TabFile, track: TabTrack, id: String) -> Result {
        let bars = unroll(track.bars)
        var placer = NotePlacer(tuning: track.tuning)
        var starts: [Double] = []
        var events: [SongEvent] = []
        var position = 0.0

        for bar in bars {
            starts.append(position)
            for event in merge(bar.events) {
                let start = position + event.start
                let struck = event.notes.filter { !$0.isTied }
                if struck.isEmpty {
                    if let last = events.indices.last { events[last].beats = max(events[last].beats, start + event.beats - events[last].start) }
                    continue
                }
                let frets = placer.place(struck)
                if frets.contains(where: { $0 != nil }) { events.append(SongEvent(start: start, beats: event.beats, frets: frets)) }
            }
            position += bar.beats
        }
        starts.append(position)

        let marks = boundaries(bars)
        let sections = zip(marks, marks.dropFirst().map(\.bar) + [bars.count]).map { mark, end -> SongSection in
            let from = starts[mark.bar]
            let inside = events.filter { $0.start >= from - 0.000_1 && $0.start < starts[end] - 0.000_1 }
                .map { SongEvent(start: $0.start - from, beats: $0.beats, frets: $0.frets) }
            return SongSection(title: mark.title, bars: bars[mark.bar..<end].map(\.beats), events: inside)
        }.filter { !$0.events.isEmpty }

        let artist = file.artist.isEmpty ? Localized("Eigene Datei", "Your own file") : Localized(file.artist)
        let tempo = Int(file.tempo.rounded())
        var (de, en) = ("Spur „\(track.name)“, Originaltempo \(tempo).", "Track “\(track.name)”, original tempo \(tempo).")
        if placer.moved > 0 {
            de += " \(placer.moved == 1 ? "Ein Ton liegt" : "\(placer.moved) Töne liegen") an anderer Stelle als im Original, damit alles in normaler Stimmung spielbar ist."
            en += " \(placer.moved == 1 ? "One note has" : "\(placer.moved) notes have") moved from the original position so everything can be played in standard tuning."
        }
        return Result(song: Song(id: id, title: Localized(file.title), artist: artist, info: Localized(de, en), tempo: file.tempo, sections: sections), moved: placer.moved)
    }

    /// Wiederholungen und Klammern ausschreiben. Sprünge wie „D.C. al Coda“ werden nicht befolgt.
    static func unroll(_ bars: [TabBar]) -> [TabBar] {
        var result: [TabBar] = []
        var (index, start, pass) = (0, 0, 1)
        while index < bars.count, result.count < barLimit {
            let bar = bars[index]
            if index != start, bar.startsRepeat || (pass > 1 && bar.endings.isEmpty && !bars[index - 1].endings.isEmpty) {
                start = index
                pass = 1
            }
            if !bar.endings.isEmpty, !bar.endings.contains(pass) {
                index += 1
                continue
            }
            result.append(bar)
            if let plays = bar.plays {
                let group = bar.endings.isEmpty ? [] : bars[index...].prefix { !$0.endings.isEmpty }.flatMap(\.endings)
                if pass < max(plays, group.max() ?? 0) {
                    pass += 1
                    index = start
                    continue
                }
                start = index + 1
                pass = 1
            }
            index += 1
        }
        return result
    }

    /// Mehrere Stimmen zu einer zusammenfassen: Was gleichzeitig beginnt, wird ein Griff.
    private static func merge(_ events: [TabEvent]) -> [TabEvent] {
        var result: [TabEvent] = []
        for event in events.sorted(by: { $0.start < $1.start }) {
            if let last = result.indices.last, abs(result[last].start - event.start) < 0.01 {
                result[last].notes += event.notes
                result[last].beats = max(result[last].beats, event.beats)
            } else {
                result.append(event)
            }
        }
        return result
    }

    /// Abschnitte aus der Datei, sonst alle acht Takte einer.
    private static func boundaries(_ bars: [TabBar]) -> [(bar: Int, title: Localized)] {
        var marks = bars.enumerated().compactMap { index, bar in bar.section.map { (bar: index, title: Localized($0)) } }
        // Eine ausgeschriebene Wiederholung ist kein neuer Abschnitt.
        marks = marks.enumerated().filter { $0.offset == 0 || $0.element.title != marks[$0.offset - 1].title }.map(\.element)
        if marks.isEmpty {
            return stride(from: 0, to: bars.count, by: 8).map { start in
                let (first, last) = (start + 1, min(start + 8, bars.count))
                return (start, Localized("Takt \(first) bis \(last)", "Bars \(first) to \(last)"))
            }
        }
        if let first = marks.first, first.bar > 0 { marks.insert((0, Localized("Anfang", "Beginning")), at: 0) }
        var seen: [Localized: Int] = [:]
        return marks.map { mark in
            seen[mark.title, default: 0] += 1
            let number = seen[mark.title] ?? 1
            return (mark.bar, number > 1 ? Localized("\(mark.title.de) (\(number))", "\(mark.title.en) (\(number))") : mark.title)
        }
    }
}

/// Legt Töne auf Saiten der normalen Stimmung.
private struct NotePlacer {
    let tuning: [Int]
    /// Ist die ganze Gitarre tiefer gestimmt, bleiben alle Griffe gleich.
    private let shift: Int
    private let extraStrings: Int
    private(set) var moved = 0

    init(tuning: [Int]) {
        self.tuning = tuning
        extraStrings = tuning.count - 6
        let differences = zip(tuning.suffix(6), Guitar.openStrings).map { $0 - $1 }
        shift = Dictionary(grouping: differences) { $0 }.max { ($0.value.count, $0.key) < ($1.value.count, $1.key) }?.key ?? 0
    }

    mutating func place(_ notes: [TabNote]) -> [Int?] {
        var frets = [Int?](repeating: nil, count: 6)
        var homeless: [Int] = []
        for note in notes {
            guard let original = note.string, tuning.indices.contains(original) else {
                homeless.append(note.midi)
                continue
            }
            let midi = tuning[original] + note.fret - shift
            let string = original - extraStrings
            let fret = string >= 0 ? midi - Guitar.openStrings[string] : -1
            if (0...Guitar.fretCount).contains(fret) {
                if frets[string] == nil { frets[string] = fret }
            } else {
                moved += 1
                homeless.append(midi)
            }
        }
        // Von hoch nach tief, jeweils auf die passende freie Saite mit dem kleinsten Bund.
        for midi in Set(homeless.map(Self.playable)).sorted(by: >) {
            let sounding = frets.enumerated().contains { string, fret in fret.map { Guitar.openStrings[string] + $0 == midi } ?? false }
            guard !sounding, let position = Guitar.positions(of: midi).filter({ frets[$0.string] == nil }).min(by: { $0.fret < $1.fret }) else { continue }
            frets[position.string] = position.fret
        }
        // Zweiklänge über dem hörbaren Bereich eine Oktave tiefer, sonst bliebe die App dort stehen.
        let midis = frets.enumerated().compactMap { string, fret in fret.map { Guitar.openStrings[string] + $0 } }
        if midis.count > 1, let lowest = midis.min(), lowest > ChordAnalyzer.highestNote {
            moved += midis.count
            return place(midis.map { TabNote(string: nil, midi: $0 - 12) })
        }
        return frets
    }

    /// In den Umfang der Gitarre holen, ohne den Tonnamen zu ändern.
    private static func playable(_ midi: Int) -> Int {
        let highest = Guitar.openStrings[5] + Guitar.fretCount
        if midi < Guitar.openStrings[0] { return midi + 12 * ((Guitar.openStrings[0] - midi + 11) / 12) }
        if midi > highest { return midi - 12 * ((midi - highest + 11) / 12) }
        return midi
    }
}
