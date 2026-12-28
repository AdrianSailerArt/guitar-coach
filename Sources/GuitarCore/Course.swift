import Foundation

public enum Exercise: Sendable {
    case tuning
    case practice([PracticeStep])
}

public struct Lesson: Identifiable, Sendable {
    public let id: String
    public let title: String
    public let goal: String
    public let text: String
    public let tip: String
    public let exercise: Exercise
    /// Songs haben Abschnitte, einen eigenen Rhythmus und ein eigenes Tempo.
    public var song: Song? = nil
    /// Notenlängen in Schlägen. Ohne Angabe gilt der Rhythmus aus `score`.
    public var beats: [Double]? = nil
}

public struct Level: Identifiable, Sendable {
    public let id: Int
    public let title: String
    public let lessons: [Lesson]
}

private func melody(_ midis: [Int]) -> Exercise { notes(midis.map(Guitar.openPosition)) }
private func notes(_ positions: [FretPosition]) -> Exercise { .practice(Fingering.assign(positions).map { .note($0) }) }
private func chords(_ ids: String, rounds: Int = 1) -> Exercise {
    let shapes = ids.split(separator: " ").map { PracticeStep.chord(Chords.shape(String($0))) }
    return .practice((0..<rounds).flatMap { _ in shapes })
}
/// Akkorde greifen und die Saiten einzeln hinauf und hinunter zupfen, acht Töne je Akkord.
private func picked(_ ids: String) -> Exercise {
    .practice(ids.split(separator: " ").flatMap { id -> [PracticeStep] in
        let chord = Chords.shape(String(id))
        let tones = chord.positions.suffix(5)
        return (Array(tones) + tones.dropLast().dropFirst().reversed()).map {
            .note(NoteStep($0, finger: chord.fingers[$0.string], heldChord: chord))
        }
    })
}
/// Drei Schläge auf die leere tiefe E-Saite, dann ein Powerchord.
private func chugs(_ ids: String) -> Exercise {
    let low = PracticeStep.note(NoteStep(FretPosition(0, 0), finger: 0))
    return .practice(ids.split(separator: " ").flatMap { [low, low, low, .chord(Chords.shape(String($0)))] })
}
/// Alle Einzeltöne mit dem Handballen gedämpft.
private func palmMuted(_ exercise: Exercise) -> Exercise {
    guard case .practice(let steps) = exercise else { return exercise }
    return .practice(steps.map { step in
        guard case .note(let note) = step else { return step }
        return .note(NoteStep(note.position, finger: note.finger, technique: .palmMute))
    })
}
private func upAndDown(_ scale: [FretPosition]) -> Exercise { notes(scale + scale.reversed().dropFirst()) }

public enum Course {
    public static let levels: [Level] = [
        Level(id: 1, title: "Erste Töne", lessons: [
            Lesson(id: "1-tune", title: "Gitarre stimmen", goal: "Alle sechs Saiten sind richtig gestimmt.",
                   text: "Schlage eine Saite einzeln an und drehe langsam am Wirbel, bis die Anzeige in der Mitte steht. Beginne mit der tiefen E-Saite.",
                   tip: "Stimme immer von unten nach oben. Ist der Ton zu hoch, drehe erst etwas tiefer und dann wieder hinauf.",
                   exercise: .tuning),
            Lesson(id: "1-open", title: "Die leeren Saiten", goal: "Du kennst die Namen der sechs Saiten.",
                   text: "Spiele die Saiten ohne zu greifen, von der tiefsten zur höchsten und zurück: E, A, D, G, H, E.",
                   tip: "Merksatz: Eine alte Dame geht heute einkaufen.",
                   exercise: upAndDown((0...5).map { FretPosition($0, 0) })),
            Lesson(id: "1-fingers", title: "Vier Finger, vier Bünde", goal: "Jeder Finger hat seinen Bund.",
                   text: "Zeigefinger im 1. Bund, Mittelfinger im 2., Ringfinger im 3., kleiner Finger im 4. Bund. Erst auf der hohen E-Saite, dann auf der H-Saite.",
                   tip: "Drücke kurz hinter dem Bundstäbchen. So brauchst du am wenigsten Kraft.",
                   exercise: notes([5, 4].flatMap { string in (0...4).map { FretPosition(string, $0) } })),
            Lesson(id: "1-ode", title: "Ode an die Freude", goal: "Deine erste Melodie.",
                   text: "Beethovens Melodie braucht nur die beiden hohen Saiten. Spiele langsam und gleichmäßig.",
                   tip: "Lass jeden Ton klingen, bis du den nächsten greifst.",
                   exercise: melody([64, 64, 65, 67, 67, 65, 64, 62, 60, 60, 62, 64, 64, 62, 62,
                                     64, 64, 65, 67, 67, 65, 64, 62, 60, 60, 62, 64, 62, 60, 60])),
        ]),
        Level(id: 2, title: "Offene Akkorde", lessons: [
            Lesson(id: "2-em-am", title: "Em und Am", goal: "Zwei Mollakkorde sauber greifen.",
                   text: "Die Zahlen auf dem Griffbrett zeigen den Finger, ein × heißt: Saite nicht anschlagen. Schlage alle Saiten gemeinsam an.",
                   tip: "Zupfe die Saiten danach einzeln. Schnarrt eine, rücke den Finger näher ans Bundstäbchen.",
                   exercise: chords("Em Am", rounds: 4)),
            Lesson(id: "2-e-a-d", title: "E, A und D", goal: "Drei Durakkorde für viele Lieder.",
                   text: "Durakkorde klingen heller als Mollakkorde. Achte bei D darauf, nur die vier hohen Saiten anzuschlagen.",
                   tip: "Lass beim Wechsel einen Finger möglichst nah an der Saite.",
                   exercise: chords("A D E", rounds: 4)),
            Lesson(id: "2-g-c", title: "G und C", goal: "Die ersten größeren Griffe.",
                   text: "Bei G und C streckst du die Finger weiter. Stelle sie steil auf, damit die Nachbarsaiten frei klingen.",
                   tip: "Der Daumen liegt entspannt hinter dem Hals, etwa auf Höhe des Mittelfingers.",
                   exercise: chords("G C", rounds: 4)),
            Lesson(id: "2-progression", title: "Vier-Akkorde-Folge", goal: "G, D, Em und C flüssig wechseln.",
                   text: "Diese Folge steckt in unzähligen Popsongs. Wechsle erst, wenn der Akkord sauber klingt.",
                   tip: "Bewege alle Finger gleichzeitig, nicht nacheinander.",
                   exercise: chords("G D Em C", rounds: 3)),
        ]),
        Level(id: 3, title: "Melodie und Tonleiter", lessons: [
            Lesson(id: "3-c-major", title: "C-Dur-Tonleiter", goal: "Eine Tonleiter in der ersten Lage.",
                   text: "Von C bis C, hinauf und wieder hinunter. Alle Töne liegen in den ersten drei Bünden.",
                   tip: "Schlage abwechselnd ab und auf.",
                   exercise: melody([48, 50, 52, 53, 55, 57, 59, 60, 59, 57, 55, 53, 52, 50, 48])),
            Lesson(id: "3-jakob", title: "Bruder Jakob", goal: "Eine Melodie über drei Saiten.",
                   text: "Die Melodie wechselt zwischen G-, H- und hoher E-Saite. Der höchste Ton liegt im 5. Bund.",
                   tip: "Übe schwierige Stellen einzeln mit „Vorspielen“ als Vorlage.",
                   exercise: melody([60, 62, 64, 60, 60, 62, 64, 60, 64, 65, 67, 64, 65, 67,
                                     67, 69, 67, 65, 64, 60, 67, 69, 67, 65, 64, 60, 60, 55, 60, 60, 55, 60])),
            Lesson(id: "3-greensleeves", title: "Greensleeves", goal: "Ein Thema in Moll spielen.",
                   text: "Das alte englische Lied steht hier in a-Moll. Achte auf das Gis im 1. Bund der G-Saite.",
                   tip: "Lass die Finger auf den Saiten liegen, wenn der nächste Ton höher liegt.",
                   exercise: melody([57, 60, 62, 64, 65, 64, 62, 59, 55, 57, 59, 60, 57, 57, 56, 57, 59, 56, 52])),
            Lesson(id: "3-pentatonic", title: "a-Moll-Pentatonik", goal: "Die wichtigste Solotonleiter.",
                   text: "Fünf Töne pro Oktave, zwei pro Saite, ab dem 5. Bund. Zeigefinger im 5. Bund, die anderen folgen je Bund.",
                   tip: "Diese Form lässt sich verschieben: Ab dem 7. Bund ist es h-Moll.",
                   exercise: upAndDown(Guitar.scale(root: 45, intervals: [0, 3, 5, 7, 10], frets: 5...8))),
        ]),
        Level(id: 4, title: "Barré und Blues", lessons: [
            Lesson(id: "4-f", title: "Der Weg zum F", goal: "Vom kleinen Griff zum vollen Barré.",
                   text: "Fmaj7 ist die leichte Vorstufe. Beim F legt sich der Zeigefinger über alle sechs Saiten.",
                   tip: "Rolle den Zeigefinger leicht auf die Seite. Kraft kommt aus dem Arm, nicht aus dem Daumen.",
                   exercise: chords("Fmaj7 F C", rounds: 3)),
            Lesson(id: "4-bm-gm", title: "Hm und Gm", goal: "Barré in anderen Lagen.",
                   text: "Hm liegt im 2. Bund mit Grundton auf der A-Saite, Gm im 3. Bund mit Grundton auf der tiefen E-Saite.",
                   tip: "Mach Pausen. Barré braucht ein paar Wochen, bis er leicht fällt.",
                   exercise: chords("Bm Gm", rounds: 4)),
            Lesson(id: "4-sevenths", title: "Septakkorde", goal: "Der Klang des Blues.",
                   text: "Die kleine Septime macht Akkorde spannungsvoll. Vergleiche sie mit den Durakkorden aus Stufe 2.",
                   tip: "Bei H7 bleibt die tiefe E-Saite stumm.",
                   exercise: chords("E7 A7 D7 G7 B7", rounds: 2)),
            Lesson(id: "4-blues", title: "Blues in E", goal: "Die Akkordwechsel des 12-taktigen Blues.",
                   text: "Die Folge E7, A7, E7, H7, A7, E7, H7 trägt den ganzen Blues. Hier übst du die Wechsel ohne Takt.",
                   tip: "Zähle beim freien Spielen: vier Takte E7, zwei A7, zwei E7, dann je einen H7, A7, E7, H7.",
                   exercise: chords("E7 A7 E7 B7 A7 E7 B7", rounds: 2)),
        ]),
        Level(id: 5, title: "Lagenspiel und Solo", lessons: [
            Lesson(id: "5-blues-scale", title: "Bluestonleiter", goal: "Pentatonik mit Blue Note.",
                   text: "Zur a-Moll-Pentatonik kommt das Dis als Durchgangston. Es reibt sich und will weiter.",
                   tip: "Bleib nie auf der Blue Note stehen, außer du willst Spannung.",
                   exercise: upAndDown(Guitar.scale(root: 45, intervals: [0, 3, 5, 6, 7, 10], frets: 5...8))),
            Lesson(id: "5-pentatonic-2", title: "Pentatonik, zweite Lage", goal: "Das Griffbrett weiter öffnen.",
                   text: "Gleiche Töne, neue Position: Die zweite Form schließt oben an die erste an.",
                   tip: "Suche in jeder Lage zuerst alle Grundtöne A.",
                   exercise: upAndDown(Guitar.scale(root: 45, intervals: [0, 3, 5, 7, 10], frets: 7...10))),
            Lesson(id: "5-natural-minor", title: "a-Moll komplett", goal: "Alle sieben Töne in einer Lage.",
                   text: "Natürliches Moll ergänzt die Pentatonik um H und F. Damit spielst du ausdrucksvollere Linien.",
                   tip: "Spiele langsam genug, dass kein Ton abreißt.",
                   exercise: upAndDown(Guitar.scale(root: 45, intervals: [0, 2, 3, 5, 7, 8, 10], frets: 4...8))),
            Lesson(id: "5-arpeggio", title: "Akkorde zerlegen", goal: "Am, F, C und G als Einzeltöne.",
                   text: "Greife den ganzen Akkord und zupfe die Saiten nacheinander. So entsteht Fingerpicking.",
                   tip: "Der Daumen spielt die Basssaiten, Zeige-, Mittel- und Ringfinger die hohen Saiten.",
                   exercise: picked("Am F C G")),
        ]),
        Level(id: 6, title: "Profi", lessons: [
            Lesson(id: "6-251", title: "II-V-I in C-Dur", goal: "Die wichtigste Jazzverbindung.",
                   text: "Dm7, G7 und Cmaj7 liegen dicht beieinander zwischen dem 3. und 7. Bund. Führe die Stimmen mit möglichst kleinen Bewegungen.",
                   tip: "Achte auf Terz und Septime. Sie wandern höchstens einen Ganzton.",
                   exercise: chords("Dm7-5 G7-3 Cmaj7-3", rounds: 4)),
            Lesson(id: "6-minor-251", title: "II-V-I in a-Moll", goal: "Halbverminderte Akkorde einsetzen.",
                   text: "Hm7♭5 führt über E7 nach Am7. Diese Wendung findest du in vielen Jazzstandards.",
                   tip: "Dämpfe bei Hm7♭5 beide E-Saiten ab.",
                   exercise: chords("Bm7b5 E7 Am7", rounds: 4)),
            Lesson(id: "6-harmonic-minor", title: "Harmonisch Moll", goal: "Die Tonleiter zu E7 in a-Moll.",
                   text: "Das Gis erzeugt den Sprung von F nach Gis. Er gibt der Tonleiter ihren typischen Klang.",
                   tip: "Improvisiere danach frei über die Folge der letzten Lektion.",
                   exercise: upAndDown(Guitar.scale(root: 45, intervals: [0, 2, 3, 5, 7, 8, 11], frets: 4...8))),
            Lesson(id: "6-dorian", title: "A-Dorisch", goal: "Modal spielen.",
                   text: "Dorisch ist Moll mit großer Sexte, hier Fis. Das klingt heller als natürliches Moll.",
                   tip: "Betone das Fis, damit man den Modus hört.",
                   exercise: upAndDown(Guitar.scale(root: 45, intervals: [0, 2, 3, 5, 7, 9, 10], frets: 4...8))),
            Lesson(id: "6-neck", title: "Über den ganzen Hals", goal: "Ein Cmaj7-Arpeggio vom 3. bis zum 15. Bund.",
                   text: "Das Arpeggio wandert diagonal nach oben. Plane jeden Lagenwechsel, bevor du ihn spielst.",
                   tip: "Schau beim Wechsel auf den Zielbund, nicht auf die Hand.",
                   exercise: .practice({
                       // Je Saite greift der Zeigefinger tief und der kleine Finger hoch, dann wandert die Hand.
                       let path = [(1, 3, 1), (1, 7, 4), (2, 5, 1), (2, 9, 4), (3, 5, 1), (3, 9, 4),
                                   (4, 8, 1), (4, 12, 4), (5, 8, 1), (5, 12, 1), (5, 15, 4)]
                           .map { PracticeStep.note(NoteStep(FretPosition($0.0, $0.1), finger: $0.2)) }
                       return path + path.reversed().dropFirst()
                   }())),
        ]),
    ]

    /// Eigene Riffs und gemeinfreie Lieder. Immer offen, unabhängig vom Fortschritt im Kurs.
    public static let rock = Level(id: 7, title: "Rock", lessons: [
        Lesson(id: "r-power", title: "Erste Powerchords", goal: "Der Grundbaustein der Rockmusik.",
               text: "Powerchords haben nur Grundton und Quinte, weder Dur noch Moll. Schlage nur die zwei bis drei markierten Saiten an.",
               tip: "Die übrigen Saiten dämpfst du mit der flach aufliegenden Greifhand.",
               exercise: chords("E5 A5 D5 A5", rounds: 3)),
        Lesson(id: "r-shift", title: "Powerchords verschieben", goal: "Ein Griff, alle Tonarten.",
               text: "Zeige-, Ring- und kleiner Finger behalten ihre Form und rutschen gemeinsam über den Hals.",
               tip: "Löse beim Rutschen nur den Druck, nicht den Kontakt zur Saite.",
               exercise: chords("G5-3 C5-3 A5-5 D5-5", rounds: 3)),
        Lesson(id: "r-riff", title: "Riff in E", goal: "Ein treibendes Riff auf den tiefen Saiten.",
               text: "Die leere E-Saite treibt, dazwischen steigen kurze Töne auf. Spiele alles mit Abschlägen.",
               tip: "Lege den Handballen leicht auf den Steg, dann klingt das Riff kurz und druckvoll.",
               exercise: melody([40, 40, 43, 45, 40, 40, 47, 45, 40, 40, 43, 45, 46, 45, 43, 40])),
        Lesson(id: "r-three", title: "Drei-Akkorde-Rock", goal: "E, D und A mit Zug nach vorn.",
               text: "E klingt einen ganzen Takt, D und A teilen sich den nächsten. Daraus sind unzählige Rocksongs gebaut.",
               tip: "Greife D schon vor, während E noch klingt.",
               exercise: chords("E D A", rounds: 4)),
        Lesson(id: "r-boogie", title: "Boogie in A", goal: "Zwölf Takte Rock ’n’ Roll.",
               text: "Der Zeigefinger bleibt im 2. Bund liegen, der Ringfinger tippt im 4. Bund dazu. Immer nur zwei Saiten.",
               tip: "Das Muster bleibt gleich und wandert nur auf andere Saiten.",
               exercise: chords("A A A A D D A A E D A E".split(separator: " ").map { "\($0)5-2 \($0)6-2" }.joined(separator: " "))),
        Lesson(id: "r-rising-sun", title: "House of the Rising Sun", goal: "Ein Traditional, das Rockgeschichte schrieb.",
               text: "Das alte amerikanische Lied steht im Dreiertakt, ein Akkord pro Takt. Nur das lange E klingt zwei Takte.",
               tip: "Ist das F zu schwer, lass die zwei tiefen Saiten weg. Die App erkennt auch das kleine F.",
               exercise: chords("Am C D F Am C E Am C D F Am E Am E")),
        Lesson(id: "r-sailor", title: "Drunken Sailor", goal: "Ein Shanty, das auch Rockbands lieben.",
               text: "Das Seemannslied steht in A-Dorisch und bleibt in den ersten fünf Bünden. Die vielen gleichen Töne brauchen einen klaren Anschlag.",
               tip: "Schlage Achtel abwechselnd ab und auf.",
               exercise: melody([64, 64, 64, 64, 64, 64, 64, 57, 60, 64, 62, 62, 62, 62, 62, 62, 62, 55, 59, 62,
                                 64, 64, 64, 64, 64, 64, 64, 66, 67, 69, 67, 64, 62, 59, 57, 57])),
        Lesson(id: "r-solo", title: "Solo in a-Moll", goal: "Ein kurzes Rocksolo in der Pentatonik.",
               text: "Alle Töne liegen in der Form ab dem 5. Bund. Es passt über A5, C5 und D5.",
               tip: "Lass den letzten Ton lange stehen und bewege den Finger leicht, das ist Vibrato.",
               exercise: notes([(3, 5), (3, 7), (4, 5), (4, 8), (5, 5), (4, 8), (4, 5), (3, 7),
                                (4, 5), (3, 7), (3, 5), (2, 7), (3, 5), (2, 7), (2, 5), (2, 7)].map { FretPosition($0.0, $0.1) })),
        Lesson(id: "r-punk", title: "Punk-Powerchords", goal: "Schnelle Lagenwechsel mit einem Griff.",
               text: "Vier Powerchords, zwei Schläge pro Griff. Die Hand springt zwischen dem 1. und 5. Bund.",
               tip: "Schau auf den Zielbund des Zeigefingers, die anderen Finger folgen von allein.",
               exercise: chords("A5-5 F5-1 C5-3 G5-3", rounds: 4)),
        Lesson(id: "r-riff-a", title: "Riff in A", goal: "Ein Bluesrock-Riff mit Blue Note.",
               text: "Die leere A-Saite ist dein Anker. Das Dis im 1. Bund der D-Saite sorgt für die Reibung.",
               tip: "Spiele das Dis kurz und lauf sofort weiter.",
               exercise: melody([45, 45, 48, 50, 45, 51, 50, 48, 45, 45, 48, 50, 52, 50, 48, 45])),
        Lesson(id: "r-ballad", title: "Rockballade", goal: "Zerlegte Akkorde für ruhige Strophen.",
               text: "Greife Em, C, G und Am als ganze Akkorde und zupfe die Saiten in Achteln hinauf und hinunter.",
               tip: "Lass alle Töne ineinander klingen, bis der nächste Akkord kommt.",
               exercise: picked("Em C G Am")),
        Lesson(id: "r-canon", title: "Pachelbels Kanon", goal: "Die Barockfolge, die im Rock weiterlebt.",
               text: "Acht Akkorde, ein Takt pro Griff: D, A, Hm, Fism, G, D, G, A. Hm und Fism sind Barrégriffe.",
               tip: "Von Hm zu Fism bleibt der Zeigefinger im 2. Bund und legt sich über alle Saiten.",
               exercise: chords("D A Bm F#m G D G A")),
    ])

    /// Eigene Riffs und gemeinfreie Klassiker. Immer offen.
    public static let metal = Level(id: 8, title: "Metal-Übungen", lessons: [
        Lesson(id: "m-gallop", title: "Galopp", goal: "Der Rhythmus, der Metal antreibt.",
               text: "Lang, kurz, kurz: Dieses Muster läuft durch das ganze Riff. Dämpfe die Saiten mit dem Handballen am Steg.",
               tip: "Zähle „eins und-und, zwei und-und“ und bleib locker im Handgelenk.",
               exercise: palmMuted(melody([40, 40, 40, 40, 40, 40, 43, 43, 43, 45, 45, 45,
                                           40, 40, 40, 40, 40, 40, 47, 47, 47, 46, 45, 43]))),
        Lesson(id: "m-chug", title: "Chugs und Akzente", goal: "Gedämpfte Bässe gegen offene Powerchords.",
               text: "Drei gedämpfte Schläge auf die leere E-Saite, dann ein Powerchord mit vollem Druck.",
               tip: "Hebe den Handballen nur für den Powerchord vom Steg.",
               exercise: palmMuted(chugs("G5-3 A5-5 F5-1 G5-3 C5-3 A5-5 F#5-2 F5-1"))),
        Lesson(id: "m-chromatic", title: "Chromatisches Riff", goal: "Powerchords in Halbtonschritten.",
               text: "E5 bleibt der Mittelpunkt, dazwischen drängen F5, G5 und Fis5. Die kleinen Schritte klingen bedrohlich.",
               tip: "Rutsche mit der ganzen Hand, die Griffform bleibt gleich.",
               exercise: chords("E5 F5-1 E5 G5-3 E5 F#5-2 E5 F5-1", rounds: 2)),
        Lesson(id: "m-tritone", title: "Tritonus-Riff", goal: "Das Intervall des Teufels.",
               text: "Von E nach Ais sind es sechs Halbtöne. Dieser Sprung gibt dem Riff seinen düsteren Klang.",
               tip: "Greife das Ais fest im 1. Bund der A-Saite, sonst schnarrt es.",
               exercise: melody([40, 40, 46, 45, 40, 40, 43, 41, 40, 40, 46, 47, 46, 43, 41, 40])),
        Lesson(id: "m-phrygian", title: "E-Phrygisch", goal: "Die Tonleiter für Metal-Riffs.",
               text: "Der Halbton von E nach F direkt am Grundton macht Phrygisch so finster. Eine Oktave hinauf und zurück.",
               tip: "Erfinde danach ein eigenes Riff, das nur E, F und G benutzt.",
               exercise: melody([40, 41, 43, 45, 47, 48, 50, 52, 50, 48, 47, 45, 43, 41, 40, 40])),
        Lesson(id: "m-king", title: "In der Halle des Bergkönigs", goal: "Griegs Thema als Metal-Riff.",
               text: "Edvard Griegs Melodie steht hier in a-Moll auf den tiefen Saiten. Beginne leise und steigere Tempo und Lautstärke.",
               tip: "Schlage alle Achtel im Wechsel ab und auf.",
               exercise: melody([45, 47, 48, 50, 52, 48, 52, 51, 47, 51, 50, 46, 50,
                                 45, 47, 48, 50, 52, 48, 52, 57, 55, 52, 48, 52, 55])),
        Lesson(id: "m-toccata", title: "Toccata in d-Moll", goal: "Der berühmteste Orgelanfang auf der Gitarre.",
               text: "Der Anfang der Toccata, die Bach zugeschrieben wird. Der zweite Ruf antwortet eine Oktave tiefer.",
               tip: "Halte die langen Töne aus, die Pausenwirkung macht die Spannung.",
               exercise: melody([69, 67, 69, 67, 65, 64, 62, 61, 62, 57, 55, 57, 52, 53, 49, 50])),
        Lesson(id: "m-fifth", title: "Beethovens Fünfte", goal: "Das härteste Riff von 1808.",
               text: "Drei kurze Töne, ein langer: Das Schicksalsmotiv steht hier vereinfacht in e-Moll.",
               tip: "Alle drei kurzen Töne gleich laut, der lange bekommt Vibrato.",
               exercise: melody([59, 59, 59, 55, 57, 57, 57, 54, 59, 59, 59, 55, 60, 60, 60, 59, 67, 67, 67, 64,
                                 59, 59, 59, 54, 60, 60, 60, 59, 69, 69, 69, 66])),
        Lesson(id: "m-elise", title: "Für Elise", goal: "Ein Klavierklassiker als Metal-Melodie.",
               text: "Beethovens Thema pendelt zwischen E und Dis und fällt dann in gebrochene Akkorde.",
               tip: "Übe das Pendeln am Anfang einzeln, bis beide Töne gleich lang sind.",
               exercise: melody([64, 63, 64, 63, 64, 59, 62, 60, 57, 48, 52, 57, 59, 52, 56, 59, 60, 52, 64, 63,
                                 64, 63, 64, 59, 62, 60, 57, 48, 52, 57, 59, 52, 60, 59, 57])),
        Lesson(id: "m-neoclassic", title: "Neoklassisches Solo", goal: "Arpeggien durch a-Moll.",
               text: "Am, Dm und E als Einzeltöne über vier Saiten, das Gis bringt den barocken Klang. Alles liegt zwischen 4. und 7. Bund.",
               tip: "Hebe jeden Finger nach dem Ton leicht an, damit die Töne getrennt klingen.",
               exercise: notes([(2, 7), (3, 5), (4, 5), (5, 5), (4, 5), (3, 5),
                                (2, 7), (3, 7), (4, 6), (5, 5), (4, 6), (3, 7),
                                (2, 6), (3, 4), (4, 5), (5, 4), (4, 5), (3, 4),
                                (2, 7), (3, 5), (4, 5), (5, 5)].map { FretPosition($0.0, $0.1) })),
    ])

    /// Bereiche neben den Stufen, ohne Freischalten.
    public static let songs = Level(id: 9, title: "Metal-Songs", lessons: MetalSongs.all.map(\.lesson))
    public static let techniques = Level(id: 11, title: "Techniken", lessons: TechniqueLessons.all)
    public static let extras = [songs, rock, metal, techniques]

    public static let lessons = (levels + extras).flatMap(\.lessons)

    public static func lesson(after id: String) -> Lesson? {
        guard let index = lessons.firstIndex(where: { $0.id == id }), index + 1 < lessons.count else { return nil }
        return lessons[index + 1]
    }

    /// Kapitel für importierte Songs.
    public static let importedID = 10
    public static func imported(_ songs: [Song]) -> Level { Level(id: importedID, title: "Meine Songs", lessons: songs.map(\.lesson)) }

    /// Nächste unerledigte Lektion ab der Einstiegsstufe, danach übersprungene Stufen, zuletzt die freien Bereiche.
    public static func next(completed: Set<String>, entryLevel: Int) -> Lesson? {
        let ordered = levels.filter { $0.id >= entryLevel } + levels.filter { $0.id < entryLevel } + extras
        return ordered.flatMap(\.lessons).first { !completed.contains($0.id) }
    }

    /// Offen sind: alles bis zur ersten unerledigten Lektion, erledigte Lektionen und Stufen bis zum Einstieg.
    public static func isUnlocked(_ lesson: Lesson, completed: Set<String>, entryLevel: Int) -> Bool {
        if completed.contains(lesson.id) || extras.contains(where: { $0.lessons.contains { $0.id == lesson.id } }) { return true }
        guard let index = lessons.firstIndex(where: { $0.id == lesson.id }) else { return false }
        if index == 0 || completed.contains(lessons[index - 1].id) { return true }
        guard let level = levels.first(where: { $0.lessons.contains { $0.id == lesson.id } }) else { return false }
        return level.id < entryLevel || (level.id == entryLevel && level.lessons.first?.id == lesson.id)
    }
}
