import XCTest
@testable import GuitarCore

final class TechniqueTests: XCTestCase {
    private let rate = 48_000.0

    private func lesson(_ id: String) throws -> Lesson { try XCTUnwrap(Course.techniques.lessons.first { $0.id == id }) }

    /// Spielt Schritte im Takt vor. `played` weicht für Fehlversuche von der Lektion ab.
    private func play(_ score: Score, played: [TimedStep]? = nil, tempo: Double) -> PlaySession {
        let countIn = PlaySession.countIn * 60 / tempo
        var session = PlaySession(score: score, tempo: tempo, latency: 0, startTime: -countIn)
        AudioAnalyzer(sampleRate: rate).process(ExampleAudio.render(played ?? score.steps, tempo: tempo, sampleRate: rate)).forEach { session.feed($0) }
        return session
    }

    private func practise(_ score: Score, played: [TimedStep]? = nil, tempo: Double = 50) -> (session: PracticeSession, hints: [TechniqueHint]) {
        var session = PracticeSession(steps: score.steps.map(\.step))
        var hints: [TechniqueHint] = []
        for frame in AudioAnalyzer(sampleRate: rate).process(ExampleAudio.render(played ?? score.steps, tempo: tempo, sampleRate: rate)) {
            session.feed(frame)
            if let hint = session.hint { hints.append(hint) }
        }
        return (session, hints)
    }

    /// Dieselben Töne, aber jeder einzeln und offen gezupft.
    private func plucked(_ score: Score) -> [TimedStep] {
        score.steps.map { item in
            guard case .note(let note) = item.step else { return item }
            return TimedStep(step: .note(NoteStep(note.position, finger: note.finger)), start: item.start, beats: item.beats)
        }
    }

    func testChapterHasTwelveOpenLessonsWithFullBars() throws {
        XCTAssertEqual(Course.techniques.lessons.count, 12)
        for lesson in Course.techniques.lessons {
            XCTAssertTrue(Course.isUnlocked(lesson, completed: [], entryLevel: 1), lesson.id)
            XCTAssertEqual(try XCTUnwrap(lesson.score).length.truncatingRemainder(dividingBy: 4), 0, lesson.id)
        }
        XCTAssertEqual(Course.levels.flatMap(\.lessons).count, 35)
    }

    private func checkInTime(_ tempo: Double, file: StaticString = #filePath, line: UInt = #line) throws {
        for lesson in Course.techniques.lessons {
            let session = play(try XCTUnwrap(lesson.score), tempo: tempo)
            XCTAssertTrue(session.isFinished, "\(lesson.id): \(session.index)/\(session.score.steps.count) \(session.feedback)", file: file, line: line)
            let missed = session.results.enumerated().filter { $0.element?.timing != .exact }.map { "\($0.offset): \(String(describing: $0.element))" }
            XCTAssertEqual(missed, [], lesson.id, file: file, line: line)
            XCTAssertEqual(session.hintCount, 0, "\(lesson.id) \(String(describing: session.hint))", file: file, line: line)
        }
    }

    func testInTimeSlow() throws { try checkInTime(60) }
    func testInTimeFast() throws { try checkInTime(90) }

    func testPractice() throws {
        for lesson in Course.techniques.lessons {
            let (session, hints) = practise(try XCTUnwrap(lesson.score))
            XCTAssertTrue(session.isFinished, "\(lesson.id): \(session.index)/\(session.steps.count) \(session.feedback)")
            XCTAssertEqual(hints, [], lesson.id)
        }
    }

    func testStruckNotesGiveAHintButCount() throws {
        for id in ["t-hammer", "t-pull", "t-slide"] {
            let score = try XCTUnwrap(try lesson(id).score)
            let played = play(score, played: plucked(score), tempo: 60)
            XCTAssertTrue(played.isFinished, id)
            XCTAssertGreaterThanOrEqual(played.hintCount, score.steps.count / 2 - 1, id)
            XCTAssertEqual(practise(score, played: plucked(score)).hints.first, .struck, id)
        }
    }

    func testOpenNotesAreNotMuted() throws {
        let score = try XCTUnwrap(try lesson("t-mute").score)
        let session = play(score, played: plucked(score), tempo: 60)
        XCTAssertTrue(session.isFinished)
        XCTAssertEqual(session.hint, .ringing)
    }

    func testBendMustReachItsTarget() throws {
        let note = NoteStep(FretPosition(3, 7), finger: 3, technique: .bend(2))
        for (cents, isReached) in [(140.0, false), (170, false), (190, true), (215, true), (250, false)] {
            var session = PracticeSession(steps: [.note(note)])
            let audio = Synth.pluck(midi: note.position.midi, sampleRate: rate, duration: 1.5, detuneCents: cents)
            AudioAnalyzer(sampleRate: rate).process(audio).forEach { session.feed($0) }
            XCTAssertEqual(session.isFinished, isReached, "\(cents)")
            if !isReached { XCTAssertEqual(try XCTUnwrap(session.bendCents), cents - 200, accuracy: 8) }
        }
    }

    func testReleasingABendIsNotANewNote() {
        let fretted = NoteStep(FretPosition(3, 7), finger: 3)
        let bend = NoteStep(FretPosition(3, 7), finger: 3, technique: .bend(1))
        var session = PracticeSession(steps: [.note(fretted), .note(bend), .note(fretted)])
        let glides = [Synth.Glide(time: 0.5, semitones: 1, duration: 0.2), Synth.Glide(time: 1.2, semitones: 0, duration: 0.2)]
        let analyzer = AudioAnalyzer(sampleRate: rate)
        analyzer.process(Synth.pluck(midi: fretted.midi, glides: glides, sampleRate: rate, duration: 2)).forEach { session.feed($0) }
        XCTAssertEqual(session.index, 2)
        analyzer.process(Synth.pluck(midi: fretted.midi, sampleRate: rate, duration: 0.6)).forEach { session.feed($0) }
        XCTAssertTrue(session.isFinished)
    }

    func testWrongChordInPattern() throws {
        let score = try XCTUnwrap(try lesson("t-strum-up").score)
        let wrong = score.steps.map { item -> TimedStep in
            guard case .strum(_, let strum) = item.step else { return item }
            return TimedStep(step: .strum(Chords.shape("G"), strum), start: item.start, beats: item.beats)
        }
        let session = play(score, played: wrong, tempo: 60)
        XCTAssertTrue(session.isFinished)
        XCTAssertGreaterThanOrEqual(session.hintCount, 3)
        // Beim Üben geht es erst mit dem richtigen Akkord weiter.
        XCTAssertEqual(practise(score, played: wrong).session.index, 0)
    }

    func testExtraStrokeDoesNotShiftThePattern() throws {
        let score = try XCTUnwrap(try lesson("t-strum-down").score)
        var steps = score.steps
        steps.insert(TimedStep(step: steps[4].step, start: 4.3, beats: 0.5), at: 5)
        let session = play(score, played: steps, tempo: 60)
        XCTAssertTrue(session.isFinished)
        XCTAssertTrue(session.results.allSatisfy { $0?.timing == .exact })
    }
}
