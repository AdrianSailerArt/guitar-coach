import XCTest
@testable import GuitarCore

final class ImportTests: XCTestCase {
    // MARK: MusicXML

    private func note(_ step: String, _ octave: Int, _ duration: Int, string: Int? = nil, fret: Int? = nil, alter: Int = 0,
                      chord: Bool = false, tie: String? = nil, staff: Int = 1) -> String {
        let technical = string.map { "<notations><technical><string>\($0)</string><fret>\(fret ?? 0)</fret></technical></notations>" } ?? ""
        return "<note>\(chord ? "<chord/>" : "")<pitch><step>\(step)</step><alter>\(alter)</alter><octave>\(octave)</octave></pitch>"
            + "<duration>\(duration)</duration>\(tie.map { "<tie type=\"\($0)\"/>" } ?? "")<staff>\(staff)</staff>\(technical)</note>"
    }

    private func score(_ measures: [String], tuning: String = "") -> Data {
        let body = measures.enumerated().map { index, content in
            let attributes = index == 0 ? "<attributes><divisions>2</divisions><time><beats>4</beats><beat-type>4</beat-type></time>\(tuning)</attributes>" : ""
            return "<measure number=\"\(index + 1)\">\(attributes)\(content)</measure>"
        }.joined()
        return Data("""
            <?xml version="1.0" encoding="UTF-8"?><score-partwise version="4.0"><work><work-title>Teststück</work-title></work>
            <identification><creator type="composer">Niemand</creator></identification>
            <part-list><score-part id="P1"><part-name>Gitarre</part-name></score-part></part-list><part id="P1">\(body)</part></score-partwise>
            """.utf8)
    }

    private func build(_ data: Data, _ name: String = "test.musicxml", track: Int = 0) throws -> SongBuilder.Result {
        let file = try TabFile(data: data, fileName: name)
        return SongBuilder.build(file, track: file.tracks[track], id: "x")
    }

    private func labels(_ song: Song) -> [String] { song.score().steps.map(\.step.label) }

    func testMusicXMLNotesChordsRestsAndTies() throws {
        let data = score([
            "<direction><sound tempo=\"132\"/></direction>" + note("E", 2, 2, string: 6, fret: 0) + "<note><rest/><duration>2</duration></note>"
                + note("A", 2, 4, string: 5, fret: 0) + note("E", 3, 4, string: 4, fret: 2, chord: true),
            note("A", 2, 4, string: 5, fret: 0, tie: "stop") + note("E", 3, 4, string: 4, fret: 2, chord: true, tie: "stop") + note("G", 2, 4, string: 6, fret: 3),
        ])
        let song = try build(data).song
        XCTAssertEqual([song.title, song.artist], ["Teststück", "Niemand"])
        XCTAssertEqual(song.tempo, 132)
        let steps = song.score().steps
        XCTAssertEqual(labels(song), ["E", "A5", "G"])
        XCTAssertEqual(steps.map(\.start), [0, 2, 6])
        XCTAssertEqual(steps.map(\.beats), [1, 4, 2])
        XCTAssertEqual(song.score().bars, [0, 4])
        XCTAssertEqual(song.score().length, 8)
    }

    func testMusicXMLRepeatsWithEndings() throws {
        let bar = { (step: String, octave: Int, before: String, after: String) in before + self.note(step, octave, 8) + after }
        let data = score([
            bar("E", 3, "<barline location=\"left\"><repeat direction=\"forward\"/></barline>", ""),
            bar("F", 3, "<barline location=\"left\"><ending number=\"1\" type=\"start\"/></barline>",
                "<barline location=\"right\"><ending number=\"1\" type=\"stop\"/><repeat direction=\"backward\"/></barline>"),
            bar("G", 3, "<barline location=\"left\"><ending number=\"2\" type=\"start\"/></barline>",
                "<barline location=\"right\"><ending number=\"2\" type=\"stop\"/></barline>"),
            bar("A", 3, "", "<barline location=\"right\"><repeat direction=\"backward\"/></barline>"),
        ])
        XCTAssertEqual(labels(try build(data).song), ["E", "F", "E", "G", "A", "A"])
    }

    func testMusicXMLPrefersTabStaff() throws {
        let data = score([note("E", 4, 8, staff: 1) + "<backup><duration>8</duration></backup>" + note("E", 4, 8, string: 2, fret: 5, staff: 2)])
        let steps = try build(data).song.score().steps
        XCTAssertEqual(steps.flatMap(\.step.positions), [FretPosition(4, 5)])
    }

    // MARK: Guitar Pro

    /// Zwei Takte Riff mit Wiederholung, dazu Bass und Schlagzeug, die nicht erscheinen dürfen.
    private func gpif(tuning: String) -> String {
        """
        <?xml version="1.0" encoding="utf-8"?><GPIF><Score><Title><![CDATA[Riff]]></Title><Artist><![CDATA[Band]]></Artist></Score>
        <MasterTrack><Automations><Automation><Type>Tempo</Type><Bar>0</Bar><Value>140 2</Value></Automation></Automations></MasterTrack>
        <Tracks>
        <Track id="0"><Name>Bass</Name><Staves><Staff><Properties><Property name="Tuning"><Pitches>28 33 38 43</Pitches></Property></Properties></Staff></Staves></Track>
        <Track id="1"><Name>Rhythmus</Name><Staves><Staff><Properties><Property name="Tuning"><Pitches>\(tuning)</Pitches></Property></Properties></Staff></Staves></Track>
        <Track id="2"><Name>Drums</Name><InstrumentSet><Type>drumKit</Type></InstrumentSet><Staves><Staff><Properties><Property name="Tuning"><Pitches>0 0 0 0 0 0</Pitches></Property></Properties></Staff></Staves></Track>
        </Tracks>
        <MasterBars>
        <MasterBar><Time>4/4</Time><Bars>0 1 0</Bars><Section><Letter/><Text><![CDATA[Intro]]></Text></Section><Repeat start="true" end="false" count="0"/></MasterBar>
        <MasterBar><Time>3/4</Time><Bars>0 2 0</Bars><Repeat start="false" end="true" count="3"/></MasterBar>
        <MasterBar><Time>4/4</Time><Bars>0 1 0</Bars><Section><Letter/><Text><![CDATA[Strophe]]></Text></Section></MasterBar>
        </MasterBars>
        <Bars><Bar id="0"><Voices>-1 -1 -1 -1</Voices></Bar><Bar id="1"><Voices>0 -1 -1 -1</Voices></Bar><Bar id="2"><Voices>1 -1 -1 -1</Voices></Bar></Bars>
        <Voices><Voice id="0"><Beats>0 0 1</Beats></Voice><Voice id="1"><Beats>2 2 2 3</Beats></Voice></Voices>
        <Beats><Beat id="0"><Rhythm ref="0"/><Notes>0</Notes></Beat><Beat id="1"><Rhythm ref="1"/><Notes>0 1 2</Notes></Beat>
        <Beat id="2"><Rhythm ref="2"/><Notes>3</Notes></Beat><Beat id="3"><Rhythm ref="1"/></Beat></Beats>
        <Notes>
        <Note id="0"><Properties><Property name="String"><String>0</String></Property><Property name="Fret"><Fret>0</Fret></Property></Properties></Note>
        <Note id="1"><Properties><Property name="String"><String>1</String></Property><Property name="Fret"><Fret>2</Fret></Property></Properties></Note>
        <Note id="2"><Properties><Property name="String"><String>2</String></Property><Property name="Fret"><Fret>2</Fret></Property></Properties></Note>
        <Note id="3"><Properties><Property name="String"><String>1</String></Property><Property name="Fret"><Fret>3</Fret></Property></Properties></Note>
        </Notes>
        <Rhythms><Rhythm id="0"><NoteValue>Eighth</NoteValue></Rhythm><Rhythm id="1"><NoteValue>Half</NoteValue></Rhythm>
        <Rhythm id="2"><NoteValue>Eighth</NoteValue><PrimaryTuplet num="3" den="2"/></Rhythm></Rhythms></GPIF>
        """
    }

    /// Echtes ZIP mit dem Systemwerkzeug, damit der eigene Leser nicht nur gegen sich selbst geprüft wird.
    private func zip(_ files: [String: String]) throws -> Data {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        for (name, content) in files {
            let url = folder.appending(path: name)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data(content.utf8).write(to: url)
        }
        let process = Process()
        process.executableURL = URL(filePath: "/usr/bin/zip")
        process.currentDirectoryURL = folder
        process.arguments = ["-q", "-r", "out.zip"] + files.keys
        try process.run()
        process.waitUntilExit()
        return try Data(contentsOf: folder.appending(path: "out.zip"))
    }

    func testGuitarProFile() throws {
        let data = try zip(["Content/score.gpif": gpif(tuning: "40 45 50 55 59 64")])
        let file = try TabFile(data: data, fileName: "riff.gp")
        XCTAssertEqual(file.tracks.map(\.name), ["Rhythmus"])
        let result = SongBuilder.build(file, track: file.tracks[0], id: "x")
        let song = result.song
        XCTAssertEqual([song.title, song.artist], ["Riff", "Band"])
        XCTAssertEqual(song.tempo, 140)
        XCTAssertEqual(song.sections.map(\.title), ["Intro", "Strophe"])
        XCTAssertEqual(song.sections[0].bars, [4, 3, 4, 3, 4, 3])
        let intro = song.score(section: 0)
        XCTAssertEqual(intro.steps.prefix(6).map(\.step.label), ["E", "E", "E5", "C", "C", "C"])
        XCTAssertEqual(intro.steps.count, 18)
        XCTAssertEqual(intro.steps[4].start, 4 + 1.0 / 3, accuracy: 0.001)
        XCTAssertEqual(intro.bars, [0, 4, 7, 11, 14, 18])
        XCTAssertEqual(result.moved, 0)
        XCTAssertEqual(intro.count(at: 5.5).total, 3)
        XCTAssertEqual(intro.count(at: 5.5).active, 1)
        XCTAssertEqual(intro.count(at: -1).active, 3)
    }

    func testLowerTunings() throws {
        let read = { (tuning: String) in try self.build(try self.zip(["Content/score.gpif": self.gpif(tuning: tuning)]), "riff.gp") }
        // Alles einen Halbton tiefer: gleiche Griffe.
        let flat = try read("39 44 49 54 58 63")
        XCTAssertEqual(flat.moved, 0)
        XCTAssertEqual(labels(flat.song).prefix(3), ["E", "E", "E5"])
        // Drop D: Das tiefe D gibt es in normaler Stimmung nur eine Oktave höher.
        let drop = try read("38 45 50 55 59 64")
        XCTAssertGreaterThan(drop.moved, 0)
        XCTAssertEqual(labels(drop.song).first, "D")
        XCTAssertTrue(drop.song.info.contains("normaler Stimmung"))
        // Sieben Saiten: Die sechs hohen bleiben, wo sie sind.
        XCTAssertEqual(try read("35 40 45 50 55 59 64").song.score().steps[3].step.positions, [FretPosition(0, 3)])
    }

    func testCompressedMusicXML() throws {
        let content = String(decoding: score([note("E", 3, 8)]), as: UTF8.self)
        let container = "<container><rootfiles><rootfile full-path=\"lied.musicxml\"/></rootfiles></container>"
        let data = try zip(["META-INF/container.xml": container, "lied.musicxml": content])
        XCTAssertEqual(labels(try build(data, "lied.mxl").song), ["E"])
    }

    func testErrors() throws {
        let error = { (data: Data, name: String) -> TabImportError? in
            do { _ = try TabFile(data: data, fileName: name); return nil } catch { return error as? TabImportError }
        }
        XCTAssertEqual(error(Data([1, 2, 3]), "alt.gp5"), .oldGuitarPro)
        XCTAssertEqual(error(Data([1, 2, 3]), "kaputt.gp"), .oldGuitarPro)
        XCTAssertEqual(error(Data("x".utf8), "lied.pdf"), .unknownFormat)
        XCTAssertEqual(error(Data("<kein xml".utf8), "lied.xml"), .damaged)
        XCTAssertEqual(error(score(["<note><rest/><duration>8</duration></note>"]), "leer.xml"), .noGuitar)
        let archive = try zip(["Content/score.gpif": gpif(tuning: "28 33 38 43")])
        XCTAssertEqual(error(archive, "bass.gp"), .noGuitar)
        // Abgeschnittene Archive dürfen nicht abstürzen.
        for length in stride(from: 0, to: archive.count, by: 37) { XCTAssertNotNil(error(archive.prefix(length), "teil.gp")) }
    }

    func testSongSurvivesSaving() throws {
        for song in MetalSongs.all {
            XCTAssertEqual(try JSONDecoder().decode(Song.self, from: JSONEncoder().encode(song)), song)
        }
    }

    func testUnknownChordsGetNamesAndFingers() {
        XCTAssertEqual(ChordShape(frets: [3, 2, 0, 0, 0, 3]).name, "G")
        XCTAssertEqual(ChordShape(frets: [7, 9, 9, 8, 7, 7]).name, "H")
        XCTAssertEqual(ChordShape(frets: [7, 9, 9, 8, 7, 7]).fingers, [1, 3, 4, 2, 1, 1])
        XCTAssertEqual(ChordShape(frets: [nil, nil, 12, 14, nil, nil]).name, "D5")
        XCTAssertEqual(ChordShape(frets: [nil, nil, nil, 9, 8, nil]).name, "E·G")
        XCTAssertEqual(ChordShape(frets: [2, nil, 0, 2, 3, nil]).name, "D/Fis")
    }
}
