import Foundation

/// Ein Schritt mit Platz auf der Zeitachse, gemessen in Schlägen.
public struct TimedStep: Sendable {
    public let step: PracticeStep
    public let start: Double
    public let beats: Double
}

public struct Score: Sendable {
    public let steps: [TimedStep]
    public let beatsPerBar: Int
    /// Schläge vor dem ersten vollen Takt.
    public let pickup: Double

    public init(_ steps: [PracticeStep], beats: [Double], beatsPerBar: Int = 4, pickup: Double = 0) {
        precondition(steps.count == beats.count, "\(steps.count) Schritte, aber \(beats.count) Notenlängen")
        var start = 0.0
        self.steps = zip(steps, beats).map { step, length in
            defer { start += length }
            return TimedStep(step: step, start: start, beats: length)
        }
        self.beatsPerBar = beatsPerBar
        self.pickup = pickup
    }

    public var length: Double { steps.last.map { $0.start + $0.beats } ?? 0 }
}

extension Lesson {
    /// Melodien im echten Rhythmus, sonst Viertel für Töne und ein Takt je Akkord.
    public var score: Score? {
        guard case .practice(let steps) = exercise else { return nil }
        switch id {
        case "1-ode":
            let phrase = [Double](repeating: 1, count: 12) + [1.5, 0.5, 2]
            return Score(steps, beats: phrase + phrase)
        case "3-jakob":
            let run = [0.5, 0.5, 0.5, 0.5, 1, 1]
            return Score(steps, beats: [Double](repeating: 1, count: 8) + [1, 1, 2, 1, 1, 2] + run + run + [1, 1, 2, 1, 1, 2])
        case "3-greensleeves":
            let bars = [2, 1, 1.5, 0.5, 1]
            return Score(steps, beats: [1] + bars + bars + bars + [2, 1, 3], beatsPerBar: 3, pickup: 1)
        default:
            return Score(steps, beats: steps.map { if case .chord = $0 { 4 } else { 1 } })
        }
    }
}
