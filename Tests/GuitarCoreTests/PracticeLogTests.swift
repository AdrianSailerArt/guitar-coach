import XCTest
@testable import GuitarCore

final class PracticeLogTests: XCTestCase {
    private let calendar = { var calendar = Calendar(identifier: .gregorian); calendar.timeZone = TimeZone(identifier: "Europe/Berlin")!; return calendar }()
    private func day(_ day: Int, hour: Int = 12) -> Date { calendar.date(from: DateComponents(year: 2027, month: 3, day: day, hour: hour))! }

    func testClockIgnoresBreaks() {
        var clock = PracticeClock()
        XCTAssertEqual([100, 102, 110, 200, 201].map { clock.strike(at: $0) }, [0, 2, 8, 0, 1])
    }

    func testMinutesPerDay() {
        var log = PracticeLog()
        XCTAssertTrue(log.isEmpty)
        log.addPractice(90, on: day(1, hour: 23), calendar: calendar)
        log.addPractice(45, on: day(1, hour: 8), calendar: calendar)
        log.addPractice(600, on: day(3, hour: 0), calendar: calendar)
        XCTAssertEqual(log.days(4, until: day(4), calendar: calendar).map(\.minutes), [2, 0, 10, 0])
        XCTAssertFalse(log.isEmpty)
    }

    /// Am 28. März 2027 beginnt die Sommerzeit, der Tag hat 23 Stunden.
    func testDaysSurviveTheClockChange() {
        let days = PracticeLog().days(5, until: day(30, hour: 1), calendar: calendar).map { calendar.component(.day, from: $0.date) }
        XCTAssertEqual(days, [26, 27, 28, 29, 30])
    }

    func testSkippedLessonIsNotMasteredUntilPlayed() {
        var log = PracticeLog()
        log.finish("a", steps: 10, skipped: 1, mistakes: 0, wasCompleted: false, on: day(1))
        XCTAssertFalse(log.isMastered("a", completed: ["a"]))
        log.finish("a", steps: 10, skipped: 0, mistakes: 0, wasCompleted: true, on: day(1))
        XCTAssertTrue(log.isMastered("a", completed: ["a"]))
        // Einmal geschafft bleibt geschafft.
        log.finish("a", steps: 10, skipped: 3, mistakes: 0, wasCompleted: true, on: day(2))
        XCTAssertTrue(log.isMastered("a", completed: ["a"]))
    }

    func testLessonsFromOlderVersionsKeepTheirCheckmark() {
        var log = PracticeLog()
        XCTAssertTrue(log.isMastered("a", completed: ["a"]))
        log.finish("a", steps: 4, skipped: 1, mistakes: 0, wasCompleted: true, on: day(1))
        XCTAssertTrue(log.isMastered("a", completed: ["a"]))
    }

    func testReviewsAndTheirOrder() {
        var log = PracticeLog()
        log.finish("fresh", steps: 9, skipped: 0, mistakes: 2, wasCompleted: false, on: day(9))
        log.finish("old", steps: 9, skipped: 0, mistakes: 0, wasCompleted: false, on: day(2, hour: 23))
        log.finish("shaky", steps: 9, skipped: 0, mistakes: 3, wasCompleted: false, on: day(9))
        log.finish("skipped", steps: 9, skipped: 1, mistakes: 0, wasCompleted: false, on: day(9))
        let reviews = { (date: Date) in log.reviews(on: date, calendar: self.calendar) }
        XCTAssertEqual(reviews(day(8)).map(\.id), ["skipped", "shaky"])
        XCTAssertEqual(reviews(day(9, hour: 1)).map(\.reason), [.skipped, .mistakes, .longAgo])
        log.forget("skipped")
        XCTAssertEqual(reviews(day(9)).map(\.id), ["shaky", "old"])
    }

    func testSurvivesSaving() throws {
        var log = PracticeLog()
        log.addPractice(120, on: day(1), calendar: calendar)
        log.finish("a", steps: 3, skipped: 1, mistakes: 2, wasCompleted: false, on: day(1))
        XCTAssertEqual(try JSONDecoder().decode(PracticeLog.self, from: JSONEncoder().encode(log)), log)
    }

    func testMistakesCountOncePerStep() {
        let step = PracticeStep.note(NoteStep(FretPosition(5, 0), finger: 0))
        var session = PracticeSession(steps: [step, step])
        let analyzer = AudioAnalyzer(sampleRate: 48_000)
        for midi in [65, 67, 64, 64] {
            analyzer.process(Synth.pluck(midi: midi, sampleRate: 48_000, duration: 1)).forEach { session.feed($0) }
        }
        XCTAssertTrue(session.isFinished)
        XCTAssertEqual(session.mistakes, 1)
    }
}
