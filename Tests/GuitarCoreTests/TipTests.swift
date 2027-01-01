import XCTest
@testable import GuitarCore

final class TipTests: XCTestCase {
    private let rate = 48_000.0

    override func tearDown() { Language.current = .de }

    private func play(_ audio: [Float], into session: inout PracticeSession) {
        AudioAnalyzer(sampleRate: rate).process(audio).forEach { session.feed($0) }
    }

    private func strum(_ midis: [Int], _ target: ChordShape) -> PracticeFeedback {
        var session = PracticeSession(steps: [.chord(target)])
        play(Synth.strum(midis, sampleRate: rate, duration: 1.5), into: &session)
        return session.feedback
    }

    /// Der Griff mit einem geänderten Bund, nil = Saite bleibt stumm.
    private func midis(_ shape: ChordShape, string: Int, fret: Int?) -> [Int] {
        var frets = shape.frets
        frets[string] = fret
        return frets.enumerated().compactMap { string, fret in fret.map { Guitar.openStrings[string] + $0 } }
    }

    private let beginnerChords = ["C-3", "C-4", "G7-1", "Em-4", "Em", "Am", "Dm", "E", "A", "D", "G", "C"]

    func testTipNamesTheRightStringForEachBeginnerMistake() {
        var wrong: [String] = []
        var named = 0
        for id in beginnerChords {
            let shape = Chords.shape(id)
            for string in 0..<6 {
                let note = shape.note(on: string)
                var cases: [(fret: Int, expected: ChordMistake)] = []
                if let fret = shape.frets[string], fret > 0 {
                    cases = [(0, .notPressed(note)), (fret + 1, .wrongFret(note, 1))]
                    if fret > 1 { cases.append((fret - 1, .wrongFret(note, -1))) }
                } else if shape.frets[string] == nil {
                    cases = [(0, .extraString(string))]
                }
                // Klingt ein Akkordton, ist nichts Falsches zu hören.
                for item in cases where !shape.pitchClasses.contains((Guitar.openStrings[string] + item.fret) % 12) {
                    guard case .weakChord(let mistake) = strum(midis(shape, string: string, fret: item.fret), shape) else { continue }
                    named += 1
                    if mistake != item.expected { wrong.append("\(id), Saite \(string), Bund \(item.fret): \(mistake.tip.headline)") }
                }
            }
        }
        // Die Erkennung lässt Kleinigkeiten durchgehen, dann gibt es keinen Tipp.
        XCTAssertGreaterThan(named, 40)
        XCTAssertEqual(wrong, [])
    }

    func testSilentStringIsNamed() {
        let shape = Chords.shape("C-4")
        for string in 2...5 {
            guard case .weakChord(let mistake) = strum(midis(shape, string: string, fret: nil), shape) else { continue }
            guard case .silent(let notes) = mistake else { XCTFail("\(string): \(mistake)"); continue }
            XCTAssertTrue(notes.contains { $0.position.string == string }, "\(string): \(mistake)")
        }
    }

    func testStringByStringAfterThreeFailedStrums() {
        let shape = Chords.shape("C-4")
        var session = PracticeSession(steps: [.chord(shape), .chord(Chords.shape("G7-1"))])
        let wrong = Synth.strum(midis(shape, string: 4, fret: 0), sampleRate: rate, duration: 1.5)
        for attempt in 1...3 {
            XCTAssertFalse(session.suggestsDrill, "\(attempt)")
            play(wrong, into: &session)
        }
        XCTAssertTrue(session.suggestsDrill)
        XCTAssertEqual(session.mistakes, 1)

        session.startDrill()
        XCTAssertTrue(session.isDrilling)
        XCTAssertFalse(session.suggestsDrill)
        XCTAssertEqual(session.upcoming.map(\.label), ["G", "C", "E", "C", "G7"])
        for note in shape.picked {
            XCTAssertEqual(session.current, .note(note))
            play(Synth.pluck(midi: note.midi, sampleRate: rate, duration: 0.7), into: &session)
        }
        XCTAssertFalse(session.isDrilling)
        XCTAssertEqual(session.feedback, .drilled)
        XCTAssertEqual(session.index, 0)

        play(Synth.strum(shape.midis, sampleRate: rate, duration: 1.5), into: &session)
        XCTAssertEqual(session.index, 1)
        XCTAssertEqual(session.skipped, 0)
    }

    func testDrillCanBeLeftAndSkipped() {
        var session = PracticeSession(steps: [.chord(Chords.shape("C")), .note(NoteStep(FretPosition(5, 0), finger: 0))])
        session.startDrill()
        session.stopDrill()
        XCTAssertEqual(session.current, .chord(Chords.shape("C")))
        session.startDrill()
        session.skip()
        XCTAssertFalse(session.isDrilling)
        XCTAssertEqual(session.index, 1)
        // Ein Einzelton lässt sich nicht weiter zerlegen.
        session.startDrill()
        XCTAssertFalse(session.isDrilling)
    }

    func testDeadStringIsNoticed() {
        let note = NoteStep(FretPosition(3, 2), finger: 2)
        var session = PracticeSession(steps: [.note(note)])
        session.feed(AnalysisFrame(level: 0.1, pitch: nil, notes: nil, time: 0, onsets: [0]))
        for index in 1...12 { session.feed(AnalysisFrame(level: 0.01, pitch: nil, notes: nil, time: Double(index) / 23)) }
        XCTAssertEqual(session.feedback, .deadString(note))
        XCTAssertEqual(session.index, 0)
    }

    func testWrongNotesAreExplained() {
        let note = NoteStep(FretPosition(2, 2), finger: 2)
        let expected: [(Int, NoteMistake)] = [(50, .notPressed), (53, .fretsOff(1)), (54, .fretsOff(2)), (51, .fretsOff(-1)),
                                              (64, .octave), (47, .otherString(1)), (57, .otherString(3)), (60, .unknown)]
        for (played, mistake) in expected { XCTAssertEqual(NoteMistake(played: played, note: note), mistake, "\(played)") }
        let open = NoteStep(FretPosition(2, 0), finger: 0)
        XCTAssertEqual(NoteMistake(played: 49, note: open), .unknown)
        XCTAssertEqual(NoteMistake(played: 45, note: open), .otherString(1))
        XCTAssertEqual(note.tip(played: 53), Tip(headline: "Das war F, 1 Bund zu hoch", detail: "Gesucht: D-Saite, 2. Bund, Mittelfinger."))
        XCTAssertEqual(note.tip(played: 50).detail, "Drück sie mit dem Mittelfinger im 2. Bund fest.")
    }

    func testGermanTipsInflectTheString() {
        let high = Chords.shape("G").note(on: 5)
        XCTAssertEqual(ChordMistake.wrongFret(high, -1).tip.headline, "Ein Bund zu tief auf der hohen E-Saite")
        XCTAssertEqual(ChordMistake.notPressed(high).tip, Tip(headline: "Die hohe E-Saite klingt leer", detail: "Drück sie mit dem Ringfinger im 3. Bund fest."))
    }

    func testEnglishTipsHaveNoGermanLeft() {
        Language.current = .en
        let shape = Chords.shape("C")
        let note = shape.note(on: 1)
        let tips = [ChordMistake.notPressed(note), .wrongFret(note, 1), .wrongFret(note, -1), .extraString(0), .silent([note]), .silent([shape.note(on: 3)]), .unclear].map(\.tip)
            + [45, 49, 47, 60, 43, 70].map { note.tip(played: $0) }
        for text in tips.flatMap({ [$0.headline, $0.detail] }) {
            XCTAssertNil(text.range(of: #"[äöÄÖß„]|\b(der|die|dem|den|Saite|Bund|Gesucht|Finger)\b"#, options: .regularExpression), text)
        }
    }
}
