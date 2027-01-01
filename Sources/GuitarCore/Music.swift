import Foundation

public enum Note {
    /// Im Deutschen heißt der Ton unter C „H“, im Englischen „B“.
    static let names = [Localized("C"), Localized("Cis", "C♯"), Localized("D"), Localized("Dis", "D♯"), Localized("E"), Localized("F"),
                        Localized("Fis", "F♯"), Localized("G"), Localized("Gis", "G♯"), Localized("A"), Localized("Ais", "A♯"), Localized("H", "B")]

    public static func name(_ midi: Int) -> String { names[((midi % 12) + 12) % 12].text }

    public static func frequency(_ midi: Int) -> Double { 440 * pow(2, Double(midi - 69) / 12) }

    public static func midiValue(_ frequency: Double) -> Double { 69 + 12 * log2(frequency / 440) }
}

/// Saite 0 = tiefe E-Saite, Saite 5 = hohe E-Saite.
public struct FretPosition: Hashable, Sendable {
    public let string: Int
    public let fret: Int

    public init(_ string: Int, _ fret: Int) {
        self.string = string
        self.fret = fret
    }

    public var midi: Int { Guitar.openStrings[string] + fret }
}

public enum Guitar {
    public static let openStrings = [40, 45, 50, 55, 59, 64]
    public static var stringNames: [String] { tr(["tiefe E", "A", "D", "G", "H", "hohe E"], ["low E", "A", "D", "G", "B", "high E"]) }
    public static let fretCount = 15

    public static func positions(of midi: Int) -> [FretPosition] {
        openStrings.indices.compactMap { string in
            let fret = midi - openStrings[string]
            return (0...fretCount).contains(fret) ? FretPosition(string, fret) : nil
        }
    }

    /// Lage möglichst nah am Sattel.
    public static func openPosition(_ midi: Int) -> FretPosition {
        guard let string = openStrings.lastIndex(where: { $0 <= midi }) else {
            preconditionFailure("Ton \(midi) liegt unter der tiefen E-Saite")
        }
        return FretPosition(string, midi - openStrings[string])
    }

    /// Alle Töne einer Tonleiter in einem Lagenfenster, aufsteigend und ohne doppelte Tonhöhen.
    public static func scale(root: Int, intervals: [Int], frets: ClosedRange<Int>) -> [FretPosition] {
        var result: [FretPosition] = []
        for string in openStrings.indices {
            for fret in frets {
                let position = FretPosition(string, fret)
                let interval = (((position.midi - root) % 12) + 12) % 12
                if intervals.contains(interval), position.midi > (result.last?.midi ?? 0) {
                    result.append(position)
                }
            }
        }
        return result
    }
}

public struct ChordShape: Hashable, Sendable, Identifiable {
    public let id: String
    /// Name bekannter Griffe, nil = aus den Tönen ableiten.
    private let knownName: Localized?
    /// Bünde von tiefer zu hoher E-Saite, nil = nicht anschlagen.
    public let frets: [Int?]
    /// Greiffinger 1–4, 0 = keiner.
    public let fingers: [Int]

    init(id: String, frets: [Int?], fingers: [Int]) {
        self.id = id
        knownName = nil
        self.frets = frets
        self.fingers = fingers
    }

    init(_ id: String, _ name: Localized, _ frets: String, _ fingers: String) {
        self.id = id
        knownName = name
        self.frets = frets.map { $0 == "x" ? nil : $0.wholeNumberValue }
        self.fingers = fingers.map { $0.wholeNumberValue ?? 0 }
        precondition(self.frets.count == 6 && self.fingers.count == 6, "Ungültiger Griff \(id)")
    }

    public var name: String { knownName?.text ?? ChordNaming.name(midis) }

    public var positions: [FretPosition] {
        frets.enumerated().compactMap { string, fret in fret.map { FretPosition(string, $0) } }
    }

    /// Powerchords und Zweiklänge, also kein voller Akkord.
    public var isPartial: Bool { pitchClasses.count < 3 }
    public var midis: [Int] { positions.map(\.midi) }
    public var pitchClasses: Set<Int> { Set(midis.map { $0 % 12 }) }
}

public enum Chords {
    public static let all: [ChordShape] = [
        ChordShape("Em", Localized("Em"), "022000", "023000"),
        ChordShape("Am", Localized("Am"), "x02210", "002310"),
        ChordShape("Dm", Localized("Dm"), "xx0231", "000231"),
        ChordShape("E", Localized("E"), "022100", "023100"),
        ChordShape("A", Localized("A"), "x02220", "001230"),
        ChordShape("D", Localized("D"), "xx0232", "000132"),
        ChordShape("G", Localized("G"), "320003", "210003"),
        ChordShape("C", Localized("C"), "x32010", "032010"),
        ChordShape("F", Localized("F"), "133211", "134211"),
        ChordShape("Fmaj7", Localized("Fmaj7"), "xx3210", "003210"),
        ChordShape("Bm", Localized("Hm", "Bm"), "x24432", "013421"),
        ChordShape("Gm", Localized("Gm"), "355333", "134111"),
        ChordShape("E7", Localized("E7"), "020100", "020100"),
        ChordShape("A7", Localized("A7"), "x02020", "002030"),
        ChordShape("D7", Localized("D7"), "xx0212", "000213"),
        ChordShape("G7", Localized("G7"), "320001", "320001"),
        ChordShape("B7", Localized("H7", "B7"), "x21202", "021304"),
        ChordShape("Am7", Localized("Am7"), "x02010", "002010"),
        ChordShape("Em7", Localized("Em7"), "020000", "020000"),
        ChordShape("Cmaj7", Localized("Cmaj7"), "x32000", "032000"),
        ChordShape("Dm7-5", Localized("Dm7 (5. Lage)", "Dm7 (5th pos.)"), "x57565", "013121"),
        ChordShape("G7-3", Localized("G7 (3. Lage)", "G7 (3rd pos.)"), "353433", "131211"),
        ChordShape("Cmaj7-3", Localized("Cmaj7 (3. Lage)", "Cmaj7 (3rd pos.)"), "x35453", "013241"),
        ChordShape("F#m", Localized("Fism", "F♯m"), "244222", "134111"),
        // Rock: Powerchords ohne Terz und die beiden Zweiklänge des Boogie.
        ChordShape("E5", Localized("E5"), "022xxx", "012000"),
        ChordShape("A5", Localized("A5"), "x022xx", "001200"),
        ChordShape("D5", Localized("D5"), "xx023x", "000130"),
        ChordShape("F5-1", Localized("F5"), "133xxx", "134000"),
        ChordShape("F#5-2", Localized("Fis5", "F♯5"), "244xxx", "134000"),
        ChordShape("G5-3", Localized("G5"), "355xxx", "134000"),
        ChordShape("A5-5", Localized("A5"), "577xxx", "134000"),
        ChordShape("C5-3", Localized("C5"), "x355xx", "013400"),
        ChordShape("D5-5", Localized("D5"), "x577xx", "013400"),
        ChordShape("A#5-1", Localized("Ais5", "A♯5"), "x133xx", "013400"),
        ChordShape("B5-2", Localized("H5", "B5"), "x244xx", "013400"),
        ChordShape("E5-2", Localized("E5"), "02xxxx", "010000"),
        ChordShape("E6-2", Localized("E6"), "04xxxx", "030000"),
        ChordShape("A5-2", Localized("A5"), "x02xxx", "001000"),
        ChordShape("A6-2", Localized("A6"), "x04xxx", "003000"),
        ChordShape("D5-2", Localized("D5"), "xx02xx", "000100"),
        ChordShape("D6-2", Localized("D6"), "xx04xx", "000300"),
        // Kleine Griffe für den Anfang, mit denselben Fingern wie die vollen.
        ChordShape("C-3", Localized("C"), "xxx010", "000010"),
        ChordShape("C-4", Localized("C"), "xx2010", "002010"),
        ChordShape("G7-1", Localized("G7"), "xxx001", "000001"),
        ChordShape("Em-4", Localized("Em"), "xx2000", "003000"),
        ChordShape("Bm7b5", Localized("Hm7♭5", "Bm7♭5"), "x2323x", "013240"),
    ]

    private static let byId = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

    public static func shape(_ id: String) -> ChordShape {
        guard let shape = byId[id] else { preconditionFailure("Unbekannter Akkord \(id)") }
        return shape
    }
}
