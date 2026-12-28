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
    public let title: String
    /// Länge jedes Takts in Vierteln.
    public let bars: [Double]
    /// Zeiten ab Beginn des Abschnitts.
    public let events: [SongEvent]

    public var length: Double { bars.reduce(0, +) }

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
    public let title: String
    public let artist: String
    public let info: String
    /// Originaltempo in Schlägen pro Minute.
    public let tempo: Double
    public let sections: [SongSection]

    public init(id: String, title: String, artist: String, info: String, tempo: Double, sections: [SongSection]) {
        self.id = id
        self.title = title
        self.artist = artist
        self.info = info
        self.tempo = tempo
        self.sections = sections
    }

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
        Lesson(id: id, title: title, goal: artist, text: info,
               tip: "Übe zuerst einzelne Abschnitte. Sitzen sie, spiel den ganzen Song.",
               exercise: .practice(score().steps.map(\.step)), song: self)
    }
}
