import Foundation

/// Gezupfte Saite nach Karplus-Strong, zum Vorspielen und für Tests.
public enum Synth {
    public static func pluck(midi: Int, sampleRate: Double, duration: Double, detuneCents: Double = 0) -> [Float] {
        let frequency = Note.frequency(midi) * pow(2, detuneCents / 1200)
        let period = sampleRate / frequency - 0.5
        let length = Int(period - 0.3)
        let fraction = period - Double(length)
        let coefficient = Float((1 - fraction) / (1 + fraction))
        var seed = UInt64(midi) &* 7919 &+ 17
        var previousNoise: Float = 0
        var line = (0..<length).map { _ -> Float in
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            let noise = Float(seed >> 40) / Float(1 << 23) - 1
            previousNoise = 0.5 * noise + 0.5 * previousNoise
            return previousNoise
        }
        let mean = line.reduce(0, +) / Float(length)
        line = line.map { $0 - mean }

        var index = 0
        var lastSample: Float = 0
        var allpassInput: Float = 0
        var allpassOutput: Float = 0
        return (0..<Int(duration * sampleRate)).map { _ in
            let sample = line[index]
            let filtered = 0.498 * (sample + lastSample)
            lastSample = sample
            let output = coefficient * filtered + allpassInput - coefficient * allpassOutput
            allpassInput = filtered
            allpassOutput = output
            line[index] = output
            index = (index + 1) % length
            return sample
        }
    }

    /// Mehrere Töne, leicht versetzt wie bei einem Abschlag.
    public static func strum(_ midis: [Int], sampleRate: Double, duration: Double) -> [Float] {
        var mix = [Float](repeating: 0, count: Int(duration * sampleRate))
        for (index, midi) in midis.enumerated() {
            let offset = Int(Double(index) * 0.012 * sampleRate)
            for (position, sample) in pluck(midi: midi, sampleRate: sampleRate, duration: duration).enumerated()
            where position + offset < mix.count {
                mix[position + offset] += sample * 0.35
            }
        }
        return mix
    }
}
