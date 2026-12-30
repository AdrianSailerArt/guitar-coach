import Foundation

/// Guitar Pro 7 und 8: Takte, Stimmen, Schläge und Noten liegen als Listen vor und verweisen per Nummer aufeinander.
enum GuitarProReader {
    static func read(_ data: Data) throws -> TabFile {
        let root = try XMLReading.root(data)
        guard root.name == "GPIF", let masterBars = root.first("MasterBars")?.elements(forName: "MasterBar"), !masterBars.isEmpty else {
            throw TabImportError.damaged
        }
        let index = { (list: String, item: String) -> [Int: XMLElement] in
            Dictionary((root.first(list)?.elements(forName: item) ?? []).compactMap { element in
                element.value("id").flatMap(Int.init).map { ($0, element) }
            }, uniquingKeysWith: { first, _ in first })
        }
        let (bars, voices, beats) = (index("Bars", "Bar"), index("Voices", "Voice"), index("Beats", "Beat"))
        let notes = index("Notes", "Note").compactMapValues(note)
        let rhythms = index("Rhythms", "Rhythm").mapValues(length)

        let frame = masterBars.map(emptyBar)
        var column = 0
        var tracks: [TabTrack] = []
        for (number, track) in (root.first("Tracks")?.elements(forName: "Track") ?? []).enumerated() {
            let staves = track.first("Staves")?.elements(forName: "Staff") ?? []
            defer { column += max(1, staves.count) }
            let isDrums = track.first("InstrumentSet")?.text("Type") == "drumKit"
            let tuning = [staves.first, track].compactMap { $0?.first("Properties") }.lazy.compactMap(pitches).first ?? []
            guard !isDrums, !tuning.isEmpty else { continue }

            let filled = zip(masterBars, frame).map { master, empty -> TabBar in
                var bar = empty
                let ids = master.integers("Bars")
                guard column < ids.count, let element = bars[ids[column]] else { return bar }
                for id in element.integers("Voices") {
                    var start = 0.0
                    for beat in (voices[id]?.integers("Beats") ?? []).compactMap({ beats[$0] }) {
                        // Vorschlagsnoten haben keine eigene Zeit.
                        if beat.first("GraceNotes") != nil { continue }
                        let beatLength = beat.first("Rhythm")?.value("ref").flatMap(Int.init).flatMap { rhythms[$0] } ?? 1
                        let played = beat.integers("Notes").compactMap { notes[$0] }
                        if !played.isEmpty { bar.events.append(TabEvent(start: start, beats: beatLength, notes: played)) }
                        start += beatLength
                    }
                }
                return bar
            }
            tracks.append(TabTrack(id: number, name: track.text("Name") ?? tr("Spur \(number + 1)", "Track \(number + 1)"), tuning: tuning, bars: filled))
        }
        let score = root.first("Score")
        return TabFile(title: score?.text("Title") ?? "", artist: score?.text("Artist") ?? "", tempo: tempo(root), tracks: tracks)
    }

    private static func property(_ element: XMLElement?, _ name: String) -> XMLElement? {
        element?.elements(forName: "Property").first { $0.value("name") == name }
    }

    private static func pitches(_ properties: XMLElement) -> [Int]? {
        property(properties, "Tuning").map { $0.integers("Pitches") }.flatMap { $0.isEmpty ? nil : $0 }
    }

    private static func emptyBar(_ master: XMLElement) -> TabBar {
        var bar = TabBar()
        let time = (master.text("Time") ?? "4/4").split(separator: "/").compactMap { Double($0) }
        if time.count == 2, time[0] > 0, time[1] > 0 { bar.beats = time[0] * 4 / time[1] }
        if let section = master.first("Section") { bar.section = section.text("Text") ?? section.text("Letter") }
        if let repetition = master.first("Repeat") {
            bar.startsRepeat = repetition.value("start") == "true"
            if repetition.value("end") == "true" { bar.plays = max(2, repetition.value("count").flatMap(Int.init) ?? 2) }
        }
        bar.endings = Set(master.integers("AlternateEndings"))
        return bar
    }

    private static func note(_ element: XMLElement) -> TabNote? {
        let properties = element.first("Properties")
        // Abgedämpfte Schläge haben keine Tonhöhe, die App könnte sie nicht hören.
        guard property(properties, "Muted") == nil, let string = property(properties, "String")?.number("String"),
              let fret = property(properties, "Fret")?.number("Fret") else { return nil }
        return TabNote(string: Int(string), fret: Int(fret), isTied: element.first("Tie")?.value("destination") == "true")
    }

    private static func length(_ rhythm: XMLElement) -> Double {
        let values = ["Long": 16.0, "DoubleWhole": 8, "Whole": 4, "Half": 2, "Quarter": 1, "Eighth": 0.5, "16th": 0.25, "32nd": 0.125, "64th": 0.0625,
                      "128th": 0.03125]
        var beats = values[rhythm.text("NoteValue") ?? ""] ?? 1
        if let dots = rhythm.first("AugmentationDot")?.value("count").flatMap(Double.init) { beats *= 2 - pow(0.5, dots) }
        if let tuplet = rhythm.first("PrimaryTuplet"), let count = tuplet.value("num").flatMap(Double.init),
           let space = tuplet.value("den").flatMap(Double.init), count > 0 { beats *= space / count }
        return beats
    }

    private static func tempo(_ root: XMLElement) -> Double {
        let automations = root.first("MasterTrack")?.first("Automations")?.elements(forName: "Automation") ?? []
        let value = automations.first { $0.text("Type") == "Tempo" }?.text("Value")?.split(separator: " ").compactMap { Double($0) } ?? []
        guard let speed = value.first, speed > 0 else { return 100 }
        // Zweite Zahl: worauf sich das Tempo bezieht, 2 = Viertel.
        let units: [Int: Double] = [1: 0.5, 2: 1, 3: 1.5, 4: 2, 5: 3]
        return speed * (units[value.count > 1 ? Int(value[1]) : 2] ?? 1)
    }
}
