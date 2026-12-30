import Foundation

/// MusicXML, wie es MuseScore, Guitar Pro, TuxGuitar und andere exportieren.
enum MusicXMLReader {
    static func read(_ data: Data) throws -> TabFile {
        let root = try XMLReading.root(data)
        guard root.name == "score-partwise" else { throw TabImportError.damaged }
        let names = Dictionary((root.first("part-list")?.elements(forName: "score-part") ?? []).map { ($0.value("id") ?? "", $0.text("part-name") ?? "") },
                               uniquingKeysWith: { first, _ in first })
        var tempo: Double?
        let tracks = root.elements(forName: "part").enumerated().map { number, part in
            var reader = PartReader()
            let bars = part.elements(forName: "measure").map { reader.bar($0) }
            tempo = tempo ?? reader.tempo
            let name = names[part.value("id") ?? ""] ?? ""
            return TabTrack(id: number, name: name.isEmpty ? tr("Spur \(number + 1)", "Track \(number + 1)") : name, tuning: reader.openStrings, bars: reader.selectStaff(bars))
        }
        let composer = root.first("identification")?.elements(forName: "creator").first { $0.value("type") == "composer" }?.stringValue ?? ""
        return TabFile(title: root.first("work")?.text("work-title") ?? root.text("movement-title") ?? "",
                       artist: composer.trimmingCharacters(in: .whitespacesAndNewlines), tempo: tempo ?? 100, tracks: tracks)
    }
}

private struct PartReader {
    private(set) var tempo: Double?
    private var divisions = 1.0
    private var beats = 4.0
    private var transpose = 0
    private var lineCount: Int?
    private var tuning: [Int: Int] = [:]
    private var openEndings: Set<Int> = []
    private var measureNumber = 0
    /// Notensystem je Note, in der Reihenfolge des Lesens.
    private var tabStaves: Set<Int> = []
    private var staffEvents: [[(staff: Int, event: TabEvent)]] = []

    /// Ohne Angabe gilt die normale Gitarrenstimmung.
    var openStrings: [Int] {
        let lines = tuning.keys.sorted()
        return lines.isEmpty ? (lineCount.map { $0 == 6 || $0 == 5 } ?? true ? Guitar.openStrings : []) : lines.compactMap { tuning[$0] }
    }

    mutating func bar(_ measure: XMLElement) -> TabBar {
        var bar = TabBar()
        var events: [(staff: Int, event: TabEvent)] = []
        var position = 0.0
        var furthest = 0.0
        var chordStart = 0.0
        var endsEnding = false
        bar.endings = openEndings

        for element in (measure.children ?? []).compactMap({ $0 as? XMLElement }) {
            switch element.name {
            case "attributes": attributes(element)
            case "backup": position -= (element.number("duration") ?? 0) / divisions
            case "forward": position += (element.number("duration") ?? 0) / divisions
            case "sound": if tempo == nil { tempo = element.value("tempo").flatMap(Double.init) }
            case "direction":
                if tempo == nil { tempo = element.first("sound")?.value("tempo").flatMap(Double.init) }
                for type in element.elements(forName: "direction-type") {
                    if let mark = type.text("rehearsal") { bar.section = mark }
                }
            case "barline":
                if let ending = element.first("ending") {
                    let numbers = Set((ending.value("number") ?? "").split { !$0.isNumber }.compactMap { Int($0) })
                    if ending.value("type") == "start" { openEndings = numbers } else { endsEnding = true }
                    bar.endings.formUnion(numbers)
                }
                if let repetition = element.first("repeat") {
                    if repetition.value("direction") == "forward" {
                        bar.startsRepeat = true
                    } else {
                        bar.plays = max(2, repetition.value("times").flatMap(Int.init) ?? 2)
                    }
                }
            case "note":
                guard element.first("grace") == nil else { continue }
                let length = (element.number("duration") ?? 0) / divisions
                let isChordNote = element.first("chord") != nil
                if !isChordNote {
                    chordStart = position
                    position += length
                }
                furthest = max(furthest, position)
                guard element.first("rest") == nil, let note = note(element), length > 0 else { continue }
                let staff = Int(element.number("staff") ?? 1)
                if note.string != nil { tabStaves.insert(staff) }
                if isChordNote, let last = events.indices.last(where: { events[$0].staff == staff && events[$0].event.start == chordStart }) {
                    events[last].event.notes.append(note)
                } else {
                    events.append((staff, TabEvent(start: chordStart, beats: length, notes: [note])))
                }
            default: break
            }
        }
        if endsEnding { openEndings = [] }
        measureNumber += 1
        // Auftakte sind kürzer als die Taktart.
        let isPickup = measure.value("implicit") == "yes" || measureNumber == 1
        bar.beats = isPickup && furthest > 0 && furthest < beats ? furthest : beats
        staffEvents.append(events)
        return bar
    }

    /// Oft stehen Noten und Tabulatur übereinander. Dann zählt nur die Tabulatur, sonst das erste System.
    func selectStaff(_ bars: [TabBar]) -> [TabBar] {
        let staff = tabStaves.min() ?? staffEvents.lazy.flatMap { $0 }.map(\.staff).min() ?? 1
        return zip(bars, staffEvents).map { bar, events in
            var filled = bar
            filled.events = events.filter { $0.staff == staff }.map(\.event)
            return filled
        }
    }

    private mutating func attributes(_ element: XMLElement) {
        if let value = element.number("divisions"), value > 0 { divisions = value }
        if let time = element.first("time"), let count = time.number("beats"), let type = time.number("beat-type"), count > 0, type > 0 {
            beats = count * 4 / type
        }
        if let change = element.first("transpose") { transpose = Int((change.number("chromatic") ?? 0) + 12 * (change.number("octave-change") ?? 0)) }
        for details in element.elements(forName: "staff-details") {
            if let lines = details.number("staff-lines") { lineCount = Int(lines) }
            for string in details.elements(forName: "staff-tuning") {
                guard let line = string.value("line").flatMap(Int.init),
                      let midi = Self.midi(string, "tuning-step", "tuning-alter", "tuning-octave") else { continue }
                tuning[line] = midi
            }
        }
    }

    private func note(_ element: XMLElement) -> TabNote? {
        guard let pitch = element.first("pitch"), let midi = Self.midi(pitch, "step", "alter", "octave") else { return nil }
        let technical = element.elements(forName: "notations").flatMap { $0.elements(forName: "technical") }
        let string = technical.lazy.compactMap { $0.number("string") }.first
        let fret = technical.lazy.compactMap { $0.number("fret") }.first
        let isTied = element.elements(forName: "tie").contains { $0.value("type") == "stop" }
        // MusicXML zählt Saiten von der höchsten an.
        let count = tuning.isEmpty ? 6 : tuning.count
        if let string, let fret, (1...count).contains(Int(string)) {
            return TabNote(string: count - Int(string), fret: Int(fret), midi: midi + transpose, isTied: isTied)
        }
        return TabNote(string: nil, midi: midi + transpose, isTied: isTied)
    }

    private static func midi(_ element: XMLElement, _ step: String, _ alter: String, _ octave: String) -> Int? {
        guard let name = element.text(step), let base = ["C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11][name],
              let height = element.number(octave) else { return nil }
        return (Int(height) + 1) * 12 + base + Int(element.number(alter) ?? 0)
    }
}
