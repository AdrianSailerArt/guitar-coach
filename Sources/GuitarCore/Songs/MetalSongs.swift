import Foundation

/// Eigene Songs, geschrieben für diese App.
/// Schreibweise: `6:0` = Saite 6 (tiefe E-Saite), Bund 0. `E5` = Akkord aus `Chords`. `-` = Pause. `*3` = dreifache Länge. `|` = Taktstrich.
enum SongText {
    static func section(_ title: String, unit: Double = 0.5, times: Int = 1, _ text: String) -> SongSection {
        var events: [SongEvent] = []
        var bars: [Double] = []
        for _ in 0..<times {
            for bar in text.split(separator: "|") {
                let barStart = bars.reduce(0, +)
                var position = 0.0
                for token in bar.split(whereSeparator: \.isWhitespace) {
                    let parts = token.split(separator: "*")
                    let beats = unit * (parts.count > 1 ? Double(parts[1]) ?? 1 : 1)
                    if parts[0] != "-" { events.append(SongEvent(start: barStart + position, beats: beats, frets: frets(String(parts[0])))) }
                    position += beats
                }
                bars.append(position)
            }
        }
        return SongSection(title: title, bars: bars, events: events)
    }

    private static func frets(_ name: String) -> [Int?] {
        let parts = name.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2 else { return Chords.shape(name).frets }
        return (0..<6).map { $0 == 6 - parts[0] ? parts[1] : nil }
    }
}

public enum MetalSongs {
    private static let gallop = { (note: String) in "\(note)*2 \(note) \(note) \(note)*2 \(note) \(note)" }

    public static let all: [Song] = [
        Song(id: "s-doom", title: "Bleierner Himmel", artist: "Doom Metal, langsam und schwer",
             info: "Der leichteste Song: wenige Töne, lange Powerchords und viel Raum. Das Ais5 bringt den düsteren Klang.",
             tempo: 60, sections: [
                SongText.section("Intro", unit: 1, times: 2, "E5*3 A#5-1 | A5*4 | E5*3 G5-3 | F5-1*4"),
                SongText.section("Strophe", unit: 1, times: 2, "6:0*2 6:3 6:0 | 5:1*2 5:0*2 | 6:0*2 6:3 6:0 | 6:1*2 6:0*2"),
                SongText.section("Refrain", unit: 1, times: 2, "Em*4 | C*4 | Am*4 | Bm*4"),
                SongText.section("Solo", unit: 1, "3:9*2 3:7 4:9 | 2:8*3 3:9 | 2:10*2 2:8*2 | 3:9*4 | 1:7*2 2:10 2:8 | 3:9*2 3:7*2 | 4:9 3:7 4:9 4:7 | 5:7*4"),
                SongText.section("Schluss", unit: 1, "E5*4 | A#5-1*4 | E5*4 | -*4"),
             ]),
        Song(id: "s-heavy", title: "Eisenvogel", artist: "Klassischer Heavy Metal mit Galopp",
             info: "Eine Leadmelodie eröffnet, dann galoppiert die Strophe auf den tiefen Saiten. Der Refrain steht auf breiten Powerchords.",
             tempo: 120, sections: [
                SongText.section("Intro", times: 2, "4:9 4:9 3:7 3:9 2:8*2 3:9*2 | 2:8 3:9 3:7 4:9 4:10*4 | 4:9 4:10 3:7 3:9 2:7*2 3:7*2 | 3:9 3:7 4:9 3:7 3:9*4"),
                SongText.section("Strophe", times: 2, "\(gallop("6:0")) | 6:3*2 6:3 6:3 5:0*2 5:0 5:0 | \(gallop("6:0")) | 5:3*2 5:3 5:3 5:2*2 6:3*2"),
                SongText.section("Refrain", "E5*8 | C5-3*8 | G5-3*8 | D5-5*8 | E5*8 | C5-3*8 | D5-5*4 B5-2*4 | E5*8"),
                SongText.section("Solo", """
                    1:7 2:10 2:8 2:10 1:7*2 2:8*2 | 3:9 2:8 3:9 3:7 4:9*4 | 4:7 4:9 3:7 3:9 2:8 3:9 2:8 2:10 | 1:7*2 1:10*2 1:7*4 |
                    1:10 1:7 2:10 1:7 2:10 2:8 2:10 2:8 | 3:9 2:8 3:9 3:7 3:9*4 | 4:9 3:7 3:9 3:7 4:9 4:7 5:10 4:7 | 5:7*8
                    """),
                SongText.section("Schluss", "E5*4 D5-5*4 | C5-3*4 B5-2*4 | E5*8"),
             ]),
        Song(id: "s-power", title: "Letzte Festung", artist: "Power Metal in a-Moll",
             info: "Das Intro zupft ruhige Akkorde, dann treibt der Galopp. Im Solo sorgt das Gis für den barocken Klang.",
             tempo: 130, sections: [
                SongText.section("Intro", times: 2, "5:0 4:2 3:2 2:1 1:0 2:1 3:2 4:2 | 4:3 3:2 2:1 1:1 2:1 3:2 4:3 3:2 | 5:3 4:2 3:0 2:1 1:0 2:1 3:0 4:2 | 6:3 4:0 3:0 2:0 1:3 2:0 3:0 4:0"),
                SongText.section("Strophe", times: 2, "\(gallop("5:0")) | \(gallop("6:1")) | \(gallop("5:3")) | \(gallop("6:3"))"),
                SongText.section("Refrain", "F5-1*8 | G5-3*8 | A5-5*8 | C5-3*4 G5-3*4 | F5-1*8 | G5-3*8 | A5-5*8 | -*8"),
                SongText.section("Solo", """
                    4:7 3:5 2:5 1:5 2:5 3:5 4:7 3:5 | 4:6 3:4 2:5 1:4 2:5 3:4 4:6 3:4 | 1:5 1:4 1:5 1:7 1:8*4 | 1:7 1:5 1:4 2:6 2:5*4 |
                    2:5 2:6 1:4 1:5 1:7 1:5 1:4 2:6 | 2:5 3:7 3:5 3:4 4:7*4 | 4:6 3:4 2:5 1:4 1:7*4 | 1:5*8
                    """),
                SongText.section("Schluss", "A5-5*4 G5-3*4 | F5-1*4 G5-3*4 | A5-5*8"),
             ]),
        Song(id: "s-thrash", title: "Kettenbrecher", artist: "Thrash Metal, der schwerste der vier",
             info: "Durchgehende Achtel auf der tiefen E-Saite, dazwischen harte Akzente. Lerne jeden Abschnitt langsam und steigere dann das Tempo.",
             tempo: 140, sections: [
                SongText.section("Intro", times: 2, "6:0 6:0 6:0 5:1 6:0 6:0 5:2 5:1 | 6:0 6:0 6:0 6:3 6:0 6:0 6:5 6:3 | 6:0 6:0 6:0 5:1 6:0 6:0 5:2 5:1 | F5-1*2 G5-3*2 F#5-2*2 F5-1*2"),
                SongText.section("Strophe", times: 2, "6:0 6:0 6:1 6:0 6:0 6:3 6:1 6:0 | 6:0 6:0 6:1 6:0 5:2*2 5:1*2 | 6:0 6:0 6:1 6:0 6:0 6:3 6:1 6:0 | E5*4 F5-1*4"),
                SongText.section("Breakdown", "E5*3 6:0 6:0 6:0 F5-1*2 | E5*3 6:0 6:0 6:0 G5-3*2 | E5*3 6:0 6:0 6:0 F#5-2*2 | F5-1*4 E5*4"),
                SongText.section("Refrain", times: 2, "G5-3*4 A5-5*4 | C5-3*4 B5-2*4 | G5-3*4 A5-5*4 | E5*8"),
                SongText.section("Solo", times: 2, "1:7 2:10 2:8 1:7 2:10 2:8 1:7 2:8 | 1:8 2:10 2:8 1:8 2:10 2:8 1:8 1:7 | 2:10 2:8 3:9 2:8 3:9 3:7 4:9 4:10 | 4:9 4:7 5:10 5:8 5:7*4"),
                SongText.section("Schluss", "6:0 6:0 6:0 5:1 6:0 6:0 5:2 5:1 | F5-1*8 | E5*8"),
             ]),
    ]
}
