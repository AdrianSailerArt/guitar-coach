import Accelerate

public struct Pitch: Sendable, Equatable {
    public let frequency: Double
    /// 0…1, wie eindeutig das Signal periodisch ist.
    public let clarity: Double

    public init(frequency: Double, clarity: Double) {
        self.frequency = frequency
        self.clarity = clarity
    }

    public var midi: Int { Int(Note.midiValue(frequency).rounded()) }

    public func cents(to midi: Int) -> Double { (Note.midiValue(frequency) - Double(midi)) * 100 }
}

/// Grundtonerkennung nach dem YIN-Verfahren.
public struct PitchDetector: Sendable {
    public let sampleRate: Double
    public let windowSize: Int
    private let minLag: Int
    private let maxLag: Int

    public init(sampleRate: Double) {
        self.sampleRate = sampleRate
        minLag = Int(sampleRate / 1200)
        maxLag = Int(sampleRate / 60)
        windowSize = maxLag * 4
    }

    public func detect(_ samples: [Float]) -> Pitch? {
        guard samples.count >= windowSize else { return nil }
        let start = samples.count - windowSize
        let length = vDSP_Length(windowSize - maxLag - 1)
        var normalized = [Double](repeating: 1, count: maxLag + 2)

        samples.withUnsafeBufferPointer { buffer in
            guard let base = buffer.baseAddress?.advanced(by: start) else { return }
            var sum = 0.0
            for lag in 1...(maxLag + 1) {
                var distance: Float = 0
                vDSP_distancesq(base, 1, base + lag, 1, &distance, length)
                sum += Double(distance)
                normalized[lag] = sum > 0 ? Double(distance) * Double(lag) / sum : 1
            }
        }

        guard var lag = (minLag...maxLag).first(where: { normalized[$0] < 0.15 }) else { return nil }
        while lag < maxLag, normalized[lag + 1] < normalized[lag] { lag += 1 }

        let (left, center, right) = (normalized[lag - 1], normalized[lag], normalized[lag + 1])
        let curvature = left - 2 * center + right
        let shift = curvature > 0 ? max(-0.5, min(0.5, (left - right) / (2 * curvature))) : 0
        return Pitch(frequency: sampleRate / (Double(lag) + shift), clarity: 1 - center)
    }
}
