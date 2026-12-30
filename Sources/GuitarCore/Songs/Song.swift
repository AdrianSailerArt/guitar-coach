import Foundation

/// Ein Anschlag im Song. Bünde von tiefer zu hoher E-Saite, nil = nicht anschlagen. Zeiten in Vierteln.
public struct SongEvent: Codable, Hashable, Sendable {
    public var start: Double
    public var beats: Double
    public var frets: [Int?]

    public init(start: Double, beats: Double, frets: [Int?]) {
        self.start = start
        self.beats = beats
        self.frets = frets
    }

    var positions: [FretPosition] { frets.enumerated().compactMap { string, fret in fret.map { FretPosition(string, $0) } } }
}

public struct SongSection: Codable, Hashable, Sendable {
    private let name: Localized
    /// Länge jedes Takts in Vierteln.
    public let bars: [Double]
    /// Zeiten ab Beginn des Abschnitts.
    public let events: [SongEvent]

    private enum CodingKeys: String, CodingKey { case name = "title", bars, events }

    init(title: Localized, bars: [Double], events: [SongEvent]) {
        name = title
        self.bars = bars
        self.events = events
    }

    public var title: String { name.text }
    public var length: Double { bars.reduce(0, +) }

    /// Jeder Akkord und Powerchord des Abschnitts einmal, in der Reihenfolge des ersten Auftretens.
    public var chords: [ChordShape] {
        var seen: Set<[Int?]> = []
        return events.filter { $0.positions.count > 1 && seen.insert($0.frets).inserted }.map { ChordShape(frets: $0.frets) }
    }

    var steps: [TimedStep] {
        let notes = Fingering.assignInPlace(events.filter { $0.positions.count == 1 }.compactMap(\.positions.first))
        var next = notes.makeIterator()
        return events.compactMap { event in
            let isNote = event.positions.count == 1
            guard let step = isNote ? next.next().map(PracticeStep.note) : .chord(ChordShape(frets: event.frets)) else { return nil }
            return TimedStep(step: step, start: event.start, beats: event.beats)
        }
    }
}

public struct Song: Codable, Hashable, Sendable, Identifiable {
    public let id: String
    private let titleText: Localized
    private let artistText: Localized
    private let infoText: Localized
    /// Originaltempo in Schlägen pro Minute.
    public let tempo: Double
    public let sections: [SongSection]

    private enum CodingKeys: String, CodingKey { case id, titleText = "title", artistText = "artist", infoText = "info", tempo, sections }

    init(id: String, title: Localized, artist: Localized, info: Localized, tempo: Double, sections: [SongSection]) {
        self.id = id
        titleText = title
        artistText = artist
        infoText = info
        self.tempo = tempo
        self.sections = sections
    }

    public var title: String { titleText.text }
    public var artist: String { artistText.text }
    public var info: String { infoText.text }

    public static let tempoRange = 40.0...140.0

    /// Zum Lernen beginnt ein Song deutlich langsamer als das Original.
    public var startTempo: Double {
        max(Self.tempoRange.lowerBound, min(100, (tempo * 0.7 / 5).rounded() * 5))
    }

    /// Ein Abschnitt oder mit nil der ganze Song.
    public func score(section: Int? = nil) -> Score {
        let chosen = section.map { [sections[$0]] } ?? sections
        var start = 0.0
        var steps: [TimedStep] = []
        var bars: [Double] = []
        for part in chosen {
            steps += part.steps.map { TimedStep(step: $0.step, start: $0.start + start, beats: $0.beats) }
            for bar in part.bars {
                bars.append(start)
                start += bar
            }
        }
        return Score(timed: steps, bars: bars, length: start)
    }

    public var lesson: Lesson {
        Lesson(id: id, title: titleText, goal: artistText, text: infoText,
               tip: Localized("Übe zuerst einzelne Abschnitte. Sitzen sie, spiel den ganzen Song.",
                              "Practise single sections first. Once they feel solid, play the whole song."),
               exercise: .practice(score().steps.map(\.step)), song: self)
    }
}
