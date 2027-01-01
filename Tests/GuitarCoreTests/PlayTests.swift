import XCTest
@testable import GuitarCore

final class PlayTests: XCTestCase {
    private let rate = 48_000.0

    /// Spielt in einem geschlossenen Kreis mit: Sobald ein Schritt dran ist, wird er mit Versatz angeschlagen.
    private func perform(_ score: Score, tempo: Double = 60, latency: Double = 0, micDelay: Double = 0,
                         wrongFirst: Bool = false, offset: (Int) -> Double) -> PlaySession {
        var session = PlaySession(score: score, tempo: tempo, latency: latency, startTime: 10)
        let analyzer = AudioAnalyzer(sampleRate: rate)
        let block = 1_024
        var sample = 0
        var planned = -1
        // Alte Töne klingen unter dem neuen kurz weiter.
        var voices: [(start: Int, audio: [Float])] = []
        while !session.isFinished, Double(sample) / rate < 200 {
            if session.index != planned, let step = session.current, let due = session.dueTime {
                planned = session.index
                let midis = step.step.positions.map(\.midi)
                let render = { (tones: [Int]) in
                    tones.count == 1 ? Synth.pluck(midi: tones[0], sampleRate: self.rate, duration: 4).map { $0 * 0.6 }
                        : Synth.strum(tones, sampleRate: self.rate, duration: 5)
                }
                let start = max(sample, Int((due - 10 + micDelay + offset(planned)) * rate))
                if wrongFirst { voices.append((start - Int(0.5 * rate), render(midis.map { $0 + 1 }))) }
                voices.append((start, render(midis)))
            }
            let mix = (sample..<sample + block).map { position -> Float in
                guard let active = voices.lastIndex(where: { $0.start <= position }) else { return 0 }
                let voice = voices[active]
                let local = position - voice.start
                var value = local < voice.audio.count ? voice.audio[local] : 0
                if active > 0, local < 1_440 {
                    let old = voices[active - 1]
                    let oldLocal = position - old.start
                    if oldLocal >= 0, oldLocal < old.audio.count { value += old.audio[oldLocal] * Float(1_440 - local) / 1_440 }
                }
                return value
            }
            analyzer.process(mix, startTime: 10 + Double(sample) / rate).forEach { session.feed($0) }
            sample += block
        }
        return session
    }

    private func score(_ id: String) throws -> Score {
        try XCTUnwrap(Course.lessons.first { $0.id == id }?.score)
    }

    private func check(_ level: Level, tempo: Double, file: StaticString = #filePath, line: UInt = #line) {
        for lesson in level.lessons {
            guard let score = lesson.score else { continue }
            let session = perform(score, tempo: tempo) { _ in 0 }
            XCTAssertTrue(session.isFinished, "\(lesson.id): \(session.index)/\(score.steps.count) \(session.feedback)", file: file, line: line)
            let missed = session.results.enumerated().filter { $0.element?.timing != .exact }.map { "\($0.offset): \(String(describing: $0.element))" }
            XCTAssertEqual(missed, [], lesson.id, file: file, line: line)
        }
    }

    func testLevel0OnTime() { check(Course.levels[0], tempo: 60) }
    func testLevel1OnTime() { check(Course.levels[1], tempo: 60) }
    func testLevel2OnTime() { check(Course.levels[2], tempo: 60) }
    func testLevel3OnTime() { check(Course.levels[3], tempo: 60) }
    func testLevel4OnTime() { check(Course.levels[4], tempo: 60) }
    func testLevel5OnTime() { check(Course.levels[5], tempo: 60) }
    func testLevel6OnTime() { check(Course.levels[6], tempo: 60) }
    func testRockOnTime() { check(Course.rock, tempo: 60) }
    func testMetalOnTime() { check(Course.metal, tempo: 60) }
    func testMetalFast() { check(Course.metal, tempo: 100) }
    /// Songs abschnittsweise, im Anfangstempo und im Originaltempo.
    private func check(song id: String, tempo: Double? = nil, file: StaticString = #filePath, line: UInt = #line) throws {
        let song = try XCTUnwrap(MetalSongs.all.first { $0.id == id })
        for (index, section) in song.sections.enumerated() {
            XCTAssertTrue(section.bars.allSatisfy { $0 == 4 }, "\(section.title) \(section.bars)", file: file, line: line)
            let score = song.score(section: index)
            let session = perform(score, tempo: tempo ?? song.startTempo) { _ in 0 }
            let exact = session.results.filter { $0?.timing == .exact }.count
            XCTAssertEqual(exact, score.steps.count, "\(id) \(section.title): \(session.index)/\(score.steps.count) \(session.feedback)", file: file, line: line)
        }
    }

    func testDoomSong() throws { try check(song: "s-doom") }
    func testHeavySong() throws { try check(song: "s-heavy") }
    func testPowerSong() throws { try check(song: "s-power") }
    func testThrashSong() throws { try check(song: "s-thrash") }
    func testDoomSongOriginalTempo() throws { try check(song: "s-doom", tempo: 60) }
    func testHeavySongOriginalTempo() throws { try check(song: "s-heavy", tempo: 120) }
    func testPowerSongOriginalTempo() throws { try check(song: "s-power", tempo: 130) }
    func testThrashSongOriginalTempo() throws { try check(song: "s-thrash", tempo: 140) }
    func testRockFast() { check(Course.rock, tempo: 100) }
    func testLevel1Fast() { check(Course.levels[1], tempo: 100) }
    func testLevel3Fast() { check(Course.levels[3], tempo: 100) }

    func testExtraBarsAreComplete() throws {
        for lesson in Course.extras.flatMap(\.lessons) {
            let score = try XCTUnwrap(lesson.score)
            XCTAssertEqual(score.length.truncatingRemainder(dividingBy: Double(score.beatsPerBar)), 0, lesson.id)
        }
    }

    func testEarlyExactLateNotes() throws {
        let offsets = [0.0, -0.2, 0.2, 0.05, -0.05]
        let session = perform(try score("1-open")) { offsets[$0 % 5] }
        let expected: [Timing] = [.exact, .early, .late, .exact, .exact]
        XCTAssertEqual(session.results.map { $0?.timing }, session.results.indices.map { expected[$0 % 5] })
        for (index, result) in session.results.enumerated() {
            XCTAssertEqual(try XCTUnwrap(result).offset, offsets[index % 5], accuracy: 0.025, "\(index)")
        }
    }

    func testEarlyExactLateChords() throws {
        let offsets = [0.0, -0.3, 0.3]
        let session = perform(try score("2-g-c")) { offsets[$0 % 3] }
        let expected: [Timing] = [.exact, .early, .late]
        XCTAssertEqual(session.results.map { $0?.timing }, session.results.indices.map { expected[$0 % 3] })
    }

    func testWaitsAndContinuesFromTheStrike() throws {
        let session = perform(try score("1-open")) { $0 == 3 ? 2.5 : 0 }
        XCTAssertEqual(try XCTUnwrap(session.results[3]).offset, 2.5, accuracy: 0.03)
        XCTAssertEqual(session.results.filter { $0?.timing == .exact }.count, session.results.count - 1)
    }

    func testTimeStopsUntilPlayed() throws {
        let session = PlaySession(score: try score("1-open"), tempo: 60, latency: 0, startTime: 0)
        XCTAssertEqual(session.beat(at: 0), -4)
        XCTAssertEqual(session.beat(at: 4), 0, accuracy: 0.001)
        XCTAssertFalse(session.isWaiting(at: 4.1))
        XCTAssertTrue(session.isWaiting(at: 9))
        XCTAssertEqual(session.beat(at: 9), session.beat(at: 60))
    }

    func testWrongNotesNeverCount() throws {
        let session = perform(try score("1-open"), wrongFirst: true) { _ in 0 }
        XCTAssertTrue(session.isFinished)
        XCTAssertEqual(session.results.compactMap { $0?.timing }.filter { $0 == .exact }.count, session.results.count)

        var only = PlaySession(score: Score([.note(NoteStep(FretPosition(5, 0), finger: 0))], beats: [1]), tempo: 60, latency: 0, startTime: -4)
        let analyzer = AudioAnalyzer(sampleRate: rate)
        analyzer.process(Synth.pluck(midi: 65, sampleRate: rate, duration: 1)).forEach { only.feed($0) }
        XCTAssertFalse(only.isFinished)
        XCTAssertEqual(only.feedback, .wrongNote(played: 65, target: 64))
    }

    func testSkip() throws {
        var session = PlaySession(score: try score("1-open"), tempo: 60, latency: 0, startTime: 0)
        session.skip(at: 20)
        XCTAssertEqual(session.index, 1)
        XCTAssertEqual(session.results, [nil])
        XCTAssertGreaterThan(try XCTUnwrap(session.dueTime), 20)
        let due = session.dueTime
        session.skip(at: 20.1)
        XCTAssertEqual(try XCTUnwrap(session.dueTime), try XCTUnwrap(due) + 1, accuracy: 0.001)
    }

    private func calibrate(_ delays: [Double?]) -> Calibration {
        var calibration = Calibration(startTime: 0)
        var audio = [Float](repeating: 0, count: Int(13 * rate))
        for (pulse, delay) in delays.enumerated() {
            guard let delay else { continue }
            let start = Int((4 + Double(pulse) + delay) * rate)
            for (index, sample) in Synth.pluck(midi: 45, sampleRate: rate, duration: 0.9).enumerated() where start + index < audio.count {
                audio[start + index] = sample
            }
        }
        AudioAnalyzer(sampleRate: rate).process(audio).forEach { calibration.feed($0) }
        return calibration
    }

    func testCalibration() throws {
        guard case .measured(let latency)? = calibrate((0..<8).map { 0.12 + ($0.isMultiple(of: 2) ? 0.02 : -0.02) }).outcome else {
            return XCTFail("nicht gemessen")
        }
        XCTAssertEqual(latency, 0.12, accuracy: 0.03)
        XCTAssertEqual(calibrate([0.1, 0.1, nil, nil, nil, nil, nil, 0.1]).outcome, .tooFew)
        XCTAssertEqual(calibrate([-0.3, 0.3, -0.2, 0.4, 0.0, 0.3, -0.3, 0.2]).outcome, .uneven)

        let session = perform(try score("1-open"), latency: latency, micDelay: 0.12) { _ in 0 }
        XCTAssertTrue(session.results.allSatisfy { $0?.timing == .exact })
    }

    func testScoresAndSummary() throws {
        XCTAssertEqual(try score("1-ode").length, 32)
        XCTAssertEqual(try score("2-augustin").length, 48)
        XCTAssertEqual(try score("2-augustin").bars.count, 16)
        XCTAssertEqual(try score("3-jakob").length, 32)
        XCTAssertEqual(try score("3-greensleeves").length, 25)
        for lesson in Course.lessons { XCTAssertTrue(lesson.score?.steps.allSatisfy { $0.beats > 0 } ?? true, lesson.id) }

        let results: [PlaySession.Result?] = [.init(timing: .late, offset: 0.1), .init(timing: .exact, offset: 0.05), .init(timing: .late, offset: 3), nil]
        let summary = PlaySummary(results)
        XCTAssertEqual([summary.total, summary.exact, summary.early, summary.late, summary.skipped], [4, 1, 0, 2, 1])
        XCTAssertEqual(summary.tendency, .dragging)
    }
}
