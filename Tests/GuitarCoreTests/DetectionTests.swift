import XCTest
@testable import GuitarCore

final class DetectionTests: XCTestCase {
    private func frames(_ audio: [Float], rate: Double = 48_000) -> [AnalysisFrame] {
        let analyzer = AudioAnalyzer(sampleRate: rate)
        // Ungerade Blockgröße wie bei echter Hardware.
        return stride(from: 0, to: audio.count, by: 4_801).flatMap {
            analyzer.process(Array(audio[$0..<min($0 + 4_801, audio.count)]))
        }
    }

    private func noise(_ count: Int, level: Float) -> [Float] {
        var generator = SystemRandomNumberGenerator()
        return (0..<count).map { _ in Float.random(in: -level...level, using: &generator) }
    }

    func testEveryFretIsRecognised() throws {
        for rate in [44_100.0, 48_000, 96_000] {
            let detector = PitchDetector(sampleRate: rate)
            for midi in 40...79 {
                let pitch = try XCTUnwrap(detector.detect(Synth.pluck(midi: midi, sampleRate: rate, duration: 0.5)), "\(midi) @\(rate)")
                XCTAssertEqual(pitch.midi, midi, "@\(rate)")
                XCTAssertEqual(pitch.cents(to: midi), 0, accuracy: 5, "\(midi) @\(rate)")
            }
        }
    }

    func testDetuningIsMeasured() throws {
        let detector = PitchDetector(sampleRate: 48_000)
        for midi in Guitar.openStrings {
            for cents in [-30.0, -12, 12, 30] {
                let pitch = try XCTUnwrap(detector.detect(Synth.pluck(midi: midi, sampleRate: 48_000, duration: 0.5, detuneCents: cents)))
                XCTAssertEqual(pitch.cents(to: midi), cents, accuracy: 5)
            }
        }
    }

    /// Eingebaute Mikrofone geben den Grundton der tiefen E-Saite nur schwach wieder.
    func testWeakFundamentalWithNoise() throws {
        let base = Note.frequency(40)
        let hiss = noise(24_000, level: 0.01)
        let audio = (0..<24_000).map { index -> Float in
            let time = Double(index) / 48_000
            return Float([0.02, 0.1, 0.08, 0.05].enumerated().reduce(0.0) {
                $0 + $1.element * sin(2 * .pi * base * Double($1.offset + 1) * time)
            }) + hiss[index]
        }
        XCTAssertEqual(PitchDetector(sampleRate: 48_000).detect(audio)?.midi, 40)
    }

    func testNoiseAndSilenceGiveNoPitch() {
        XCTAssertTrue(frames(noise(96_000, level: 0.1)).allSatisfy { $0.pitch == nil })
        XCTAssertTrue(frames([Float](repeating: 0, count: 48_000)).allSatisfy { $0.pitch == nil && $0.notes == nil })
    }

    private func strum(_ midis: [Int]) -> [AnalysisFrame] {
        frames(Synth.strum(midis, sampleRate: 48_000, duration: 1.5))
    }

    private func accepts(_ frames: [AnalysisFrame], _ target: ChordShape) -> Bool {
        var session = PracticeSession(steps: [.chord(target)])
        frames.forEach { session.feed($0) }
        return session.isFinished
    }

    func testEveryChordIsAccepted() {
        for shape in Chords.all { XCTAssertTrue(accepts(strum(shape.midis), shape), shape.id) }
    }

    func testSmallFCountsAsF() {
        XCTAssertTrue(accepts(strum([53, 57, 60, 65]), Chords.shape("F")))
    }

    /// Eine Saite zu viel ist am Anfang normal und bleibt derselbe Akkord.
    func testFullChordCountsAsItsSmallShape() {
        for (small, full) in [("C-3", "C"), ("C-4", "C"), ("G7-1", "G7"), ("Em-4", "Em")] {
            XCTAssertTrue(accepts(strum(Chords.shape(full).midis), Chords.shape(small)), small)
        }
        XCTAssertFalse(accepts(strum(Chords.shape("G7-1").midis), Chords.shape("G7")))
    }

    /// Derselbe Akkord in einer anderen Lage oder mit weniger Saiten, etwa „G7 (3. Lage)“.
    private func isSameChord(_ one: ChordShape, _ other: ChordShape) -> Bool {
        one.name.split(separator: " ").first == other.name.split(separator: " ").first
    }

    func testWrongChordsAreRejected() {
        var confusions: [String] = []
        for played in Chords.all {
            let audio = strum(played.midis)
            for target in Chords.all where played.pitchClasses != target.pitchClasses && !isSameChord(played, target) && accepts(audio, target) {
                confusions.append("\(played.id) als \(target.id)")
            }
        }
        XCTAssertEqual(confusions, [])
    }

    func testSingleNoteIsNoChord() {
        for midi in 40...64 {
            let audio = strum([midi])
            for target in Chords.all { XCTAssertFalse(accepts(audio, target), "\(midi) als \(target.id)") }
        }
    }
}
