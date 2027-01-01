import Foundation

/// Trennt Gitarrenschläge vom Gesang. Eine Silbe klingt für `OnsetDetector` wie ein Anschlag,
/// sie bringt aber meist nur einen neuen Ton mit, ein Schlag über die Saiten mehrere.
struct StrumGate {
    /// So lange nach dem Anschlag sind die neuen Töne sicher zu messen.
    static let confirmation = 0.33

    private var history: [AnalysisFrame] = []
    private var candidates: [Double] = []

    /// Bestätigte Anschläge. Dicht aufeinanderfolgende kommen zusammen, darunter können auch Silben sein.
    /// `strings`: Saiten des erwarteten Griffs. Bei kleinen Griffen überdeckt die Stimme leicht eine davon.
    mutating func feed(_ frame: AnalysisFrame, strings: Int) -> [Double] {
        let needed = min(3, max(1, strings - 1))
        history.append(frame)
        history.removeAll { $0.time < frame.time - 1.5 }
        candidates += frame.onsets
        while let first = candidates.first, frame.time > first + Self.confirmation, let notes = frame.notes ?? (frame.time > first + 0.6 ? [] : nil) {
            let before = history.last { $0.time < first - 0.02 }?.notes
            if newTones(in: notes, before: before) >= needed {
                defer { candidates = [] }
                return candidates
            }
            candidates.removeFirst()
        }
        return []
    }

    private func newTones(in notes: [Double], before: [Double]?) -> Int {
        let top = notes.max() ?? 0
        var found: [Int] = []
        for midi in 39...70 where notes.indices.contains(midi) && notes[midi] > top * 0.1 && notes[midi] > (before?[midi] ?? 0) * 1.25 {
            // Nebentöne und Obertöne eines schon gezählten Tons sind keine eigene Saite.
            if !found.contains(where: { [1, 12, 19, 24, 28, 31].contains(midi - $0) }) { found.append(midi) }
        }
        return found.count
    }
}
