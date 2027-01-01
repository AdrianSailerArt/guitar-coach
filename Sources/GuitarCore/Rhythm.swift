import Foundation

/// Ein Schritt mit Platz auf der Zeitachse, gemessen in Schlägen.
public struct TimedStep: Sendable {
    public let step: PracticeStep
    public let start: Double
    public let beats: Double

    public init(step: PracticeStep, start: Double, beats: Double) {
        self.step = step
        self.start = start
        self.beats = beats
    }
}

public struct Score: Sendable {
    public let steps: [TimedStep]
    public let beatsPerBar: Int
    /// Beginn jedes Takts, aufsteigend. Ein Auftakt liegt davor.
    public let bars: [Double]
    public let length: Double

    /// Für Songs mit Pausen und wechselnden Taktarten.
    init(timed steps: [TimedStep], bars: [Double], length: Double, beatsPerBar: Int = 4) {
        self.steps = steps
        self.bars = bars
        self.length = length
        self.beatsPerBar = beatsPerBar
    }

    public init(_ steps: [PracticeStep], beats: [Double], beatsPerBar: Int = 4, pickup: Double = 0) {
        precondition(steps.count == beats.count, "\(steps.count) Schritte, aber \(beats.count) Notenlängen")
        var start = 0.0
        self.steps = zip(steps, beats).map { step, length in
            defer { start += length }
            return TimedStep(step: step, start: start, beats: length)
        }
        self.beatsPerBar = beatsPerBar
        length = start
        bars = Array(stride(from: pickup, to: start, by: Double(beatsPerBar)))
    }

    /// Welcher Schlag im Takt gerade läuft. Vor dem Start und in Auftakten zählt der erste Takt rückwärts.
    public func count(at beat: Double) -> (active: Int, total: Int) {
        let next = bars.firstIndex { $0 > beat + 0.000_1 } ?? bars.count
        let first = bars.first ?? 0
        let current = next > 0 ? bars[next - 1] : first
        let end = next > 0 ? (next < bars.count ? bars[next] : max(length, current + 1)) : (bars.count > 1 ? bars[1] : length)
        let total = max(1, Int((next > 0 ? end - current : end - first).rounded(.up)))
        let position = Int((beat - current + 0.000_1).rounded(.down))
        return (((position % total) + total) % total, total)
    }
}

extension Lesson {
    /// Melodien im echten Rhythmus, sonst Viertel für Töne und ein Takt je Akkord.
    public var score: Score? {
        if let song { return song.score() }
        if let singAlong { return singAlong.score }
        guard case .practice(let steps) = exercise else { return nil }
        if let beats { return Score(steps, beats: beats) }
        switch id {
        case "1-ode":
            let phrase = [Double](repeating: 1, count: 12) + [1.5, 0.5, 2]
            return Score(steps, beats: phrase + phrase)
        case "2-augustin":
            return Score(steps, beats: steps.map { _ in 3 }, beatsPerBar: 3)
        case "3-jakob":
            let run = [0.5, 0.5, 0.5, 0.5, 1, 1]
            return Score(steps, beats: [Double](repeating: 1, count: 8) + [1, 1, 2, 1, 1, 2] + run + run + [1, 1, 2, 1, 1, 2])
        case "3-greensleeves":
            let bars = [2, 1, 1.5, 0.5, 1]
            return Score(steps, beats: [1] + bars + bars + bars + [2, 1, 3], beatsPerBar: 3, pickup: 1)
        case "r-riff", "r-riff-a", "r-solo", "m-tritone":
            return Score(steps, beats: [Double](repeating: 0.5, count: 15) + [4.5])
        case "r-three":
            return Score(steps, beats: steps.indices.map { $0 % 3 == 0 ? 4 : 2 })
        case "r-boogie", "r-punk", "m-chromatic":
            return Score(steps, beats: steps.map { _ in 2 })
        case "r-rising-sun":
            return Score(steps, beats: steps.indices.map { $0 == 6 || $0 == steps.count - 1 ? 6 : 3 }, beatsPerBar: 3)
        case "r-sailor":
            let line = [1, 0.5, 0.5, 1, 0.5, 0.5, 1, 1, 1, 1]
            return Score(steps, beats: line + line + line + [1, 1, 1, 1, 2, 2])
        case "r-ballad":
            return Score(steps, beats: steps.map { _ in 0.5 })
        case "m-gallop":
            return Score(steps, beats: steps.indices.map { $0 % 3 == 0 ? 1 : 0.5 })
        case "m-king":
            let run = [Double](repeating: 0.5, count: 6)
            return Score(steps, beats: run + [1, 0.5, 0.5, 1, 0.5, 0.5, 1] + run + [0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 2])
        case "m-toccata":
            return Score(steps, beats: [0.5, 0.5, 3, 0.5, 0.5, 0.5, 0.5, 0.5, 1.5, 0.5, 0.5, 3, 1, 1, 1, 5])
        case "m-fifth":
            return Score(steps, beats: steps.indices.map { $0 % 4 == 3 ? 2.5 : 0.5 }, pickup: 1.5)
        case "m-elise":
            let run = [Double](repeating: 0.5, count: 6)
            let bar = [1.5, 0.5, 0.5, 0.5]
            return Score(steps, beats: [0.5, 0.5] + run + bar + bar + bar + run + bar + bar + [2], beatsPerBar: 3, pickup: 1)
        case "m-neoclassic":
            return Score(steps, beats: [Double](repeating: 0.5, count: 21) + [1.5], beatsPerBar: 3)
        case "m-chug":
            return Score(steps, beats: steps.indices.map { [0.5, 0.5, 1, 2][$0 % 4] })
        default:
            return Score(steps, beats: steps.map { if case .chord = $0 { 4 } else { 1 } })
        }
    }
}
