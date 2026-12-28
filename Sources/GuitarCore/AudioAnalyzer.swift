import Accelerate

public struct AnalysisFrame: Sendable {
    public let level: Double
    public let pitch: Pitch?
    /// Stärke der Grundtöne je MIDI-Ton.
    public let notes: [Double]?

    /// Zeitpunkt am Ende des Abschnitts, in Sekunden der Audiouhr.
    public let time: Double
    /// Anschläge in diesem Abschnitt.
    public let onsets: [Double]

    public init(level: Double, pitch: Pitch?, notes: [Double]?, time: Double = 0, onsets: [Double] = []) {
        self.time = time
        self.onsets = onsets
        self.level = level
        self.pitch = pitch
        self.notes = notes
    }

    public static let silence = AnalysisFrame(level: 0, pitch: nil, notes: nil)
    /// Darunter gilt das Signal als Stille.
    public static let minimumLevel = 0.002
}

/// Nimmt Audio in beliebig großen Stücken an und liefert etwa 23 Auswertungen pro Sekunde.
/// Nicht threadsicher: immer von derselben Queue aufrufen.
public final class AudioAnalyzer {
    private let pitchDetector: PitchDetector
    private let chordAnalyzer: ChordAnalyzer
    private let hop: Int
    private var history: [Float]
    private var pending: [Float] = []
    private var pendingStart = 0.0
    private let sampleRate: Double
    private var onsetDetector: OnsetDetector

    public init(sampleRate: Double) {
        self.sampleRate = sampleRate
        onsetDetector = OnsetDetector(sampleRate: sampleRate)
        pitchDetector = PitchDetector(sampleRate: sampleRate)
        chordAnalyzer = ChordAnalyzer(sampleRate: sampleRate)
        hop = Int(sampleRate / 23)
        history = [Float](repeating: 0, count: max(chordAnalyzer.size, pitchDetector.windowSize))
    }

    /// `startTime` ist der Aufnahmezeitpunkt des ersten Samples. Ohne Angabe läuft die Zeit ab null weiter.
    public func process(_ samples: [Float], startTime: Double? = nil) -> [AnalysisFrame] {
        if let startTime { pendingStart = startTime - Double(pending.count) / sampleRate }
        pending += samples
        var frames: [AnalysisFrame] = []
        while pending.count >= hop {
            let chunk = Array(pending.prefix(hop))
            pending.removeFirst(hop)
            pendingStart += Double(hop) / sampleRate
            let onsets = onsetDetector.process(chunk, endTime: pendingStart)
            history.removeFirst(hop)
            history += chunk
            let level = Double(vDSP.rootMeanSquare(chunk))
            frames.append(level < AnalysisFrame.minimumLevel
                ? AnalysisFrame(level: level, pitch: nil, notes: nil, time: pendingStart)
                : AnalysisFrame(level: level, pitch: pitchDetector.detect(history), notes: chordAnalyzer.notes(history),
                                time: pendingStart, onsets: onsets))
        }
        return frames
    }
}
