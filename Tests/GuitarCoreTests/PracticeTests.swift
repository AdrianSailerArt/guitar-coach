import XCTest
@testable import GuitarCore

final class PracticeTests: XCTestCase {
    private func play(_ midis: [Int], seconds: Double, into session: inout PracticeSession) {
        let analyzer = AudioAnalyzer(sampleRate: 48_000)
        for midi in midis {
            analyzer.process(Synth.pluck(midi: midi, sampleRate: 48_000, duration: seconds)).forEach { session.feed($0) }
        }
    }

    func testAllNoteLessonsCanBePlayedThrough() {
        for lesson in Course.lessons {
            guard case .practice(let steps) = lesson.exercise else { continue }
            let midis = steps.compactMap { step -> Int? in if case .note(let note) = step { note.position.midi } else { nil } }
            guard midis.count == steps.count else { continue }
            var session = PracticeSession(steps: steps)
            play(midis, seconds: 0.6, into: &session)
            XCTAssertTrue(session.isFinished, "\(lesson.id): \(session.index)/\(steps.count)")
        }
    }

    func testAllChordLessonsCanBePlayedThrough() {
        for lesson in Course.lessons {
            guard case .practice(let steps) = lesson.exercise else { continue }
            // Gemischte Stücke prüft testMixedLessonCanBePlayedThrough.
            guard steps.allSatisfy({ if case .chord = $0 { true } else { false } }) else { continue }
            var session = PracticeSession(steps: steps)
            let analyzer = AudioAnalyzer(sampleRate: 48_000)
            for step in steps {
                guard case .chord(let shape) = step else { continue }
                analyzer.process(Synth.strum(shape.midis, sampleRate: 48_000, duration: 1.5)).forEach { session.feed($0) }
            }
            XCTAssertTrue(session.isFinished, "\(lesson.id): \(session.index)/\(steps.count)")
        }
    }

    func testMixedLessonCanBePlayedThrough() {
        for lesson in Course.lessons {
            guard case .practice(let steps) = lesson.exercise else { continue }
            let chordCount = steps.filter { if case .chord = $0 { true } else { false } }.count
            guard chordCount > 0, chordCount < steps.count else { continue }
            var session = PracticeSession(steps: steps)
            for step in steps {
                if case .note(let note) = step {
                    play([note.position.midi], seconds: 0.6, into: &session)
                } else {
                    AudioAnalyzer(sampleRate: 48_000).process(Synth.strum(step.positions.map(\.midi), sampleRate: 48_000, duration: 1.5))
                        .forEach { session.feed($0) }
                }
            }
            XCTAssertTrue(session.isFinished, "\(lesson.id): \(session.index)/\(steps.count)")
        }
    }

    func testRingingChordCountsOnce() {
        let chord = PracticeStep.chord(Chords.shape("E5"))
        let analyzer = AudioAnalyzer(sampleRate: 48_000)
        let strum = Synth.strum(Chords.shape("E5").midis, sampleRate: 48_000, duration: 2.5)
        var session = PracticeSession(steps: [chord, chord])
        analyzer.process(strum).forEach { session.feed($0) }
        XCTAssertEqual(session.index, 1)
        analyzer.process(strum).forEach { session.feed($0) }
        XCTAssertTrue(session.isFinished)
    }

    func testSustainedNoteCountsOnce() {
        var session = PracticeSession(steps: [.note(NoteStep(FretPosition(5, 0), finger: 0)), .note(NoteStep(FretPosition(5, 0), finger: 0))])
        play([64], seconds: 2, into: &session)
        XCTAssertEqual(session.index, 1)
    }

    func testWrongNoteDoesNotAdvance() {
        var session = PracticeSession(steps: [.note(NoteStep(FretPosition(5, 0), finger: 0))])
        play([65], seconds: 1, into: &session)
        XCTAssertEqual(session.index, 0)
        XCTAssertEqual(session.feedback, .wrongNote(played: 65, target: 64))
        session.skip()
        XCTAssertTrue(session.isFinished)
        XCTAssertEqual(session.skipped, 1)
    }

    func testTuner() {
        var tuner = TunerState()
        let analyzer = AudioAnalyzer(sampleRate: 48_000)
        analyzer.process(Synth.pluck(midi: 45, sampleRate: 48_000, duration: 1, detuneCents: -25)).forEach { tuner.feed($0) }
        XCTAssertEqual(tuner.string, 1)
        XCTAssertEqual(tuner.verdict, .tooLow)
        XCTAssertTrue(tuner.tuned.isEmpty)
        for midi in Guitar.openStrings {
            analyzer.process(Synth.pluck(midi: midi, sampleRate: 48_000, duration: 1.5)).forEach { tuner.feed($0) }
        }
        XCTAssertEqual(tuner.tuned, Set(0...5))
    }

    func testCourseIsConsistent() {
        XCTAssertEqual(Set(Course.lessons.map(\.id)).count, Course.lessons.count)
        for lesson in Course.lessons {
            guard case .practice(let steps) = lesson.exercise else { continue }
            XCTAssertFalse(steps.isEmpty)
            XCTAssertTrue(steps.flatMap(\.positions).allSatisfy { (0...Guitar.fretCount).contains($0.fret) }, lesson.id)
        }
    }

    func testUnlocking() {
        let open = { (done: Set<String>, entry: Int) in
            Course.levels.flatMap(\.lessons).filter { Course.isUnlocked($0, completed: done, entryLevel: entry) }.map(\.id)
        }
        XCTAssertTrue(Course.extras.flatMap(\.lessons).allSatisfy { Course.isUnlocked($0, completed: [], entryLevel: 1) })
        XCTAssertEqual(open([], 1), ["1-tune"])
        XCTAssertEqual(open(["1-tune"], 1), ["1-tune", "1-open"])
        XCTAssertEqual(open([], 2), ["1-tune", "1-open", "1-fingers", "1-ode", "2-em-am"])
    }
}
