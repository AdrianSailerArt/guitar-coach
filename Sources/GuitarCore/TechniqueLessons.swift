import Foundation

/// Zwölf Lektionen zu Schlag- und Greiftechniken. Jeder Schritt steht mit seiner Länge in Schlägen da.
enum TechniqueLessons {
    private typealias Beat = (step: PracticeStep, beats: Double)

    private static func note(_ string: Int, _ fret: Int, _ finger: Int, _ beats: Double, _ technique: Technique? = nil) -> Beat {
        (.note(NoteStep(FretPosition(string, fret), finger: finger, technique: technique)), beats)
    }

    private static func chord(_ id: String, _ beats: Double) -> Beat { (.chord(Chords.shape(id)), beats) }

    /// Ein Takt Schlagmuster: ↓ und ↑ mit ihren Längen.
    private static func bar(_ id: String, _ pattern: [(Strum.Direction, Double)]) -> [Beat] {
        pattern.enumerated().map { index, stroke in
            (.strum(Chords.shape(id), Strum(direction: stroke.0, checksChord: index == 0)), stroke.1)
        }
    }

    private static let quarters: [(Strum.Direction, Double)] = Array(repeating: (.down, 1), count: 4)
    private static let eighths: [(Strum.Direction, Double)] = (0..<8).map { ($0.isMultiple(of: 2) ? .down : .up, 0.5) }
    private static let campfire: [(Strum.Direction, Double)] = [(.down, 1), (.down, 0.5), (.up, 1), (.up, 0.5), (.down, 0.5), (.up, 0.5)]

    private static func chug(_ beats: Double) -> Beat { note(0, 0, 0, beats, .palmMute) }

    /// Hoher Bund der a-Moll-Pentatonik je Saite, der tiefe ist immer der 5.
    private static let pentatonic = [(0, 8, 4), (1, 7, 3), (2, 7, 3), (3, 7, 3), (4, 8, 4), (5, 8, 4)]

    private static func lesson(_ id: String, _ title: String, goal: String, text: String, tip: String, _ beats: [Beat]) -> Lesson {
        Lesson(id: id, title: title, goal: goal, text: text, tip: tip, exercise: .practice(beats.map(\.step)), beats: beats.map(\.beats))
    }

    static let all: [Lesson] = [
        lesson("t-strum-down", "Nur Abschläge", goal: "Ein ruhiger, gleichmäßiger Schlag.",
               text: "Schlage Em viermal je Takt von oben nach unten. Die Bewegung kommt aus dem Handgelenk, der Arm bleibt locker.",
               tip: "Die App hört den Takt und den Akkord, aber nicht die Schlagrichtung. Achte selbst auf die Pfeile.",
               (0..<4).flatMap { _ in bar("Em", quarters) }),
        lesson("t-strum-up", "Auf und ab", goal: "Achtel im Wechselschlag.",
               text: "Auf jeden Schlag geht die Hand nach unten, dazwischen nach oben. Beim Aufschlag reichen die hohen Saiten.",
               tip: "Zähle „eins und zwei und“: Zahlen ab, „und“ auf.",
               ["Em", "Em", "Am", "Am"].flatMap { bar($0, eighths) }),
        lesson("t-strum-campfire", "Lagerfeuer-Muster", goal: "Ab, ab-auf, auf-ab-auf.",
               text: "Mit diesem Muster begleitest du viele Lieder. Die Hand pendelt immer weiter, auch wenn sie die Saiten auf der Drei auslässt.",
               tip: "Übe das Muster erst auf einem Akkord, dann mit den Wechseln.",
               ["G", "D", "Em", "C"].flatMap { bar($0, campfire) }),
        lesson("t-hammer", "Hammer-on", goal: "Zwei Töne mit einem Anschlag.",
               text: "Zupfe den Ton im 5. Bund und lass den nächsten Finger wie einen kleinen Hammer auf die Saite fallen. Nur der erste Ton wird angeschlagen.",
               tip: "Triff kurz hinter dem Bundstäbchen, dort klingt es am lautesten.",
               pentatonic.flatMap { [note($0.0, 5, 1, 1), note($0.0, $0.1, $0.2, 1, .hammerOn)] }),
        lesson("t-pull", "Pull-off", goal: "Denselben Weg wieder zurück.",
               text: "Beide Finger liegen schon auf der Saite. Zupfe den hohen Ton und zieh den Finger leicht nach unten weg, dann klingt der 5. Bund.",
               tip: "Nicht nur abheben: Der Finger zupft die Saite beim Loslassen ein wenig.",
               pentatonic.reversed().flatMap { [note($0.0, $0.1, $0.2, 1), note($0.0, 5, 1, 1, .pullOff)] }),
        lesson("t-legato", "Hammer-on und Pull-off", goal: "Drei Töne fließen ineinander.",
               text: "Einmal zupfen, aufschlagen, abziehen: drei Töne aus einem Anschlag. Der Zeigefinger bleibt die ganze Zeit liegen.",
               tip: "Alle drei Töne sollen gleich lang und fast gleich laut sein.",
               [1, 2, 3, 2, 1, 2, 3, 2].flatMap { [note($0, 5, 1, 0.5), note($0, 7, 3, 0.5, .hammerOn), note($0, 5, 1, 1, .pullOff)] }),
        lesson("t-slide", "Slide", goal: "Auf der Saite rutschen, ohne abzusetzen.",
               text: "Zupfe den 5. Bund und rutsche mit festem Druck in den 7., danach umgekehrt. Der Finger verlässt die Saite nie.",
               tip: "Schau auf den Zielbund, nicht auf den Finger.",
               [3, 3, 2, 2].flatMap { [note($0, 5, 3, 1), note($0, 7, 3, 1, .slide), note($0, 7, 3, 1), note($0, 5, 3, 1, .slide)] }),
        lesson("t-bend-half", "Bending: Halbton", goal: "Einen Ton genau einen Bund höher ziehen.",
               text: "Spiel zuerst den 8. Bund, das ist dein Ziel. Dann zupfe den 7. und schieb die Saite nach oben, bis er genauso klingt.",
               tip: "Zieh mit drei Fingern zugleich und dreh dabei das Handgelenk.",
               (0..<4).flatMap { _ in [note(3, 8, 4, 1), note(3, 7, 3, 1), note(3, 7, 3, 2, .bend(1))] }),
        lesson("t-bend-full", "Bending: Ganzton", goal: "Der Klang des Bluesrock.",
               text: "Diesmal liegt das Ziel zwei Bünde höher. Die Anzeige verrät dir, wie weit du noch ziehen musst.",
               tip: "Zu hoch gezogen klingt genauso schief wie zu tief. Vergleiche immer mit dem Zielton.",
               (0..<4).flatMap { _ in [note(3, 9, 4, 1), note(3, 7, 3, 1), note(3, 7, 3, 2, .bend(2))] }),
        lesson("t-mute", "Palm Mute", goal: "Kurze, dumpfe Bässe.",
               text: "Leg den Handballen der Schlaghand ganz leicht direkt am Steg auf die Saiten. Der Ton bleibt erkennbar, klingt aber kurz.",
               tip: "Ist kein Ton mehr zu hören, liegt die Hand zu weit vorn oder zu fest auf.",
               (0..<4).map { _ in chug(1) } + (0..<8).map { _ in chug(0.5) } + (0..<4).map { _ in chug(1) }),
        lesson("t-mute-open", "Dämpfen und öffnen", goal: "Leise Spannung, dann volle Kraft.",
               text: "Vier gedämpfte Achtel, dann ein offener Powerchord. Für den Akkord hebst du den Handballen kurz ab.",
               tip: "Der Kontrast macht das Riff: Lass den Powerchord wirklich ausklingen.",
               ["G5-3", "A5-5", "F5-1", "G5-3", "C5-3", "E5"].flatMap { id in (0..<4).map { _ in chug(0.5) } + [chord(id, 2)] }),
        lesson("t-riff", "Alles zusammen", goal: "Ein Riff mit allen Techniken.",
               text: "Palm Mutes, Hammer-on, Pull-off, Slide, Bending und zum Schluss ein Schlagmuster. Übe erst jeden Takt für sich.",
               tip: "Bleib langsam. Sauber klingt immer besser als schnell.",
               (0..<4).map { _ in chug(0.5) } + [chord("E5", 2)]
                   + [note(1, 5, 1, 0.5), note(1, 7, 3, 0.5, .hammerOn), note(1, 5, 1, 1, .pullOff), note(2, 5, 1, 1), note(2, 7, 1, 1, .slide)]
                   + (0..<4).map { _ in chug(0.5) } + [chord("G5-3", 2)]
                   + [note(3, 7, 3, 1), note(3, 7, 3, 2, .bend(2)), note(3, 5, 1, 1)]
                   + bar("Em", campfire) + [chord("E5", 4)]),
    ]
}
