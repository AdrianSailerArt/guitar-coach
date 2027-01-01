import Accelerate

/// Findet mehrere gleichzeitig klingende Grundtöne in einem Klangfenster.
public final class ChordAnalyzer {
    static let highestNote = 70
    public let sampleRate: Double
    public let size: Int
    private let log2Size: vDSP_Length
    private let setup: FFTSetup
    private let window: [Float]

    public init(sampleRate: Double) {
        self.sampleRate = sampleRate
        log2Size = vDSP_Length((log2(sampleRate * 0.3)).rounded(.up))
        size = 1 << Int(log2Size)
        guard let setup = vDSP_create_fftsetup(log2Size, FFTRadix(kFFTRadix2)) else {
            preconditionFailure("FFT konnte nicht angelegt werden")
        }
        self.setup = setup
        window = vDSP.window(ofType: Float.self, usingSequence: .hanningDenormalized, count: size, isHalfWindow: false)
    }

    deinit { vDSP_destroy_fftsetup(setup) }

    public func notes(_ samples: [Float]) -> [Double]? {
        guard samples.count >= size else { return nil }
        let input = vDSP.multiply(samples.suffix(size), window)
        let half = size / 2
        var real = [Float](repeating: 0, count: half)
        var imaginary = [Float](repeating: 0, count: half)
        var magnitudes = [Float](repeating: 0, count: half)

        real.withUnsafeMutableBufferPointer { realBuffer in
            imaginary.withUnsafeMutableBufferPointer { imaginaryBuffer in
                var split = DSPSplitComplex(realp: realBuffer.baseAddress!, imagp: imaginaryBuffer.baseAddress!)
                input.withUnsafeBytes { raw in
                    vDSP_ctoz(raw.bindMemory(to: DSPComplex.self).baseAddress!, 2, &split, 1, vDSP_Length(half))
                }
                vDSP_fft_zrip(setup, &split, 1, log2Size, FFTDirection(FFT_FORWARD))
                vDSP_zvabs(&split, 1, &magnitudes, 1, vDSP_Length(half))
            }
        }

        // Nur Spektralspitzen zählen, sonst verschmieren tiefe Töne in ihre Nachbarn.
        let binWidth = sampleRate / Double(size)
        let bins = max(2, Int(75 / binWidth))...Int(1400 / binWidth)
        guard let loudest = magnitudes[bins].max(), loudest > 0 else { return nil }
        var peaks = [Double](repeating: 0, count: 128)
        for bin in bins where magnitudes[bin] > loudest * 0.01
            && magnitudes[bin] >= magnitudes[bin - 1] && magnitudes[bin] > magnitudes[bin + 1] {
            let (left, center, right) = (Double(magnitudes[bin - 1]), Double(magnitudes[bin]), Double(magnitudes[bin + 1]))
            let curvature = left - 2 * center + right
            let shift = curvature < 0 ? (left - right) / (2 * curvature) : 0
            let midi = Note.midiValue((Double(bin) + shift) * binWidth)
            let nearest = Int(midi.rounded())
            guard abs(midi - Double(nearest)) < 0.4 else { continue }
            peaks[nearest] = max(peaks[nearest], center)
        }
        return Self.fundamentals(peaks)
    }

    /// Stärke je MIDI-Ton, ohne das, was sich als Oberton tieferer Töne erklären lässt.
    /// Sonst enthielte jedes E schon H (3. Teilton), Gis (5.) und D (7.).
    static func fundamentals(_ peaks: [Double]) -> [Double] {
        let overtones = [(12, 0.5), (19, 1.0), (24, 0.8), (28, 0.8), (31, 0.7), (34, 0.7), (36, 0.6)]
        var notes = [Double](repeating: 0, count: peaks.count)
        for midi in 39...highestNote where peaks[midi] > 0 {
            let explained = overtones.reduce(0.0) { result, overtone in
                let base = midi - overtone.0
                guard base >= 39, peaks[base] > 0 else { return result }
                // Kleine Mikrofone schwächen tiefe Grundtöne, dann zählt deren Oktave.
                return result + max(peaks[base], overtone.0 > 12 ? peaks[base + 12] * 0.7 : 0) * overtone.1
            }
            notes[midi] = max(0, peaks[midi] - explained).squareRoot()
        }
        return notes
    }
}

public struct ChordMatch: Sendable, Equatable {
    public let isMatch: Bool
    public let score: Double
    /// Akkordtöne, die kaum zu hören sind.
    public let missing: [Int]
}

public enum ChordMatcher {
    static func normalize(_ values: [Double]) -> [Double] {
        let length = values.reduce(0) { $0 + $1 * $1 }.squareRoot()
        return length > 0 ? values.map { $0 / length } : values
    }

    /// Kosinus-Ähnlichkeit mit einem Akkord, dessen Töne alle gleich stark klingen.
    static func similarity(_ chroma: [Double], _ shape: ChordShape) -> Double {
        let classes = shape.pitchClasses
        return classes.reduce(0) { $0 + chroma[$1] } / Double(classes.count).squareRoot()
    }

    public static func match(_ notes: [Double], target: ChordShape) -> ChordMatch {
        // Obertöne eines Einzeltons liegen höher als die gegriffenen Töne, deshalb zählt die Oktave.
        let strongest = notes.max() ?? 0
        // Tiefere Oktaven zählen bei vollen Akkorden mit: Wer mehr Saiten trifft, spielt denselben Akkord.
        let octaves = target.isPartial ? [0] : [0, 12, 24]
        let audible = Set(target.midis.filter { midi in octaves.contains { notes[midi - $0] >= strongest * 0.2 } }.map { $0 % 12 })
        // Höhere Töne wertet die Analyse nicht aus, sie dürfen nicht als fehlend gelten.
        let expected = Set(target.midis.filter { $0 <= ChordAnalyzer.highestNote }.map { $0 % 12 })
        let missing = expected.subtracting(audible).sorted()

        if target.isPartial {
            // Zweiklänge stecken in vielen Akkorden, ein Vergleich hilft nicht. Hier zählt, dass in der Lage nichts
            // Fremdes klingt, etwa eine Terz. Bis eine Sexte darüber, weiter oben liegen Obertöne.
            let foreign = notes.enumerated()
                .filter { $0.offset <= (target.midis.max() ?? 0) + 9 && !target.pitchClasses.contains($0.offset % 12) }
                .map(\.element).max() ?? 0
            let purity = strongest > 0 ? 1 - foreign / strongest : 0
            return ChordMatch(isMatch: missing.isEmpty && purity >= 0.8, score: purity, missing: missing)
        }

        let chroma = normalize((0..<12).map { pitchClass in
            stride(from: pitchClass, to: notes.count, by: 12).map { notes[$0] }.max() ?? 0
        })
        // Wer beim kleinen G7 alle Saiten trifft, spielt das volle G7. Auch das ist richtig.
        let name = target.name
        let score = Chords.all
            .filter { !$0.isPartial && $0.name == name && $0.pitchClasses.isSuperset(of: target.pitchClasses) }
            .map { similarity(chroma, $0) }
            .reduce(similarity(chroma, target), max)
        let bestRival = Chords.all
            .filter { !$0.isPartial && $0.pitchClasses != target.pitchClasses && $0.name != name }
            .map { similarity(chroma, $0) }
            .max() ?? 0
        return ChordMatch(isMatch: score >= 0.8 && score >= bestRival && missing.isEmpty, score: score, missing: missing)
    }
}
