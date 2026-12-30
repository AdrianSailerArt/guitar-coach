import Foundation

/// Eigene Songs, geschrieben für diese App.
/// Schreibweise: `6:0` = Saite 6 (tiefe E-Saite), Bund 0. `E5` = Akkord aus `Chords`. `-` = Pause. `*3` = dreifache Länge. `|` = Taktstrich.
enum SongText {
    static func section(_ title: Localized, unit: Double = 0.5, times: Int = 1, _ text: String) -> SongSection {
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
        Song(id: "s-doom", title: Localized("Bleierner Himmel", "Leaden Sky"), artist: Localized("Doom Metal, langsam und schwer", "Doom metal, slow and heavy"),
             info: Localized("Der leichteste Song: wenige Töne, lange Powerchords und viel Raum. Das Ais5 bringt den düsteren Klang.", "The easiest song: few notes, long power chords and plenty of space. The A♯5 adds the dark sound."),
             tempo: 60, sections: [
                SongText.section(Localized("Intro"), unit: 1, times: 2, "E5*3 A#5-1 | A5*4 | E5*3 G5-3 | F5-1*4"),
                SongText.section(Localized("Strophe", "Verse"), unit: 1, times: 2, "6:0*2 6:3 6:0 | 5:1*2 5:0*2 | 6:0*2 6:3 6:0 | 6:1*2 6:0*2"),
                SongText.section(Localized("Refrain", "Chorus"), unit: 1, times: 2, "Em*4 | C*4 | Am*4 | Bm*4"),
                SongText.section(Localized("Solo"), unit: 1, "3:9*2 3:7 4:9 | 2:8*3 3:9 | 2:10*2 2:8*2 | 3:9*4 | 1:7*2 2:10 2:8 | 3:9*2 3:7*2 | 4:9 3:7 4:9 4:7 | 5:7*4"),
                SongText.section(Localized("Schluss", "Outro"), unit: 1, "E5*4 | A#5-1*4 | E5*4 | -*4"),
             ]),
        Song(id: "s-heavy", title: Localized("Eisenvogel", "Iron Bird"), artist: Localized("Klassischer Heavy Metal mit Galopp", "Classic heavy metal with a gallop"),
             info: Localized("Eine Leadmelodie eröffnet, dann galoppiert die Strophe auf den tiefen Saiten. Der Refrain steht auf breiten Powerchords.", "A lead melody opens the song, then the verse gallops along on the low strings. The chorus rests on wide power chords."),
             tempo: 120, sections: [
                SongText.section(Localized("Intro"), times: 2, "4:9 4:9 3:7 3:9 2:8*2 3:9*2 | 2:8 3:9 3:7 4:9 4:10*4 | 4:9 4:10 3:7 3:9 2:7*2 3:7*2 | 3:9 3:7 4:9 3:7 3:9*4"),
                SongText.section(Localized("Strophe", "Verse"), times: 2, "\(gallop("6:0")) | 6:3*2 6:3 6:3 5:0*2 5:0 5:0 | \(gallop("6:0")) | 5:3*2 5:3 5:3 5:2*2 6:3*2"),
                SongText.section(Localized("Refrain", "Chorus"), "E5*8 | C5-3*8 | G5-3*8 | D5-5*8 | E5*8 | C5-3*8 | D5-5*4 B5-2*4 | E5*8"),
                SongText.section(Localized("Solo"), """
                    1:7 2:10 2:8 2:10 1:7*2 2:8*2 | 3:9 2:8 3:9 3:7 4:9*4 | 4:7 4:9 3:7 3:9 2:8 3:9 2:8 2:10 | 1:7*2 1:10*2 1:7*4 |
                    1:10 1:7 2:10 1:7 2:10 2:8 2:10 2:8 | 3:9 2:8 3:9 3:7 3:9*4 | 4:9 3:7 3:9 3:7 4:9 4:7 5:10 4:7 | 5:7*8
                    """),
                SongText.section(Localized("Schluss", "Outro"), "E5*4 D5-5*4 | C5-3*4 B5-2*4 | E5*8"),
             ]),
        Song(id: "s-power", title: Localized("Letzte Festung", "Last Fortress"), artist: Localized("Power Metal in a-Moll", "Power metal in A minor"),
             info: Localized("Das Intro zupft ruhige Akkorde, dann treibt der Galopp. Im Solo sorgt das Gis für den barocken Klang.", "The intro picks calm chords, then the gallop takes over. In the solo, the G♯ adds the baroque sound."),
             tempo: 130, sections: [
                SongText.section(Localized("Intro"), times: 2, "5:0 4:2 3:2 2:1 1:0 2:1 3:2 4:2 | 4:3 3:2 2:1 1:1 2:1 3:2 4:3 3:2 | 5:3 4:2 3:0 2:1 1:0 2:1 3:0 4:2 | 6:3 4:0 3:0 2:0 1:3 2:0 3:0 4:0"),
                SongText.section(Localized("Strophe", "Verse"), times: 2, "\(gallop("5:0")) | \(gallop("6:1")) | \(gallop("5:3")) | \(gallop("6:3"))"),
                SongText.section(Localized("Refrain", "Chorus"), "F5-1*8 | G5-3*8 | A5-5*8 | C5-3*4 G5-3*4 | F5-1*8 | G5-3*8 | A5-5*8 | -*8"),
                SongText.section(Localized("Solo"), """
                    4:7 3:5 2:5 1:5 2:5 3:5 4:7 3:5 | 4:6 3:4 2:5 1:4 2:5 3:4 4:6 3:4 | 1:5 1:4 1:5 1:7 1:8*4 | 1:7 1:5 1:4 2:6 2:5*4 |
                    2:5 2:6 1:4 1:5 1:7 1:5 1:4 2:6 | 2:5 3:7 3:5 3:4 4:7*4 | 4:6 3:4 2:5 1:4 1:7*4 | 1:5*8
                    """),
                SongText.section(Localized("Schluss", "Outro"), "A5-5*4 G5-3*4 | F5-1*4 G5-3*4 | A5-5*8"),
             ]),
        Song(id: "s-thrash", title: Localized("Kettenbrecher", "Chainbreaker"), artist: Localized("Thrash Metal, der schwerste der vier", "Thrash metal, the hardest of the four"),
             info: Localized("Durchgehende Achtel auf der tiefen E-Saite, dazwischen harte Akzente. Lerne jeden Abschnitt langsam und steigere dann das Tempo.", "Non-stop eighth notes on the low E string with hard accents in between. Learn each section slowly, then speed up."),
             tempo: 140, sections: [
                SongText.section(Localized("Intro"), times: 2, "6:0 6:0 6:0 5:1 6:0 6:0 5:2 5:1 | 6:0 6:0 6:0 6:3 6:0 6:0 6:5 6:3 | 6:0 6:0 6:0 5:1 6:0 6:0 5:2 5:1 | F5-1*2 G5-3*2 F#5-2*2 F5-1*2"),
                SongText.section(Localized("Strophe", "Verse"), times: 2, "6:0 6:0 6:1 6:0 6:0 6:3 6:1 6:0 | 6:0 6:0 6:1 6:0 5:2*2 5:1*2 | 6:0 6:0 6:1 6:0 6:0 6:3 6:1 6:0 | E5*4 F5-1*4"),
                SongText.section(Localized("Breakdown"), "E5*3 6:0 6:0 6:0 F5-1*2 | E5*3 6:0 6:0 6:0 G5-3*2 | E5*3 6:0 6:0 6:0 F#5-2*2 | F5-1*4 E5*4"),
                SongText.section(Localized("Refrain", "Chorus"), times: 2, "G5-3*4 A5-5*4 | C5-3*4 B5-2*4 | G5-3*4 A5-5*4 | E5*8"),
                SongText.section(Localized("Solo"), times: 2, "1:7 2:10 2:8 1:7 2:10 2:8 1:7 2:8 | 1:8 2:10 2:8 1:8 2:10 2:8 1:8 1:7 | 2:10 2:8 3:9 2:8 3:9 3:7 4:9 4:10 | 4:9 4:7 5:10 5:8 5:7*4"),
                SongText.section(Localized("Schluss", "Outro"), "6:0 6:0 6:0 5:1 6:0 6:0 5:2 5:1 | F5-1*8 | E5*8"),
             ]),
    ]
}
