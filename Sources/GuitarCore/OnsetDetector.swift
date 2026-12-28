import Accelerate

/// Findet den Zeitpunkt eines Anschlags auf etwa 5 ms genau, unabhängig von der langsameren Tonhöhenerkennung.
struct OnsetDetector {
    private let hop: Int
    private let sampleRate: Double
    private var pending: [Float] = []
    private var previousSample: Float = 0
    /// Energie der letzten 5-ms-Blöcke, neuester zuletzt.
    private var energies = [Double](repeating: 0, count: 12)
    private var lastOnset = -Double.infinity

    init(sampleRate: Double) {
        self.sampleRate = sampleRate
        hop = Int(sampleRate / 200)
    }

    /// `endTime` ist der Zeitpunkt direkt nach dem letzten Sample.
    mutating func process(_ samples: [Float], endTime: Double) -> [Double] {
        pending += samples
        var onsets: [Double] = []
        while pending.count >= hop {
            // Die Ableitung betont das helle Anschlaggeräusch gegenüber ausklingenden Saiten.
            var energy = 0.0
            for sample in pending.prefix(hop) {
                let difference = Double(sample - previousSample)
                energy += difference * difference
                previousSample = sample
            }
            pending.removeFirst(hop)
            energies.removeFirst()
            energies.append(energy / Double(hop))

            // 15-ms-Fenster überdecken auch eine Schwingung der tiefen E-Saite.
            let level = { [energies] (end: Int) in (energies[(end - 2)...end].reduce(0, +) / 3).squareRoot() }
            let before = (4...8).map(level).max() ?? 0
            let time = endTime - Double(pending.count + hop) / sampleRate
            if level(11) > max(before, 0.0003) * 1.5, time - lastOnset > 0.1 {
                lastOnset = time
                onsets.append(time)
            }
        }
        return onsets
    }
}
