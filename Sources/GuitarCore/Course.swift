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
                   exercise: .practice(["Am", "F", "C", "G"].flatMap { id -> [PracticeStep] in
                       let chord = Chords.shape(id)
                       let tones = chord.positions.suffix(5)
                       return (Array(tones) + tones.dropLast().dropFirst().reversed()).map {
                           PracticeStep.note(NoteStep($0, finger: chord.fingers[$0.string], heldChord: chord))
                       }
                   })),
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

    public static let lessons = levels.flatMap(\.lessons)

    public static func lesson(after id: String) -> Lesson? {
        guard let index = lessons.firstIndex(where: { $0.id == id }), index + 1 < lessons.count else { return nil }
        return lessons[index + 1]
    }

    /// Offen sind: alles bis zur ersten unerledigten Lektion, erledigte Lektionen und Stufen bis zum Einstieg.
    public static func isUnlocked(_ lesson: Lesson, completed: Set<String>, entryLevel: Int) -> Bool {
        if completed.contains(lesson.id) { return true }
        guard let index = lessons.firstIndex(where: { $0.id == lesson.id }) else { return false }
        if index == 0 || completed.contains(lessons[index - 1].id) { return true }
        guard let level = levels.first(where: { $0.lessons.contains { $0.id == lesson.id } }) else { return false }
        return level.id < entryLevel || (level.id == entryLevel && level.lessons.first?.id == lesson.id)
    }
}
