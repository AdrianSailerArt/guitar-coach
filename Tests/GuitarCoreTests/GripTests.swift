import XCTest
@testable import GuitarCore

final class GripTests: XCTestCase {
    private var steps: [PracticeStep] {
        Course.lessons.flatMap { lesson -> [PracticeStep] in
            if case .practice(let steps) = lesson.exercise { steps } else { [] }
        }
    }

    func testEveryChordHasAPlayableFingering() {
        for shape in Chords.all {
            for position in shape.positions {
                XCTAssertEqual(position.fret > 0, shape.fingers[position.string] > 0, shape.id)
            }
            // Ein Finger kann nur in einem Bund liegen, mehrere Saiten schafft nur der Barré-Finger.
            for finger in 1...4 {
                let frets = shape.positions.filter { shape.fingers[$0.string] == finger }.map(\.fret)
                XCTAssertLessThanOrEqual(Set(frets).count, 1, "\(shape.id) Finger \(finger)")
                if finger > 1 { XCTAssertLessThanOrEqual(frets.count, 1, "\(shape.id) Finger \(finger)") }
            }
        }
    }

    func testEveryStepFitsIntoThePreview() {
        for step in steps {
            let grip = Grip(step)
            XCTAssertTrue((grip.dots + grip.openStrings).contains(where: \.isActive))
            for dot in grip.dots {
                XCTAssertTrue((1...4).contains(dot.finger))
                XCTAssertTrue((grip.baseFret..<grip.baseFret + Grip.rows).contains(dot.position.fret), "\(grip.title) \(dot)")
            }
        }
    }

    func testBarreAndHints() {
        let f = Grip(.chord(Chords.shape("F")))
        XCTAssertEqual(f.barre?.strings, 0...5)
        XCTAssertEqual(f.hint, "Barré im 1. Bund")
        XCTAssertEqual(Grip(.chord(Chords.shape("F5-1"))).hint, "Ab dem 1. Bund")
        XCTAssertEqual(Grip(.chord(Chords.shape("C"))).hint, "Offener Griff")
        XCTAssertNil(Grip(.chord(Chords.shape("C"))).barre)
        XCTAssertEqual(Grip(.note(NoteStep(FretPosition(5, 3), finger: 3))).hint, "Ringfinger, 3. Bund")
        XCTAssertEqual(Grip(.note(NoteStep(FretPosition(5, 0), finger: 1))).hint, "Leere Saite")
    }

    func testFingeringFollowsThePosition() {
        let fingers = { (frets: [Int]) in Fingering.assign(frets.map { FretPosition(5, $0) }).map(\.finger) }
        XCTAssertEqual(fingers([0, 1, 2, 3, 4]), [0, 1, 2, 3, 4])
        XCTAssertEqual(fingers([5, 7, 8]), [1, 3, 4])
        XCTAssertEqual(fingers([4, 5, 7, 8]), [1, 1, 3, 4])
    }

    func testSongSectionsListEachChordOnce() throws {
        let song = try XCTUnwrap(MetalSongs.all.first { $0.id == "s-doom" })
        XCTAssertEqual(song.sections.map { $0.chords.map(\.id) },
                       [["E5", "A#5-1", "A5", "G5-3", "F5-1"], [], ["Em", "C", "Am", "Bm"], [], ["E5", "A#5-1"]])
    }
}
