import Foundation

/// Ein Lied zum Mitsingen: Melodie zum Ansehen und Vorspielen, dazu ein Schlag je Akkord für die Gitarre.
public struct SingAlong: Sendable {
    public struct Tone: Sendable, Equatable {
        public let midi: Int
        public let start: Double
        public let beats: Double
    }

    /// Eine Textzeile. Sie endet, wo die nächste beginnt.
    public struct Phrase: Sendable {
        public let start: Double
        public let end: Double
        public let tones: [Tone]
    }

    public let id: String
    public let phrases: [Phrase]
    /// Akkorde mit Zeitachse und Taktstrichen.
    public let score: Score
    public let startTempo: Double
    /// Nach dieser Lektion sind alle Griffe bekannt.
    public let after: String

    /// `melody`: eine Zeile je Textzeile, Ton mit Oktave und Länge in Schlägen, „G4:1.5“, ohne Angabe ein Schlag.
    /// `chords`: ein Eintrag je Takt. „C,G“ teilt ihn in zwei Hälften, „.“ lässt den vorigen Akkord klingen.
    init(id: String, after: String, tempo: Double, beatsPerBar: Int = 4, pickup: Double = 0, chords: String, melody: String) {
        self.id = id
        self.after = after
        startTempo = tempo
        var position = 0.0
        let lines = melody.split(separator: "\n").map { line in
            line.split(separator: " ").map { entry -> Tone in
                let parts = entry.split(separator: ":")
                let beats = parts.count > 1 ? Double(parts[1]) ?? 0 : 1
                defer { position += beats }
                return Tone(midi: Self.midi(parts[0]), start: position, beats: beats)
            }
        }
        let length = position
        phrases = lines.indices.map { index in
            Phrase(start: lines[index][0].start, end: index + 1 < lines.count ? lines[index + 1][0].start : length, tones: lines[index])
        }
        let bar = Double(beatsPerBar)
        var strums: [(shape: ChordShape, start: Double)] = []
        for (number, entry) in chords.split(separator: " ").enumerated() where entry != "." {
            let parts = entry.split(separator: ",")
            for (index, part) in parts.enumerated() {
                strums.append((Chords.shape(String(part)), pickup + (Double(number) + Double(index) / Double(parts.count)) * bar))
            }
        }
        let steps = strums.indices.map { index in
            let end = index + 1 < strums.count ? strums[index + 1].start : length
            return TimedStep(step: .chord(strums[index].shape), start: strums[index].start, beats: end - strums[index].start)
        }
        score = Score(timed: steps, bars: Array(stride(from: pickup, to: length, by: bar)), length: length, beatsPerBar: beatsPerBar)
    }

    /// Die Melodie als Einzeltöne zum Vorspielen.
    public var melody: [TimedStep] {
        phrases.flatMap(\.tones).map {
            TimedStep(step: .note(NoteStep(Guitar.openPosition($0.midi), finger: 0)), start: $0.start, beats: $0.beats)
        }
    }

    /// Welche Zeile gerade dran ist, vor dem Start die erste.
    public func phraseIndex(at beat: Double) -> Int { phrases.lastIndex { $0.start <= beat + 0.000_1 } ?? 0 }

    /// Die verschiedenen Griffe in der Reihenfolge ihres Auftritts.
    public var shapes: [ChordShape] {
        var result: [ChordShape] = []
        for case .chord(let shape) in score.steps.map(\.step) where !result.contains(where: { $0.id == shape.id }) { result.append(shape) }
        return result
    }

    private static func midi(_ name: Substring) -> Int {
        let steps: [Character: Int] = ["C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11]
        guard let letter = name.first, let step = steps[letter], let octave = name.last?.wholeNumberValue else {
            preconditionFailure("Unbekannter Ton \(name)")
        }
        return (octave + 1) * 12 + step + (name.contains("#") ? 1 : 0)
    }
}

/// Zehn alte Lieder, sortiert nach den Griffen, die sie brauchen.
public enum SongBook {
    public static let lessons: [Lesson] = [
        lesson(Localized("Bruder Jakob", "Frère Jacques"), Localized("Ein Lied mit nur einem Akkord.", "A whole song on a single chord."),
               SingAlong(id: "b-jakob", after: "2-one-finger", tempo: 80, chords: "C-3 C-3 C-3 C-3 C-3 C-3 C-3 C-3", melody: """
               C4 D4 E4 C4 C4 D4 E4 C4
               E4 F4 G4:2 E4 F4 G4:2
               G4:.5 A4:.5 G4:.5 F4:.5 E4 C4 G4:.5 A4:.5 G4:.5 F4:.5 E4 C4
               C4 G3 C4:2 C4 G3 C4:2
               """)),
        lesson(Localized("O du lieber Augustin", "Did You Ever See a Lassie?"), Localized("Walzertakt mit zwei kleinen Griffen.", "Waltz time with two small chords."),
               SingAlong(id: "b-augustin", after: "2-augustin", tempo: 90, beatsPerBar: 3,
                         chords: "C-3 C-3 G7-1 C-3 C-3 C-3 G7-1 C-3 G7-1 C-3 G7-1 C-3 C-3 C-3 G7-1 C-3", melody: """
               G4:1.5 A4:.5 G4:.5 F4:.5 E4 C4 C4 D4 G3 G3 E4 C4 C4
               G4:1.5 A4:.5 G4:.5 F4:.5 E4 C4 C4 D4 G3 G3 C4:3
               D4 G3 G3 E4 C4 C4 D4 G3 G3 E4 C4 C4
               G4:1.5 A4:.5 G4:.5 F4:.5 E4 C4 C4 D4 G3 G3 C4:3
               """)),
        lesson(Localized("Hänschen klein", "Lightly Row"), Localized("Zwei kleine Griffe, ruhig gewechselt.", "Two small chords with unhurried changes."),
               SingAlong(id: "b-haenschen", after: "2-augustin", tempo: 80,
                         chords: "C-3 G7-1 C-3 C-3 C-3 G7-1 C-3 C-3 G7-1 G7-1 C-3 C-3 C-3 G7-1 C-3 C-3", melody: """
               G4 E4 E4:2 F4 D4 D4:2
               C4 D4 E4 F4 G4 G4 G4:2
               G4 E4 E4:2 F4 D4 D4:2
               C4 E4 G4 G4 C4:4
               D4 D4 D4 D4 D4 E4 F4:2
               E4 E4 E4 E4 E4 F4 G4:2
               G4 E4 E4:2 F4 D4 D4:2
               C4 E4 G4 G4 C4:4
               """)),
        lesson(Localized("Drunken Sailor"), Localized("Ein Seemannslied mit Em und D.", "A sea shanty with Em and D."),
               SingAlong(id: "b-sailor", after: "2-e-a-d", tempo: 90, chords: "Em Em D D Em Em D Em Em Em D D Em Em D Em", melody: """
               B4 B4:.5 B4:.5 B4 B4:.5 B4:.5 B4 E4 G4 B4
               A4 A4:.5 A4:.5 A4 A4:.5 A4:.5 A4 D4 F#4 A4
               B4 B4:.5 B4:.5 B4 B4:.5 B4:.5 B4 C#5 D5 E5
               D5 B4 A4 F#4 E4:2 E4:2
               B4:2 B4:1.5 B4:.5 B4 E4 G4 B4
               A4:2 A4:1.5 A4:.5 A4 D4 F#4 A4
               B4:2 B4:1.5 B4:.5 B4 C#5 D5 E5
               D5 B4 A4 F#4 E4:2 E4:2
               """)),
        lesson(Localized("Morgen kommt der Weihnachtsmann", "Twinkle, Twinkle, Little Star"), Localized("G, C und D, zwei Schläge je Takt.", "G, C and D, two strums per bar."),
               SingAlong(id: "b-twinkle", after: "2-g-c", tempo: 70, chords: "G C,G C,G D,G G,C G,D G,C G,D G C,G C,G D,G", melody: """
               G4 G4 D5 D5 E5 E5 D5:2
               C5 C5 B4 B4 A4 A4 G4:2
               D5 D5 C5 C5 B4 B4 A4:2
               D5 D5 C5 C5 B4 B4 A4:2
               G4 G4 D5 D5 E5 E5 D5:2
               C5 C5 B4 B4 A4 A4 G4:2
               """)),
        lesson(Localized("When the Saints Go Marching In"), Localized("Ein Gospel mit langem Auftakt.", "A gospel song with a long pickup."),
               SingAlong(id: "b-saints", after: "2-g-c", tempo: 90, pickup: 3, chords: "G G G G G G D D G G C C G D G .", melody: """
               G4 B4 C5 D5:5
               G4 B4 C5 D5:5
               G4 B4 C5 D5:2 B4:2 G4:2 B4:2 A4:5
               B4 B4 A4 G4:3 G4 B4:2 D5 D5 C5:6
               B4 C5 D5:2 B4:2 G4:2 A4:2 G4:5
               """)),
        lesson(Localized("Die Gedanken sind frei"), Localized("Ein Volkslied im Dreivierteltakt.", "A German folk song in three-four time."),
               SingAlong(id: "b-gedanken", after: "2-changes", tempo: 90, beatsPerBar: 3, pickup: 1,
                         chords: "G G D G G G D G D G D G C G D G", melody: """
               D4:.5 D4:.5 G4 G4 B4:.5 G4:.5 D4:2
               D4 C4 A3 D4 B3 G3
               D4 G4 G4 B4:.5 G4:.5 D4:2
               D4 C4 A3 D4 B3 G3
               G4 F#4 A4 A4 G4 B4
               B4 F#4 A4 A4 G4 B4
               G4 E4 E4 G4:.5 E4:.5 D4:2
               D4:.5 B4:.5 B4:.5 A4:.5 G4 F#4 G4:2
               """)),
        lesson(Localized("O Tannenbaum", "O Christmas Tree"), Localized("G, D und Am im Dreivierteltakt.", "G, D and Am in three-four time."),
               SingAlong(id: "b-tannenbaum", after: "2-changes", tempo: 70, beatsPerBar: 3, pickup: 1, chords: "G G D G G Am D G G G D G", melody: """
               D4 G4:.75 G4:.25 G4 A4 B4:.75 B4:.25 B4:1.5
               B4:.5 A4:.5 B4:.5 C5 F#4 A4 G4:1.5
               D5:.5 D5:.5 B4:.5 E5:1.5 D5:.5 D5:.5 C5:.5 C5:1.5
               C5:.5 C5:.5 A4:.5 D5:1.5 C5:.5 C5:.5 B4:.5 B4
               D4 G4:.75 G4:.25 G4 A4 B4:.75 B4:.25 B4:1.5
               B4:.5 A4:.5 B4:.5 C5 F#4 A4 G4
               """)),
        lesson(Localized("Amazing Grace"), Localized("Vier Griffe, viel Zeit zum Wechseln.", "Four chords with plenty of time to change."),
               SingAlong(id: "b-grace", after: "2-progression", tempo: 75, beatsPerBar: 3, pickup: 1,
                         chords: "G G C G G Em D D G G C G Em D G .", melody: """
               D4 G4:2 B4:.5 G4:.5 B4:2 A4 G4:2 E4 D4:2
               D4 G4:2 B4:.5 G4:.5 B4:2 A4 D5:5
               B4 D5:2 B4:.5 G4:.5 B4:2 A4 G4:2 E4 D4:2
               D4 G4:2 B4:.5 G4:.5 B4:2 A4 G4:5
               """)),
        lesson(Localized("Stille Nacht", "Silent Night"), Localized("Ein langes, ruhiges Lied mit G, C und D.", "A long, calm song with G, C and D."),
               SingAlong(id: "b-stille", after: "2-progression", tempo: 80, beatsPerBar: 3,
                         chords: "G G G G D D G G C C G G C C G G D D G G G D G .", melody: """
               D4:1.5 E4:.5 D4 B3:3 D4:1.5 E4:.5 D4 B3:3
               A4:2 A4 F#4:3 G4:2 G4 D4:3
               E4:2 E4 G4:1.5 F#4:.5 E4 D4:1.5 E4:.5 D4 B3:3
               E4:2 E4 G4:1.5 F#4:.5 E4 D4:1.5 E4:.5 D4 B3:3
               A4:2 A4 C5:1.5 A4:.5 F#4 G4:3 B4:3
               G4 D4 B3 D4:1.5 C4:.5 A3 G3:6
               """)),
    ]

    /// Lieder, deren Griffe mit dieser Lektion alle bekannt sind.
    public static func songs(after lessonID: String) -> [Lesson] { lessons.filter { $0.singAlong?.after == lessonID } }

    private static func lesson(_ title: Localized, _ goal: Localized, _ song: SingAlong) -> Lesson {
        Lesson(id: song.id, title: title, goal: goal,
               text: Localized("Übe hier die Griffe ohne Zeitdruck. Mit „Spielen“ läuft das Lied durch: Schlage bei jedem Akkordnamen einmal an und sing oder summe dazu.",
                               "Practise the chords here without time pressure. In “Play” the song runs through: strum once at each chord name and sing or hum along."),
               tip: Localized("Hör dir die Melodie erst einmal an, dann singt es sich leichter.", "Listen to the melody first, that makes singing easier."),
               exercise: .practice(song.score.steps.map(\.step)), singAlong: song)
    }
}
