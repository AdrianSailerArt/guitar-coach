import Foundation

enum ChordNaming {
    private static let patterns: [(intervals: Set<Int>, suffix: String)] = [
        ([0], ""), ([0, 7], "5"), ([0, 4, 7], ""), ([0, 3, 7], "m"), ([0, 4, 7, 10], "7"), ([0, 4, 10], "7"), ([0, 3, 7, 10], "m7"),
        ([0, 4, 7, 11], "maj7"), ([0, 5, 7], "sus4"), ([0, 2, 7], "sus2"), ([0, 2, 4, 7], "add9"), ([0, 2, 3, 7], "m(add9)"),
        ([0, 4, 7, 9], "6"), ([0, 3, 7, 9], "m6"), ([0, 3, 6], "dim"), ([0, 4, 8], "+"), ([0, 3, 6, 10], "m7♭5"), ([0, 4, 7, 10, 2], "9"),
    ]

    /// Der tiefste Ton gilt zuerst als Grundton. Passt nichts, stehen die Töne selbst da.
    static func name(_ midis: [Int]) -> String {
        var classes: [Int] = []
        for midi in midis.sorted() where !classes.contains(midi % 12) { classes.append(midi % 12) }
        for root in classes {
            let intervals = Set(classes.map { ($0 - root + 12) % 12 })
            if let match = patterns.first(where: { $0.intervals == intervals }) {
                let bass = root == classes[0] ? "" : "/\(Note.name(classes[0]))"
                return Note.name(root) + match.suffix + bass
            }
        }
        return classes.prefix(4).map(Note.name).joined(separator: "·")
    }

    /// Bis vier gegriffene Saiten bekommt jede ihren Finger, darüber liegt der Zeigefinger quer.
    static func fingers(_ frets: [Int?]) -> [Int] {
        var result = [Int](repeating: 0, count: frets.count)
        let pressed = frets.enumerated().compactMap { string, fret in fret.flatMap { $0 > 0 ? (string: string, fret: $0) : nil } }
            .sorted { ($0.fret, $0.string) < ($1.fret, $1.string) }
        guard let lowest = pressed.first?.fret else { return result }
        var rest = pressed
        var previous = 0
        if pressed.count > 4 {
            for item in pressed where item.fret == lowest { result[item.string] = 1 }
            rest = pressed.filter { $0.fret > lowest }
            previous = 1
        }
        for (index, item) in rest.enumerated() {
            let highest = max(1, 4 - (rest.count - 1 - index))
            previous = min(highest, max(previous + 1, item.fret - lowest + 1))
            result[item.string] = previous
        }
        return result
    }
}

extension ChordShape {
    /// Beliebiger Griff, etwa aus einer Tab-Datei. Bekannte Griffe behalten Namen und Fingersatz.
    init(frets: [Int?]) {
        if let known = Chords.all.first(where: { $0.frets == frets }) {
            self = known
        } else {
            let midis = frets.enumerated().compactMap { string, fret in fret.map { Guitar.openStrings[string] + $0 } }
            self.init(id: frets.map { $0.map(String.init) ?? "x" }.joined(separator: "-"), name: ChordNaming.name(midis),
                      frets: frets, fingers: ChordNaming.fingers(frets))
        }
    }
}
