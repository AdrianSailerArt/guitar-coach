import XCTest
@testable import GuitarCore

final class LanguageTests: XCTestCase {
    override func tearDown() { Language.current = .de }

    private func texts(of lesson: Lesson) -> [String] {
        var result = [lesson.title, lesson.goal, lesson.text, lesson.tip] + (lesson.basics?.points ?? [])
        result += lesson.song?.sections.map(\.title) ?? []
        for item in lesson.score?.steps ?? [] {
            result += [item.step.label, item.step.instruction ?? "", Grip(item.step).spoken]
        }
        return result
    }

    func testEnglishHasNoGermanLeft() {
        Language.current = .en
        let german = #"[äöÄÖß„]|\b(der|die|das|und|nicht|Saite|Bund|Cis|Dis|Fis|Gis|Ais|Hm|H7|H5)\b"#
        let levels = Course.levels + Course.extras
        let all = Set(levels.map(\.title) + levels.flatMap(\.lessons).flatMap(texts))
        // Beethovens Stück heißt auch auf Englisch so.
        for text in all where text != "Für Elise" {
            XCTAssertNil(text.range(of: german, options: .regularExpression), text)
        }
    }

    func testNoteAndChordNamesFollowTheLanguage() {
        let names = { [Note.name(59), Note.name(54), Chords.shape("Bm").name, Chords.shape("F#m").name, Guitar.stringNames[4], ChordShape(frets: [7, 9, 9, 8, 7, 7]).name] }
        XCTAssertEqual(names(), ["H", "Fis", "Hm", "Fism", "H", "H"])
        Language.current = .en
        XCTAssertEqual(names(), ["B", "F♯", "Bm", "F♯m", "B", "B"])
    }

    func testSongsSurviveSavingInBothLanguages() throws {
        let song = try XCTUnwrap(MetalSongs.all.first)
        let copy = try JSONDecoder().decode(Song.self, from: JSONEncoder().encode(song))
        XCTAssertEqual(copy, song)
        Language.current = .en
        XCTAssertEqual([copy.title, copy.sections[1].title], ["Leaden Sky", "Verse"])
    }

    func testSongsFromOlderVersionsStayReadable() throws {
        let old = #"{"id":"import-1","title":"Lied","artist":"Band","info":"Spur","tempo":120,"sections":[{"title":"Teil","bars":[4],"events":[{"start":0,"beats":4,"frets":[0,null,null,null,null,null]}]}]}"#
        let song = try JSONDecoder().decode(Song.self, from: Data(old.utf8))
        XCTAssertEqual([song.title, song.artist, song.info, song.sections[0].title], ["Lied", "Band", "Spur", "Teil"])
    }
}
