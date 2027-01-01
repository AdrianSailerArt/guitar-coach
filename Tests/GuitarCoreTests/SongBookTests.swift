import XCTest
@testable import GuitarCore

final class SongBookTests: XCTestCase {
    private let rate = 48_000.0
    private var songs: [SingAlong] { SongBook.lessons.compactMap(\.singAlong) }

    /// Spielt ein ganzes Lied in den durchlaufenden Takt. `delay` nil lässt den Schlag aus.
    private func perform(_ song: SingAlong, voice: Float = 0, shape: (ChordShape) -> ChordShape = { $0 }, delay: (Int) -> Double?) -> PlaySession {
        var play = PlaySession(score: song.score, tempo: song.startTempo, latency: 0, startTime: 0, isSteady: true)
        let seconds = play.secondsPerBeat, zero = -play.beat(at: 0) * seconds
        var mix = [Float](repeating: 0, count: Int((zero + song.score.length * seconds + 1.5) * rate))
        let strums = song.score.steps.enumerated().compactMap { number, item in delay(number).map { (item.step, zero + item.start * seconds + $0) } }
        for (number, strum) in strums.enumerated() {
            guard case .chord(let chord) = strum.0 else { continue }
            let begin = Int(strum.1 * rate)
            let end = number + 1 < strums.count ? Int(strums[number + 1].1 * rate) + 1_440 : mix.count
            for (offset, sample) in Synth.strum(shape(chord).midis, sampleRate: rate, duration: 5).enumerated() where begin + offset < min(end, mix.count) { mix[begin + offset] += sample }
        }
        if voice > 0 {
            for tone in song.phrases.flatMap(\.tones) {
                let begin = Int((zero + tone.start * seconds) * rate), length = tone.beats * seconds * 0.95
                var phase = 0.0
                for offset in 0..<Int(length * rate) where begin + offset < mix.count {
                    let time = Double(offset) / rate
                    phase += 2 * .pi * Note.frequency(tone.midi) * (1 + 0.006 * sin(2 * .pi * 5.5 * time)) / rate
                    let sound = (1...10).reduce(0.0) { $0 + sin(phase * Double($1)) / Double($1) }
                    mix[begin + offset] += Float(sound * min(1, time / 0.06) * min(1, (length - time) / 0.05)) * 0.35 * voice
                }
            }
        }
        for frame in AudioAnalyzer(sampleRate: rate).process(mix, startTime: 0) { play.feed(frame) }
        return play
    }

    func testSongsAreComplete() {
        XCTAssertEqual(songs.count, 10)
        for song in songs {
            XCTAssertEqual(song.score.length.truncatingRemainder(dividingBy: Double(song.score.beatsPerBar)), 0, song.id)
            XCTAssertEqual(song.score.steps.first?.start, song.score.bars.first, song.id)
            for tone in song.phrases.flatMap(\.tones) {
                XCTAssertGreaterThan(tone.beats, 0, song.id)
                XCTAssertTrue((52...76).contains(tone.midi), "\(song.id) \(tone)")
            }
        }
    }

    /// Mindestens ein Drittel der gesungenen Zeit liegt auf Akkordtönen, sonst steht ein falscher Akkord da.
    func testMelodyFitsTheChords() {
        for song in songs {
            let tones = song.phrases.flatMap(\.tones)
            for item in song.score.steps {
                let sung = tones.filter { $0.start < item.start + item.beats && $0.start + $0.beats > item.start }
                // Der volle Griff: Dem kleinen G7 fehlt das D, das zum Akkord gehört.
                let classes = Chords.shape(item.step.label).pitchClasses
                let fitting = sung.filter { classes.contains($0.midi % 12) }.map(\.beats).reduce(0, +)
                XCTAssertGreaterThanOrEqual(fitting * 3, sung.map(\.beats).reduce(0, +), "\(song.id) Schlag \(item.start) \(item.step.label)")
            }
        }
    }

    func testEverySongIsPlayable() {
        for song in songs {
            let play = perform(song) { _ in 0 }
            XCTAssertTrue(play.isFinished, song.id)
            XCTAssertEqual(play.results.compactMap { $0 }.filter { $0.timing == .exact }.count, song.score.steps.count, song.id)
        }
    }

    func testSingingAlongStillCounts() {
        for song in songs { XCTAssertTrue(PlaySummary(perform(song, voice: 0.7) { _ in 0 }.results).isMostlyPlayed, song.id) }
    }

    func testSingingAloneIsNoStrum() {
        for song in songs { XCTAssertEqual(perform(song, voice: 0.7) { _ in nil }.results.compactMap { $0 }.count, 0, song.id) }
    }

    func testMissedStrumsDoNotStopTheSong() {
        let play = perform(songs[2]) { $0 == 4 || $0 == 5 ? nil : 0 }
        XCTAssertTrue(play.isFinished)
        XCTAssertEqual(play.results.enumerated().filter { $0.element == nil }.map(\.offset), [4, 5])
    }

    func testEarlyAndLateStrums() {
        let offsets = [0, -0.25, 0.25]
        let play = perform(songs[2]) { offsets[$0 % 3] }
        XCTAssertEqual(play.results.map { $0?.timing }, play.results.indices.map { [Timing.exact, .early, .late][$0 % 3] })
    }

    /// Im durchlaufenden Takt zählt nur der Schlag.
    func testWrongChordStillCounts() {
        let play = perform(songs[3], shape: { _ in Chords.shape("A") }) { _ in 0 }
        XCTAssertTrue(PlaySummary(play.results).isMostlyPlayed)
    }

    func testCountInFitsTheBar() {
        let start = { (id: String) -> Double in
            let song = self.songs.first { $0.id == id }!
            return PlaySession(score: song.score, tempo: 60, latency: 0, startTime: 0, isSteady: true).beat(at: 0)
        }
        XCTAssertEqual(start("b-jakob"), -4)
        XCTAssertEqual(start("b-augustin"), -3)
        // Drei Schläge und dann zwei bis zum Auftakt auf der Drei.
        XCTAssertEqual(start("b-grace"), -5)
        XCTAssertEqual(start("b-saints"), -5)
    }

    func testHintsOnlyNameKnownChords() {
        var known: Set<String> = []
        for lesson in Course.levels.flatMap(\.lessons) {
            for case .chord(let shape) in lesson.score?.steps.map(\.step) ?? [] { known.insert(shape.id) }
            for song in SongBook.songs(after: lesson.id).compactMap(\.singAlong) {
                XCTAssertTrue(song.shapes.allSatisfy { known.contains($0.id) }, "\(song.id) nach \(lesson.id)")
            }
        }
        XCTAssertTrue(songs.allSatisfy { song in Course.levels.flatMap(\.lessons).contains { $0.id == song.after } })
    }

    func testMelodyAndChordsSoundTogether() {
        let song = songs.first { $0.id == "b-grace" }!
        let audio = ExampleAudio.render(song, tempo: 75, sampleRate: 8_000)
        XCTAssertGreaterThan(Double(audio.count) / 8_000, song.score.length * 60 / 75)
        XCTAssertLessThan(audio.map(abs).max() ?? 0, 1.5)
    }

    /// Jeder eingetragene Text muss Zeile für Zeile zur Melodie passen.
    func testLyricsFitTheMelody() {
        for song in songs {
            guard let words = Lyrics.texts[song.id] else { return XCTFail("\(song.id) fehlt in Lyrics") }
            for language in [Language.de, .en] {
                Language.current = language
                guard !words.text.isEmpty else { continue }
                XCTAssertNotNil(Lyrics.parse(words.text, phrases: song.phrases), "\(song.id) \(language): gebraucht werden \(song.phrases.map(\.tones.count)) Silben")
            }
        }
        Language.current = .de
    }

    func testLyricsNotation() {
        let phrases = SingAlong(id: "x", after: "", tempo: 60, chords: "C C", melody: "C4 C4 C4 C4\nC4 C4:3").phrases
        XCTAssertEqual(Lyrics.parse("La-la _ la~la\nla la", phrases: phrases), [["La-", "la", "", "la la"], ["la", "la"]])
        XCTAssertNil(Lyrics.parse("La-la la\nla la", phrases: phrases))
    }
}
