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

    private static func lesson(_ id: String, _ title: Localized, goal: Localized, text: Localized, tip: Localized, _ beats: [Beat]) -> Lesson {
        Lesson(id: id, title: title, goal: goal, text: text, tip: tip, exercise: .practice(beats.map(\.step)), beats: beats.map(\.beats))
    }

    static let all: [Lesson] = [
        lesson("t-strum-down", Localized("Nur Abschläge", "Downstrokes only"), goal: Localized("Ein ruhiger, gleichmäßiger Schlag.", "A calm, even strum."),
               text: Localized("Schlage Em viermal je Takt von oben nach unten. Die Bewegung kommt aus dem Handgelenk, der Arm bleibt locker.",
                               "Strum Em from top to bottom four times per bar. The movement comes from your wrist, your arm stays loose."),
               tip: Localized("Die App hört den Takt und den Akkord, aber nicht die Schlagrichtung. Achte selbst auf die Pfeile.",
                              "The app hears the beat and the chord, but not the strumming direction. Watch the arrows yourself."),
               (0..<4).flatMap { _ in bar("Em", quarters) }),
        lesson("t-strum-up", Localized("Auf und ab", "Down and up"), goal: Localized("Achtel im Wechselschlag.", "Eighth notes with alternate strumming."),
               text: Localized("Auf jeden Schlag geht die Hand nach unten, dazwischen nach oben. Beim Aufschlag reichen die hohen Saiten.",
                               "Your hand goes down on every beat and up in between. On upstrokes, the high strings are enough."),
               tip: Localized("Zähle „eins und zwei und“: Zahlen ab, „und“ auf.",
                              "Count “one and two and”: numbers down, “and” up."),
               ["Em", "Em", "Am", "Am"].flatMap { bar($0, eighths) }),
        lesson("t-strum-campfire", Localized("Lagerfeuer-Muster", "Campfire strum"), goal: Localized("Ab, ab-auf, auf-ab-auf.", "Down, down-up, up-down-up."),
               text: Localized("Mit diesem Muster begleitest du viele Lieder. Die Hand pendelt immer weiter, auch wenn sie die Saiten auf der Drei auslässt.",
                               "You can accompany lots of songs with this pattern. Your hand keeps swinging, even when it skips the strings on beat three."),
               tip: Localized("Übe das Muster erst auf einem Akkord, dann mit den Wechseln.",
                              "Practise the pattern on one chord first, then with the changes."),
               ["G", "D", "Em", "C"].flatMap { bar($0, campfire) }),
        lesson("t-hammer", Localized("Hammer-on"), goal: Localized("Zwei Töne mit einem Anschlag.", "Two notes from one pluck."),
               text: Localized("Zupfe den Ton im 5. Bund und lass den nächsten Finger wie einen kleinen Hammer auf die Saite fallen. Nur der erste Ton wird angeschlagen.",
                               "Pluck the note on fret 5 and let the next finger drop onto the string like a little hammer. Only the first note is plucked."),
               tip: Localized("Triff kurz hinter dem Bundstäbchen, dort klingt es am lautesten.",
                              "Land just behind the fret wire, that is where it sounds loudest."),
               pentatonic.flatMap { [note($0.0, 5, 1, 1), note($0.0, $0.1, $0.2, 1, .hammerOn)] }),
        lesson("t-pull", Localized("Pull-off"), goal: Localized("Denselben Weg wieder zurück.", "The same way back again."),
               text: Localized("Beide Finger liegen schon auf der Saite. Zupfe den hohen Ton und zieh den Finger leicht nach unten weg, dann klingt der 5. Bund.",
                               "Both fingers are already on the string. Pluck the higher note and pull the finger slightly downwards off the string so that fret 5 sounds."),
               tip: Localized("Nicht nur abheben: Der Finger zupft die Saite beim Loslassen ein wenig.",
                              "Don’t just lift it: your finger plucks the string a little as it lets go."),
               pentatonic.reversed().flatMap { [note($0.0, $0.1, $0.2, 1), note($0.0, 5, 1, 1, .pullOff)] }),
        lesson("t-legato", Localized("Hammer-on und Pull-off", "Hammer-on and pull-off"), goal: Localized("Drei Töne fließen ineinander.", "Three notes flowing together."),
               text: Localized("Einmal zupfen, aufschlagen, abziehen: drei Töne aus einem Anschlag. Der Zeigefinger bleibt die ganze Zeit liegen.",
                               "Pluck once, hammer on, pull off: three notes from one pluck. Your index finger stays down the whole time."),
               tip: Localized("Alle drei Töne sollen gleich lang und fast gleich laut sein.",
                              "All three notes should be equally long and almost equally loud."),
               [1, 2, 3, 2, 1, 2, 3, 2].flatMap { [note($0, 5, 1, 0.5), note($0, 7, 3, 0.5, .hammerOn), note($0, 5, 1, 1, .pullOff)] }),
        lesson("t-slide", Localized("Slide"), goal: Localized("Auf der Saite rutschen, ohne abzusetzen.", "Glide along the string without lifting."),
               text: Localized("Zupfe den 5. Bund und rutsche mit festem Druck in den 7., danach umgekehrt. Der Finger verlässt die Saite nie.",
                               "Pluck fret 5 and slide to fret 7 with firm pressure, then the other way round. Your finger never leaves the string."),
               tip: Localized("Schau auf den Zielbund, nicht auf den Finger.",
                              "Look at the target fret, not at your finger."),
               [3, 3, 2, 2].flatMap { [note($0, 5, 3, 1), note($0, 7, 3, 1, .slide), note($0, 7, 3, 1), note($0, 5, 3, 1, .slide)] }),
        lesson("t-bend-half", Localized("Bending: Halbton", "Bending: half step"), goal: Localized("Einen Ton genau einen Bund höher ziehen.", "Bend a note exactly one fret higher."),
               text: Localized("Spiel zuerst den 8. Bund, das ist dein Ziel. Dann zupfe den 7. und schieb die Saite nach oben, bis er genauso klingt.",
                               "Play fret 8 first, that is your target. Then pluck fret 7 and push the string up until it sounds the same."),
               tip: Localized("Zieh mit drei Fingern zugleich und dreh dabei das Handgelenk.",
                              "Bend with three fingers at once and turn your wrist as you do."),
               (0..<4).flatMap { _ in [note(3, 8, 4, 1), note(3, 7, 3, 1), note(3, 7, 3, 2, .bend(1))] }),
        lesson("t-bend-full", Localized("Bending: Ganzton", "Bending: whole step"), goal: Localized("Der Klang des Bluesrock.", "The sound of blues rock."),
               text: Localized("Diesmal liegt das Ziel zwei Bünde höher. Die Anzeige verrät dir, wie weit du noch ziehen musst.",
                               "This time the target is two frets higher. The meter tells you how much further to bend."),
               tip: Localized("Zu hoch gezogen klingt genauso schief wie zu tief. Vergleiche immer mit dem Zielton.",
                              "Bending too far sounds just as off as not bending far enough. Always compare with the target note."),
               (0..<4).flatMap { _ in [note(3, 9, 4, 1), note(3, 7, 3, 1), note(3, 7, 3, 2, .bend(2))] }),
        lesson("t-mute", Localized("Palm Mute", "Palm mute"), goal: Localized("Kurze, dumpfe Bässe.", "Short, muffled bass notes."),
               text: Localized("Leg den Handballen der Schlaghand ganz leicht direkt am Steg auf die Saiten. Der Ton bleibt erkennbar, klingt aber kurz.",
                               "Rest the heel of your strumming hand very lightly on the strings, right at the bridge. You can still make out the note, but it sounds short."),
               tip: Localized("Ist kein Ton mehr zu hören, liegt die Hand zu weit vorn oder zu fest auf.",
                              "If you can’t hear a note any more, your hand is too far forward or pressing too hard."),
               (0..<4).map { _ in chug(1) } + (0..<8).map { _ in chug(0.5) } + (0..<4).map { _ in chug(1) }),
        lesson("t-mute-open", Localized("Dämpfen und öffnen", "Mute and release"), goal: Localized("Leise Spannung, dann volle Kraft.", "Quiet tension, then full force."),
               text: Localized("Vier gedämpfte Achtel, dann ein offener Powerchord. Für den Akkord hebst du den Handballen kurz ab.",
                               "Four muted eighth notes, then an open power chord. Lift the heel of your hand briefly for the chord."),
               tip: Localized("Der Kontrast macht das Riff: Lass den Powerchord wirklich ausklingen.",
                              "The contrast makes the riff: really let the power chord ring out."),
               ["G5-3", "A5-5", "F5-1", "G5-3", "C5-3", "E5"].flatMap { id in (0..<4).map { _ in chug(0.5) } + [chord(id, 2)] }),
        lesson("t-riff", Localized("Alles zusammen", "All together"), goal: Localized("Ein Riff mit allen Techniken.", "A riff with every technique."),
               text: Localized("Palm Mutes, Hammer-on, Pull-off, Slide, Bending und zum Schluss ein Schlagmuster. Übe erst jeden Takt für sich.",
                               "Palm mutes, hammer-on, pull-off, slide, bending and a strumming pattern to finish. Practise each bar on its own first."),
               tip: Localized("Bleib langsam. Sauber klingt immer besser als schnell.",
                              "Stay slow. Clean always sounds better than fast."),
               (0..<4).map { _ in chug(0.5) } + [chord("E5", 2)]
                   + [note(1, 5, 1, 0.5), note(1, 7, 3, 0.5, .hammerOn), note(1, 5, 1, 1, .pullOff), note(2, 5, 1, 1), note(2, 7, 1, 1, .slide)]
                   + (0..<4).map { _ in chug(0.5) } + [chord("G5-3", 2)]
                   + [note(3, 7, 3, 1), note(3, 7, 3, 2, .bend(2)), note(3, 5, 1, 1)]
                   + bar("Em", campfire) + [chord("E5", 4)]),
    ]
}
