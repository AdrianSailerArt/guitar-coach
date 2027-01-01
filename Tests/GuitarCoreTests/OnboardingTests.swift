import XCTest
@testable import GuitarCore

final class OnboardingTests: XCTestCase {
    private func frames(_ midis: [Int], seconds: Double = 1.5) -> [AnalysisFrame] {
        let analyzer = AudioAnalyzer(sampleRate: 48_000)
        return midis.flatMap { analyzer.process(Synth.pluck(midi: $0, sampleRate: 48_000, duration: seconds)) }
    }

    func testOnlyNewUsersSeeIt() {
        XCTAssertTrue(Onboarding.isNeeded(wasShown: false, completed: []))
        XCTAssertFalse(Onboarding.isNeeded(wasShown: true, completed: []))
        XCTAssertFalse(Onboarding.isNeeded(wasShown: false, completed: ["1-tune"]))
    }

    func testStepsForwardAndBack() {
        var tuner = TunerState()
        var onboarding = Onboarding(isFirstRun: true)
        onboarding.goBack()
        XCTAssertEqual(onboarding.step, .welcome)
        onboarding.advance(tuner: &tuner)
        XCTAssertEqual(onboarding.step, .microphone)
        XCTAssertNil(tuner.lockedString)
        onboarding.advance(tuner: &tuner)
        XCTAssertEqual(onboarding.step, .tuning)
        XCTAssertEqual(tuner.lockedString, 0)
        onboarding.advance(tuner: &tuner)
        XCTAssertEqual(onboarding.step, .tuning)
        onboarding.goBack()
        XCTAssertEqual(onboarding.step, .microphone)
    }

    func testExperienceLeadsToAnUnlockedLesson() {
        let first = Experience.allCases.map { Course.next(completed: [Course.tuning.id], entryLevel: $0.entryLevel)?.id }
        XCTAssertEqual(first, ["0-guitar", "3-c-major", "4-f"])
        for experience in Experience.allCases {
            XCTAssertEqual(Experience(entryLevel: experience.entryLevel), experience)
        }
        XCTAssertEqual(Experience(entryLevel: 6), .advanced)
    }

    func testSoundCheckCountsPlucks() {
        var check = SoundCheck()
        frames([40, 40]).forEach { check.feed($0) }
        XCTAssertEqual(check.plucks, 2)
        XCTAssertFalse(check.isPassed)
        frames([45]).forEach { check.feed($0) }
        XCTAssertTrue(check.isPassed)
    }

    func testSoundCheckOffersHelpAfterSilence() {
        var check = SoundCheck()
        let silence = { (time: Double) in AnalysisFrame(level: 0, pitch: nil, notes: nil, time: time) }
        check.feed(silence(100))
        check.feed(silence(109))
        XCTAssertFalse(check.needsHelp)
        check.feed(silence(110))
        XCTAssertTrue(check.needsHelp)
        XCTAssertEqual(check.plucks, 0)
    }

    func testGuideLeadsThroughAllStrings() {
        var tuner = TunerState()
        tuner.lockedString = 0
        var guide = TuningGuide()
        var order = [0]
        for frame in frames(Guitar.openStrings, seconds: 2.5) {
            guide.feed(frame, tuner: &tuner)
            if let string = tuner.lockedString, string != order.last { order.append(string) }
        }
        XCTAssertEqual(order, Array(0...5))
        XCTAssertTrue(TuningGuide.isComplete(tuner))
    }

    /// Sonst stünde da „Zu tief, Saite spannen“ für eine Saite, die noch gar nicht klingt.
    func testRingingStringIsNotJudgedAsTheNextOne() {
        var tuner = TunerState()
        tuner.lockedString = 0
        var guide = TuningGuide()
        frames([40], seconds: 4).forEach { guide.feed($0, tuner: &tuner) }
        XCTAssertEqual(tuner.lockedString, 1)
        XCTAssertNil(tuner.verdict)
    }

    func testWrongStringIsRecognised() {
        var tuner = TunerState()
        tuner.lockedString = 1
        frames([40]).forEach { tuner.feed($0) }
        XCTAssertEqual(tuner.soundsLike, 0)
        tuner.lockedString = 0
        frames([40]).forEach { tuner.feed($0) }
        XCTAssertNil(tuner.soundsLike)
    }

    func testChoosingAStringDuringThePauseWins() {
        var tuner = TunerState()
        tuner.lockedString = 0
        var guide = TuningGuide()
        for frame in frames([40], seconds: 4) {
            guide.feed(frame, tuner: &tuner)
            if tuner.tuned == [0] { break }
        }
        tuner.lockedString = 3
        frames([55]).forEach { guide.feed($0, tuner: &tuner) }
        XCTAssertTrue(tuner.tuned.contains(3))
    }
}
