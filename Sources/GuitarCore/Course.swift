import Foundation

public enum Exercise: Sendable {
    case tuning
    case practice([PracticeStep])
    /// Nur ansehen und bestätigen.
    case reading
}

public struct Lesson: Identifiable, Sendable {
    public let id: String
    private let words: (title: Localized, goal: Localized, text: Localized, tip: Localized)
    public let exercise: Exercise
    /// Songs haben Abschnitte, einen eigenen Rhythmus und ein eigenes Tempo.
    public var song: Song? = nil
    /// Notenlängen in Schlägen. Ohne Angabe gilt der Rhythmus aus `score`.
    public var beats: [Double]? = nil
    /// Erklärseite vor der Übung.
    public var basics: Basics? = nil
    /// Lied zum Mitsingen, im Spielmodus läuft es ohne Halt durch.
    public var singAlong: SingAlong? = nil

    init(id: String, title: Localized, goal: Localized, text: Localized, tip: Localized, exercise: Exercise, song: Song? = nil, beats: [Double]? = nil, basics: Basics? = nil, singAlong: SingAlong? = nil) {
        self.id = id
        words = (title, goal, text, tip)
        self.exercise = exercise
        self.song = song
        self.beats = beats
        self.basics = basics
        self.singAlong = singAlong
    }

    public var title: String { words.title.text }
    /// Hat Töne oder Akkorde zum Spielen.
    public var hasExercise: Bool { if case .practice = exercise { true } else { false } }
    public var goal: String { words.goal.text }
    public var text: String { words.text.text }
    public var tip: String { words.tip.text }
}

public struct Level: Identifiable, Sendable {
    public let id: Int
    private let name: Localized
    public let lessons: [Lesson]

    init(id: Int, title: Localized, lessons: [Lesson]) {
        self.id = id
        name = title
        self.lessons = lessons
    }

    public var title: String { name.text }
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
        BasicLessons.level,
        Level(id: 1, title: Localized("Erste Töne", "First notes"), lessons: [
            Lesson(id: "1-tune", title: Localized("Gitarre stimmen", "Tune your guitar"), goal: Localized("Alle sechs Saiten sind richtig gestimmt.", "All six strings are in tune."),
                   text: Localized("Schlage eine Saite einzeln an und drehe langsam am Wirbel, bis die Anzeige in der Mitte steht. Beginne mit der tiefen E-Saite.",
                                   "Pluck one string at a time and slowly turn its tuning peg until the marker sits in the middle. Start with the low E string."),
                   tip: Localized("Stimme immer von unten nach oben. Ist der Ton zu hoch, drehe erst etwas tiefer und dann wieder hinauf.",
                                  "Always tune up to the note. If the string is too high, go a little below the note first and then back up."),
                   exercise: .tuning),
            Lesson(id: "1-open", title: Localized("Die leeren Saiten", "The open strings"), goal: Localized("Du kennst die Namen der sechs Saiten.", "You know the names of the six strings."),
                   text: Localized("Spiele die Saiten ohne zu greifen, von der tiefsten zur höchsten und zurück: E, A, D, G, H, E.",
                                   "Play the strings without fretting, from lowest to highest and back: E, A, D, G, B, E."),
                   tip: Localized("Merksatz: Eine alte Dame geht heute einkaufen.",
                                  "Memory aid: Eddie Ate Dynamite, Good Bye Eddie."),
                   exercise: upAndDown((0...5).map { FretPosition($0, 0) })),
            Lesson(id: "1-fingers", title: Localized("Vier Finger, vier Bünde", "Four fingers, four frets"), goal: Localized("Jeder Finger hat seinen Bund.", "Every finger has its own fret."),
                   text: Localized("Zeigefinger im 1. Bund, Mittelfinger im 2., Ringfinger im 3., kleiner Finger im 4. Bund. Erst auf der hohen E-Saite, dann auf der H-Saite.",
                                   "Index finger on fret 1, middle finger on fret 2, ring finger on fret 3, little finger on fret 4. First on the high E string, then on the B string."),
                   tip: Localized("Drücke kurz hinter dem Bundstäbchen. So brauchst du am wenigsten Kraft.",
                                  "Press just behind the fret wire. That takes the least strength."),
                   exercise: notes([5, 4].flatMap { string in (0...4).map { FretPosition(string, $0) } })),
            Lesson(id: "1-ode", title: Localized("Ode an die Freude", "Ode to Joy"), goal: Localized("Deine erste Melodie.", "Your first melody."),
                   text: Localized("Beethovens Melodie braucht nur die beiden hohen Saiten. Spiele langsam und gleichmäßig.",
                                   "Beethoven’s melody only needs the two highest strings. Play slowly and evenly."),
                   tip: Localized("Lass jeden Ton klingen, bis du den nächsten greifst.",
                                  "Let each note ring until you fret the next one."),
                   exercise: melody([64, 64, 65, 67, 67, 65, 64, 62, 60, 60, 62, 64, 64, 62, 62,
                                     64, 64, 65, 67, 67, 65, 64, 62, 60, 60, 62, 64, 62, 60, 60])),
        ]),
        Level(id: 2, title: Localized("Offene Akkorde", "Open chords"), lessons: [
            Lesson(id: "2-one-finger", title: Localized("Akkorde mit einem Finger", "One-finger chords"), goal: Localized("Drei Akkorde, je ein Finger.", "Three chords, one finger each."),
                   text: Localized("Ein Akkord sind mehrere Töne zugleich. Die Zahl auf dem Griffbrett zeigt den Finger, ein × heißt: Saite nicht anschlagen. Streiche nur über die Saiten ohne ×.",
                                   "A chord is several notes at once. The number on the fretboard shows which finger to use, an × means: don’t play this string. Only strum the strings without an ×."),
                   tip: Localized("Stelle den Finger steil auf die Spitze, damit er die Nachbarsaite nicht berührt.",
                                  "Stand your finger up on its tip so that it doesn’t touch the string next to it."),
                   exercise: chords("C-3 C-3 C-3 G7-1 G7-1 G7-1 Em-4 Em-4 Em-4")),
            Lesson(id: "2-first-change", title: Localized("Der erste Wechsel", "Your first change"), goal: Localized("Zwischen C und G7 wechseln.", "Change between C and G7."),
                   text: Localized("Der Zeigefinger bleibt im 1. Bund und wandert nur eine Saite weiter: bei C liegt er auf der H-Saite, bei G7 auf der hohen E-Saite.",
                                   "Your index finger stays on fret 1 and only moves over by one string: on the B string for C, on the high E string for G7."),
                   tip: Localized("Lass dir Zeit, die App wartet. Hebe den Finger nur so weit, dass er die Saite gerade loslässt.",
                                  "Take your time, the app waits. Lift your finger only just off the string."),
                   exercise: chords("C-3 G7-1", rounds: 6)),
            Lesson(id: "2-augustin", title: Localized("O du lieber Augustin", "Did You Ever See a Lassie?"), goal: Localized("Dein erstes Lied mit Akkorden.", "Your first song with chords."),
                   text: Localized("Das alte Volkslied braucht nur C und G7. Schlage einmal je Takt an und singe dazu. Das „O“ kommt vor dem ersten Schlag.",
                                   "This old folk song only needs C and G7. Strum once per bar and sing along. “Did you” comes before the first strum."),
                   tip: Localized("Zähle „eins, zwei, drei“ und schlage auf die Eins. Im Modus „Spielen“ läuft der Takt mit.",
                                  "Count “one, two, three” and strum on one. In “Play” mode the beat runs along with you."),
                   exercise: chords("C-3 C-3 G7-1 C-3 C-3 C-3 G7-1 C-3 G7-1 C-3 G7-1 C-3 C-3 C-3 G7-1 C-3")),
            Lesson(id: "2-grow", title: Localized("Vom kleinen zum vollen Griff", "From small to full chords"), goal: Localized("Em und C auf allen Saiten.", "Em and C in full."),
                   text: Localized("Jeder Griff wächst um einen Finger. Die Finger, die schon liegen, bleiben liegen: bei Em der Ringfinger, bei C der Zeigefinger.",
                                   "Each chord grows one finger at a time. The fingers already in place stay there: your ring finger for Em, your index finger for C."),
                   tip: Localized("Klingt der volle Griff nicht, geh einen Schritt zurück und spiele wieder den kleinen.",
                                  "If the full chord doesn’t ring, take a step back and play the small one again."),
                   exercise: chords("Em-4 Em Em-4 Em C-3 C-4 C C-3 C-4 C")),
            Lesson(id: "2-em-am", title: Localized("Em und Am", "Em and Am"), goal: Localized("Zwei Mollakkorde sauber greifen.", "Fret two minor chords cleanly."),
                   text: Localized("Die Zahlen auf dem Griffbrett zeigen den Finger, ein × heißt: Saite nicht anschlagen. Schlage alle Saiten gemeinsam an.",
                                   "The numbers on the fretboard show which finger to use, an × means: don’t play this string. Strum all the strings together."),
                   tip: Localized("Zupfe die Saiten danach einzeln. Schnarrt eine, rücke den Finger näher ans Bundstäbchen.",
                                  "Then pluck the strings one by one. If one buzzes, move your finger closer to the fret wire."),
                   exercise: chords("Em Am", rounds: 4)),
            Lesson(id: "2-e-a-d", title: Localized("E, A und D", "E, A and D"), goal: Localized("Drei Durakkorde für viele Lieder.", "Three major chords for lots of songs."),
                   text: Localized("Durakkorde klingen heller als Mollakkorde. Achte bei D darauf, nur die vier hohen Saiten anzuschlagen.",
                                   "Major chords sound brighter than minor chords. With D, make sure you only strum the four highest strings."),
                   tip: Localized("Lass beim Wechsel einen Finger möglichst nah an der Saite.",
                                  "When changing chords, keep one finger as close to the string as you can."),
                   exercise: chords("A D E", rounds: 4)),
            Lesson(id: "2-g-c", title: Localized("G und C", "G and C"), goal: Localized("Die ersten größeren Griffe.", "Your first bigger stretches."),
                   text: Localized("Bei G und C streckst du die Finger weiter. Stelle sie steil auf, damit die Nachbarsaiten frei klingen.",
                                   "G and C stretch your fingers further apart. Keep them steep so the neighbouring strings can ring."),
                   tip: Localized("Der Daumen liegt entspannt hinter dem Hals, etwa auf Höhe des Mittelfingers.",
                                  "Rest your thumb loosely behind the neck, roughly level with your middle finger."),
                   exercise: chords("G C", rounds: 4)),
            Lesson(id: "2-changes", title: Localized("Schneller wechseln", "Faster changes"), goal: Localized("Finger liegen lassen oder gemeinsam verschieben.", "Keep fingers down or move them together."),
                   text: Localized("Von Am zu C wandert nur der Ringfinger, die anderen bleiben liegen. Von E zu Am rückt die ganze Form eine Saite weiter.",
                                   "From Am to C only your ring finger moves, the others stay put. From E to Am the whole shape moves over by one string."),
                   tip: Localized("Übe erst ohne Anschlag: greifen, lösen, greifen. Dann mit Klang.",
                                  "Practise without strumming first: press, release, press. Then add the sound."),
                   exercise: chords("Am C Am C Am C Am C E Am E Am E Am E Am")),
            Lesson(id: "2-progression", title: Localized("Vier-Akkorde-Folge", "Four-chord progression"), goal: Localized("G, D, Em und C flüssig wechseln.", "Change smoothly between G, D, Em and C."),
                   text: Localized("Diese Folge steckt in unzähligen Popsongs. Wechsle erst, wenn der Akkord sauber klingt.",
                                   "This progression is in countless pop songs. Don’t change until the chord sounds clean."),
                   tip: Localized("Bewege alle Finger gleichzeitig, nicht nacheinander.",
                                  "Move all your fingers at once, not one after another."),
                   exercise: chords("G D Em C", rounds: 3)),
        ]),
        Level(id: 3, title: Localized("Melodie und Tonleiter", "Melody and scales"), lessons: [
            Lesson(id: "3-c-major", title: Localized("C-Dur-Tonleiter", "C major scale"), goal: Localized("Eine Tonleiter in der ersten Lage.", "A scale in first position."),
                   text: Localized("Von C bis C, hinauf und wieder hinunter. Alle Töne liegen in den ersten drei Bünden.",
                                   "From C to C, up and back down. All the notes are within the first three frets."),
                   tip: Localized("Schlage abwechselnd ab und auf.",
                                  "Alternate downstrokes and upstrokes."),
                   exercise: melody([48, 50, 52, 53, 55, 57, 59, 60, 59, 57, 55, 53, 52, 50, 48])),
            Lesson(id: "3-jakob", title: Localized("Bruder Jakob", "Frère Jacques"), goal: Localized("Eine Melodie über drei Saiten.", "A melody across three strings."),
                   text: Localized("Die Melodie wechselt zwischen G-, H- und hoher E-Saite. Der höchste Ton liegt im 5. Bund.",
                                   "The melody moves between the G, B and high E strings. The highest note is on fret 5."),
                   tip: Localized("Übe schwierige Stellen einzeln mit „Vorspielen“ als Vorlage.",
                                  "Practise tricky spots on their own, using “Listen” as a guide."),
                   exercise: melody([60, 62, 64, 60, 60, 62, 64, 60, 64, 65, 67, 64, 65, 67,
                                     67, 69, 67, 65, 64, 60, 67, 69, 67, 65, 64, 60, 60, 55, 60, 60, 55, 60])),
            Lesson(id: "3-greensleeves", title: Localized("Greensleeves"), goal: Localized("Ein Thema in Moll spielen.", "Play a theme in a minor key."),
                   text: Localized("Das alte englische Lied steht hier in a-Moll. Achte auf das Gis im 1. Bund der G-Saite.",
                                   "This old English song is in A minor here. Watch out for the G♯ on fret 1 of the G string."),
                   tip: Localized("Lass die Finger auf den Saiten liegen, wenn der nächste Ton höher liegt.",
                                  "Keep your fingers on the strings when the next note is higher."),
                   exercise: melody([57, 60, 62, 64, 65, 64, 62, 59, 55, 57, 59, 60, 57, 57, 56, 57, 59, 56, 52])),
            Lesson(id: "3-pentatonic", title: Localized("a-Moll-Pentatonik", "A minor pentatonic"), goal: Localized("Die wichtigste Solotonleiter.", "The most important scale for solos."),
                   text: Localized("Fünf Töne pro Oktave, zwei pro Saite, ab dem 5. Bund. Zeigefinger im 5. Bund, die anderen folgen je Bund.",
                                   "Five notes per octave, two per string, starting at fret 5. Index finger on fret 5, the others follow one per fret."),
                   tip: Localized("Diese Form lässt sich verschieben: Ab dem 7. Bund ist es h-Moll.",
                                  "You can move this shape: starting at fret 7, it becomes B minor."),
                   exercise: upAndDown(Guitar.scale(root: 45, intervals: [0, 3, 5, 7, 10], frets: 5...8))),
        ]),
        Level(id: 4, title: Localized("Barré und Blues", "Barre and blues"), lessons: [
            Lesson(id: "4-f", title: Localized("Der Weg zum F", "The road to F"), goal: Localized("Vom kleinen Griff zum vollen Barré.", "From the small shape to the full barre."),
                   text: Localized("Fmaj7 ist die leichte Vorstufe. Beim F legt sich der Zeigefinger über alle sechs Saiten.",
                                   "Fmaj7 is the easy first step. For F, your index finger lies across all six strings."),
                   tip: Localized("Rolle den Zeigefinger leicht auf die Seite. Kraft kommt aus dem Arm, nicht aus dem Daumen.",
                                  "Roll your index finger slightly onto its side. The strength comes from your arm, not your thumb."),
                   exercise: chords("Fmaj7 F C", rounds: 3)),
            Lesson(id: "4-bm-gm", title: Localized("Hm und Gm", "Bm and Gm"), goal: Localized("Barré in anderen Lagen.", "Barre chords in other positions."),
                   text: Localized("Hm liegt im 2. Bund mit Grundton auf der A-Saite, Gm im 3. Bund mit Grundton auf der tiefen E-Saite.",
                                   "Bm is at fret 2 with its root on the A string, Gm is at fret 3 with its root on the low E string."),
                   tip: Localized("Mach Pausen. Barré braucht ein paar Wochen, bis er leicht fällt.",
                                  "Take breaks. Barre chords need a few weeks before they feel easy."),
                   exercise: chords("Bm Gm", rounds: 4)),
            Lesson(id: "4-sevenths", title: Localized("Septakkorde", "Seventh chords"), goal: Localized("Der Klang des Blues.", "The sound of the blues."),
                   text: Localized("Die kleine Septime macht Akkorde spannungsvoll. Vergleiche sie mit den Durakkorden aus Stufe 2.",
                                   "The minor seventh adds tension to a chord. Compare these with the major chords from level 2."),
                   tip: Localized("Bei H7 bleibt die tiefe E-Saite stumm.",
                                  "The low E string stays silent for B7."),
                   exercise: chords("E7 A7 D7 G7 B7", rounds: 2)),
            Lesson(id: "4-blues", title: Localized("Blues in E"), goal: Localized("Die Akkordwechsel des 12-taktigen Blues.", "The chord changes of the 12-bar blues."),
                   text: Localized("Die Folge E7, A7, E7, H7, A7, E7, H7 trägt den ganzen Blues. Hier übst du die Wechsel ohne Takt.",
                                   "The sequence E7, A7, E7, B7, A7, E7, B7 carries the whole blues. Here you practise the changes without a beat."),
                   tip: Localized("Zähle beim freien Spielen: vier Takte E7, zwei A7, zwei E7, dann je einen H7, A7, E7, H7.",
                                  "When you play freely, count: four bars of E7, two of A7, two of E7, then one each of B7, A7, E7, B7."),
                   exercise: chords("E7 A7 E7 B7 A7 E7 B7", rounds: 2)),
        ]),
        Level(id: 5, title: Localized("Lagenspiel und Solo", "Positions and solos"), lessons: [
            Lesson(id: "5-blues-scale", title: Localized("Bluestonleiter", "Blues scale"), goal: Localized("Pentatonik mit Blue Note.", "The pentatonic with the blue note."),
                   text: Localized("Zur a-Moll-Pentatonik kommt das Dis als Durchgangston. Es reibt sich und will weiter.",
                                   "The A minor pentatonic gains D♯ as a passing note. It rubs and wants to move on."),
                   tip: Localized("Bleib nie auf der Blue Note stehen, außer du willst Spannung.",
                                  "Never rest on the blue note unless you want tension."),
                   exercise: upAndDown(Guitar.scale(root: 45, intervals: [0, 3, 5, 6, 7, 10], frets: 5...8))),
            Lesson(id: "5-pentatonic-2", title: Localized("Pentatonik, zweite Lage", "Pentatonic, second position"), goal: Localized("Das Griffbrett weiter öffnen.", "Open up more of the fretboard."),
                   text: Localized("Gleiche Töne, neue Position: Die zweite Form schließt oben an die erste an.",
                                   "Same notes, new position: the second shape continues where the first one ends."),
                   tip: Localized("Suche in jeder Lage zuerst alle Grundtöne A.",
                                  "In every position, find all the root notes (A) first."),
                   exercise: upAndDown(Guitar.scale(root: 45, intervals: [0, 3, 5, 7, 10], frets: 7...10))),
            Lesson(id: "5-natural-minor", title: Localized("a-Moll komplett", "Complete A minor"), goal: Localized("Alle sieben Töne in einer Lage.", "All seven notes in one position."),
                   text: Localized("Natürliches Moll ergänzt die Pentatonik um H und F. Damit spielst du ausdrucksvollere Linien.",
                                   "Natural minor adds B and F to the pentatonic, so you can play more expressive lines."),
                   tip: Localized("Spiele langsam genug, dass kein Ton abreißt.",
                                  "Play slowly enough that no note breaks off."),
                   exercise: upAndDown(Guitar.scale(root: 45, intervals: [0, 2, 3, 5, 7, 8, 10], frets: 4...8))),
            Lesson(id: "5-arpeggio", title: Localized("Akkorde zerlegen", "Breaking up chords"), goal: Localized("Am, F, C und G als Einzeltöne.", "Am, F, C and G as single notes."),
                   text: Localized("Greife den ganzen Akkord und zupfe die Saiten nacheinander. So entsteht Fingerpicking.",
                                   "Fret the whole chord and pluck the strings one after another. That is how fingerpicking starts."),
                   tip: Localized("Der Daumen spielt die Basssaiten, Zeige-, Mittel- und Ringfinger die hohen Saiten.",
                                  "Your thumb plays the bass strings, your index, middle and ring fingers play the high strings."),
                   exercise: picked("Am F C G")),
        ]),
        Level(id: 6, title: Localized("Profi", "Pro"), lessons: [
            Lesson(id: "6-251", title: Localized("II-V-I in C-Dur", "II-V-I in C major"), goal: Localized("Die wichtigste Jazzverbindung.", "The most important progression in jazz."),
                   text: Localized("Dm7, G7 und Cmaj7 liegen dicht beieinander zwischen dem 3. und 7. Bund. Führe die Stimmen mit möglichst kleinen Bewegungen.",
                                   "Dm7, G7 and Cmaj7 sit close together between frets 3 and 7. Move each voice as little as possible."),
                   tip: Localized("Achte auf Terz und Septime. Sie wandern höchstens einen Ganzton.",
                                  "Watch the third and the seventh. They move by a whole step at most."),
                   exercise: chords("Dm7-5 G7-3 Cmaj7-3", rounds: 4)),
            Lesson(id: "6-minor-251", title: Localized("II-V-I in a-Moll", "II-V-I in A minor"), goal: Localized("Halbverminderte Akkorde einsetzen.", "Use half-diminished chords."),
                   text: Localized("Hm7♭5 führt über E7 nach Am7. Diese Wendung findest du in vielen Jazzstandards.",
                                   "Bm7♭5 leads through E7 to Am7. You’ll find this progression in many jazz standards."),
                   tip: Localized("Dämpfe bei Hm7♭5 beide E-Saiten ab.",
                                  "Mute both E strings for Bm7♭5."),
                   exercise: chords("Bm7b5 E7 Am7", rounds: 4)),
            Lesson(id: "6-harmonic-minor", title: Localized("Harmonisch Moll", "Harmonic minor"), goal: Localized("Die Tonleiter zu E7 in a-Moll.", "The scale that fits E7 in A minor."),
                   text: Localized("Das Gis erzeugt den Sprung von F nach Gis. Er gibt der Tonleiter ihren typischen Klang.",
                                   "The G♯ creates the leap from F to G♯. It gives the scale its typical sound."),
                   tip: Localized("Improvisiere danach frei über die Folge der letzten Lektion.",
                                  "Afterwards, improvise freely over the progression from the last lesson."),
                   exercise: upAndDown(Guitar.scale(root: 45, intervals: [0, 2, 3, 5, 7, 8, 11], frets: 4...8))),
            Lesson(id: "6-dorian", title: Localized("A-Dorisch", "A Dorian"), goal: Localized("Modal spielen.", "Play modally."),
                   text: Localized("Dorisch ist Moll mit großer Sexte, hier Fis. Das klingt heller als natürliches Moll.",
                                   "Dorian is minor with a major sixth, here F♯. It sounds brighter than natural minor."),
                   tip: Localized("Betone das Fis, damit man den Modus hört.",
                                  "Emphasise the F♯ so the mode comes through."),
                   exercise: upAndDown(Guitar.scale(root: 45, intervals: [0, 2, 3, 5, 7, 9, 10], frets: 4...8))),
            Lesson(id: "6-neck", title: Localized("Über den ganzen Hals", "Across the whole neck"), goal: Localized("Ein Cmaj7-Arpeggio vom 3. bis zum 15. Bund.", "A Cmaj7 arpeggio from fret 3 to fret 15."),
                   text: Localized("Das Arpeggio wandert diagonal nach oben. Plane jeden Lagenwechsel, bevor du ihn spielst.",
                                   "The arpeggio climbs diagonally. Plan every position shift before you play it."),
                   tip: Localized("Schau beim Wechsel auf den Zielbund, nicht auf die Hand.",
                                  "When you shift, look at the target fret, not at your hand."),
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
    public static let rock = Level(id: 7, title: Localized("Rock"), lessons: [
        Lesson(id: "r-power", title: Localized("Erste Powerchords", "First power chords"), goal: Localized("Der Grundbaustein der Rockmusik.", "The building block of rock."),
               text: Localized("Powerchords haben nur Grundton und Quinte, weder Dur noch Moll. Schlage nur die zwei bis drei markierten Saiten an.",
                               "Power chords contain only the root and the fifth, so they are neither major nor minor. Play only the two or three marked strings."),
               tip: Localized("Die übrigen Saiten dämpfst du mit der flach aufliegenden Greifhand.",
                              "Mute the other strings by laying your fretting hand flat across them."),
               exercise: chords("E5 A5 D5 A5", rounds: 3)),
        Lesson(id: "r-shift", title: Localized("Powerchords verschieben", "Moving power chords"), goal: Localized("Ein Griff, alle Tonarten.", "One shape, every key."),
               text: Localized("Zeige-, Ring- und kleiner Finger behalten ihre Form und rutschen gemeinsam über den Hals.",
                               "Your index, ring and little fingers keep their shape and slide along the neck together."),
               tip: Localized("Löse beim Rutschen nur den Druck, nicht den Kontakt zur Saite.",
                              "As you slide, release only the pressure, not the contact with the string."),
               exercise: chords("G5-3 C5-3 A5-5 D5-5", rounds: 3)),
        Lesson(id: "r-riff", title: Localized("Riff in E"), goal: Localized("Ein treibendes Riff auf den tiefen Saiten.", "A driving riff on the low strings."),
               text: Localized("Die leere E-Saite treibt, dazwischen steigen kurze Töne auf. Spiele alles mit Abschlägen.",
                               "The open E string drives it, with short notes climbing in between. Play everything with downstrokes."),
               tip: Localized("Lege den Handballen leicht auf den Steg, dann klingt das Riff kurz und druckvoll.",
                              "Rest the heel of your hand lightly on the bridge to make the riff sound short and punchy."),
               exercise: melody([40, 40, 43, 45, 40, 40, 47, 45, 40, 40, 43, 45, 46, 45, 43, 40])),
        Lesson(id: "r-three", title: Localized("Drei-Akkorde-Rock", "Three-chord rock"), goal: Localized("E, D und A mit Zug nach vorn.", "E, D and A with forward drive."),
               text: Localized("E klingt einen ganzen Takt, D und A teilen sich den nächsten. Daraus sind unzählige Rocksongs gebaut.",
                               "E rings for a whole bar, D and A share the next one. Countless rock songs are built on this."),
               tip: Localized("Greife D schon vor, während E noch klingt.",
                              "Get ready for D while E is still ringing."),
               exercise: chords("E D A", rounds: 4)),
        Lesson(id: "r-boogie", title: Localized("Boogie in A"), goal: Localized("Zwölf Takte Rock ’n’ Roll.", "Twelve bars of rock ’n’ roll."),
               text: Localized("Der Zeigefinger bleibt im 2. Bund liegen, der Ringfinger tippt im 4. Bund dazu. Immer nur zwei Saiten.",
                               "Your index finger stays on fret 2 while your ring finger taps fret 4. Only ever two strings at a time."),
               tip: Localized("Das Muster bleibt gleich und wandert nur auf andere Saiten.",
                              "The pattern stays the same and just moves to other strings."),
               exercise: chords("A A A A D D A A E D A E".split(separator: " ").map { "\($0)5-2 \($0)6-2" }.joined(separator: " "))),
        Lesson(id: "r-rising-sun", title: Localized("House of the Rising Sun"), goal: Localized("Ein Traditional, das Rockgeschichte schrieb.", "A traditional song that made rock history."),
               text: Localized("Das alte amerikanische Lied steht im Dreiertakt, ein Akkord pro Takt. Nur das lange E klingt zwei Takte.",
                               "This old American song is in triple time, one chord per bar. Only the long E lasts two bars."),
               tip: Localized("Ist das F zu schwer, lass die zwei tiefen Saiten weg. Die App erkennt auch das kleine F.",
                              "If F is too hard, leave out the two lowest strings. The app recognises the small F too."),
               exercise: chords("Am C D F Am C E Am C D F Am E Am E")),
        Lesson(id: "r-sailor", title: Localized("Drunken Sailor"), goal: Localized("Ein Shanty, das auch Rockbands lieben.", "A shanty that rock bands love too."),
               text: Localized("Das Seemannslied steht in A-Dorisch und bleibt in den ersten fünf Bünden. Die vielen gleichen Töne brauchen einen klaren Anschlag.",
                               "This sea shanty is in A Dorian and stays within the first five frets. The many repeated notes need a clear attack."),
               tip: Localized("Schlage Achtel abwechselnd ab und auf.",
                              "Alternate downstrokes and upstrokes on the eighth notes."),
               exercise: melody([64, 64, 64, 64, 64, 64, 64, 57, 60, 64, 62, 62, 62, 62, 62, 62, 62, 55, 59, 62,
                                 64, 64, 64, 64, 64, 64, 64, 66, 67, 69, 67, 64, 62, 59, 57, 57])),
        Lesson(id: "r-solo", title: Localized("Solo in a-Moll", "Solo in A minor"), goal: Localized("Ein kurzes Rocksolo in der Pentatonik.", "A short rock solo in the pentatonic."),
               text: Localized("Alle Töne liegen in der Form ab dem 5. Bund. Es passt über A5, C5 und D5.",
                               "All the notes are in the shape starting at fret 5. It works over A5, C5 and D5."),
               tip: Localized("Lass den letzten Ton lange stehen und bewege den Finger leicht, das ist Vibrato.",
                              "Hold the last note and rock your finger gently. That is vibrato."),
               exercise: notes([(3, 5), (3, 7), (4, 5), (4, 8), (5, 5), (4, 8), (4, 5), (3, 7),
                                (4, 5), (3, 7), (3, 5), (2, 7), (3, 5), (2, 7), (2, 5), (2, 7)].map { FretPosition($0.0, $0.1) })),
        Lesson(id: "r-punk", title: Localized("Punk-Powerchords", "Punk power chords"), goal: Localized("Schnelle Lagenwechsel mit einem Griff.", "Fast position changes with one shape."),
               text: Localized("Vier Powerchords, zwei Schläge pro Griff. Die Hand springt zwischen dem 1. und 5. Bund.",
                               "Four power chords, two beats each. Your hand jumps between frets 1 and 5."),
               tip: Localized("Schau auf den Zielbund des Zeigefingers, die anderen Finger folgen von allein.",
                              "Look at the target fret for your index finger, the other fingers will follow."),
               exercise: chords("A5-5 F5-1 C5-3 G5-3", rounds: 4)),
        Lesson(id: "r-riff-a", title: Localized("Riff in A"), goal: Localized("Ein Bluesrock-Riff mit Blue Note.", "A blues-rock riff with the blue note."),
               text: Localized("Die leere A-Saite ist dein Anker. Das Dis im 1. Bund der D-Saite sorgt für die Reibung.",
                               "The open A string is your anchor. The D♯ on fret 1 of the D string adds the friction."),
               tip: Localized("Spiele das Dis kurz und lauf sofort weiter.",
                              "Keep the D♯ short and move straight on."),
               exercise: melody([45, 45, 48, 50, 45, 51, 50, 48, 45, 45, 48, 50, 52, 50, 48, 45])),
        Lesson(id: "r-ballad", title: Localized("Rockballade", "Rock ballad"), goal: Localized("Zerlegte Akkorde für ruhige Strophen.", "Broken chords for quiet verses."),
               text: Localized("Greife Em, C, G und Am als ganze Akkorde und zupfe die Saiten in Achteln hinauf und hinunter.",
                               "Fret Em, C, G and Am as full chords and pluck the strings up and down in eighth notes."),
               tip: Localized("Lass alle Töne ineinander klingen, bis der nächste Akkord kommt.",
                              "Let all the notes ring into each other until the next chord."),
               exercise: picked("Em C G Am")),
        Lesson(id: "r-canon", title: Localized("Pachelbels Kanon", "Pachelbel’s Canon"), goal: Localized("Die Barockfolge, die im Rock weiterlebt.", "The baroque progression that lives on in rock."),
               text: Localized("Acht Akkorde, ein Takt pro Griff: D, A, Hm, Fism, G, D, G, A. Hm und Fism sind Barrégriffe.",
                               "Eight chords, one bar each: D, A, Bm, F♯m, G, D, G, A. Bm and F♯m are barre chords."),
               tip: Localized("Von Hm zu Fism bleibt der Zeigefinger im 2. Bund und legt sich über alle Saiten.",
                              "From Bm to F♯m, your index finger stays on fret 2 and lies across all the strings."),
               exercise: chords("D A Bm F#m G D G A")),
    ])

    /// Eigene Riffs und gemeinfreie Klassiker. Immer offen.
    public static let metal = Level(id: 8, title: Localized("Metal-Übungen", "Metal exercises"), lessons: [
        Lesson(id: "m-gallop", title: Localized("Galopp", "Gallop"), goal: Localized("Der Rhythmus, der Metal antreibt.", "The rhythm that drives metal."),
               text: Localized("Lang, kurz, kurz: Dieses Muster läuft durch das ganze Riff. Dämpfe die Saiten mit dem Handballen am Steg.",
                               "Long, short, short: this pattern runs through the whole riff. Mute the strings with the heel of your hand at the bridge."),
               tip: Localized("Zähle „eins und-und, zwei und-und“ und bleib locker im Handgelenk.",
                              "Count “one and-a, two and-a” and keep your wrist loose."),
               exercise: palmMuted(melody([40, 40, 40, 40, 40, 40, 43, 43, 43, 45, 45, 45,
                                           40, 40, 40, 40, 40, 40, 47, 47, 47, 46, 45, 43]))),
        Lesson(id: "m-chug", title: Localized("Chugs und Akzente", "Chugs and accents"), goal: Localized("Gedämpfte Bässe gegen offene Powerchords.", "Muted bass notes against open power chords."),
               text: Localized("Drei gedämpfte Schläge auf die leere E-Saite, dann ein Powerchord mit vollem Druck.",
                               "Three muted strokes on the open E string, then a power chord at full force."),
               tip: Localized("Hebe den Handballen nur für den Powerchord vom Steg.",
                              "Lift the heel of your hand off the bridge only for the power chord."),
               exercise: palmMuted(chugs("G5-3 A5-5 F5-1 G5-3 C5-3 A5-5 F#5-2 F5-1"))),
        Lesson(id: "m-chromatic", title: Localized("Chromatisches Riff", "Chromatic riff"), goal: Localized("Powerchords in Halbtonschritten.", "Power chords in half steps."),
               text: Localized("E5 bleibt der Mittelpunkt, dazwischen drängen F5, G5 und Fis5. Die kleinen Schritte klingen bedrohlich.",
                               "E5 remains the centre while F5, G5 and F♯5 push in between. The small steps sound menacing."),
               tip: Localized("Rutsche mit der ganzen Hand, die Griffform bleibt gleich.",
                              "Slide your whole hand, the shape stays the same."),
               exercise: chords("E5 F5-1 E5 G5-3 E5 F#5-2 E5 F5-1", rounds: 2)),
        Lesson(id: "m-tritone", title: Localized("Tritonus-Riff", "Tritone riff"), goal: Localized("Das Intervall des Teufels.", "The devil’s interval."),
               text: Localized("Von E nach Ais sind es sechs Halbtöne. Dieser Sprung gibt dem Riff seinen düsteren Klang.",
                               "From E to A♯ is six half steps. This leap gives the riff its dark sound."),
               tip: Localized("Greife das Ais fest im 1. Bund der A-Saite, sonst schnarrt es.",
                              "Press the A♯ firmly on fret 1 of the A string or it will buzz."),
               exercise: melody([40, 40, 46, 45, 40, 40, 43, 41, 40, 40, 46, 47, 46, 43, 41, 40])),
        Lesson(id: "m-phrygian", title: Localized("E-Phrygisch", "E Phrygian"), goal: Localized("Die Tonleiter für Metal-Riffs.", "The scale for metal riffs."),
               text: Localized("Der Halbton von E nach F direkt am Grundton macht Phrygisch so finster. Eine Oktave hinauf und zurück.",
                               "The half step from E to F, right at the root, is what makes Phrygian so dark. Up one octave and back."),
               tip: Localized("Erfinde danach ein eigenes Riff, das nur E, F und G benutzt.",
                              "Then make up your own riff using only E, F and G."),
               exercise: melody([40, 41, 43, 45, 47, 48, 50, 52, 50, 48, 47, 45, 43, 41, 40, 40])),
        Lesson(id: "m-king", title: Localized("In der Halle des Bergkönigs", "In the Hall of the Mountain King"), goal: Localized("Griegs Thema als Metal-Riff.", "Grieg’s theme as a metal riff."),
               text: Localized("Edvard Griegs Melodie steht hier in a-Moll auf den tiefen Saiten. Beginne leise und steigere Tempo und Lautstärke.",
                               "Edvard Grieg’s melody is in A minor here, on the low strings. Start quietly, then build up speed and volume."),
               tip: Localized("Schlage alle Achtel im Wechsel ab und auf.",
                              "Alternate downstrokes and upstrokes on all the eighth notes."),
               exercise: melody([45, 47, 48, 50, 52, 48, 52, 51, 47, 51, 50, 46, 50,
                                 45, 47, 48, 50, 52, 48, 52, 57, 55, 52, 48, 52, 55])),
        Lesson(id: "m-toccata", title: Localized("Toccata in d-Moll", "Toccata in D minor"), goal: Localized("Der berühmteste Orgelanfang auf der Gitarre.", "The most famous organ opening, on guitar."),
               text: Localized("Der Anfang der Toccata, die Bach zugeschrieben wird. Der zweite Ruf antwortet eine Oktave tiefer.",
                               "The opening of the toccata attributed to Bach. The second call answers an octave lower."),
               tip: Localized("Halte die langen Töne aus, die Pausenwirkung macht die Spannung.",
                              "Hold the long notes, the pauses create the tension."),
               exercise: melody([69, 67, 69, 67, 65, 64, 62, 61, 62, 57, 55, 57, 52, 53, 49, 50])),
        Lesson(id: "m-fifth", title: Localized("Beethovens Fünfte", "Beethoven’s Fifth"), goal: Localized("Das härteste Riff von 1808.", "The heaviest riff of 1808."),
               text: Localized("Drei kurze Töne, ein langer: Das Schicksalsmotiv steht hier vereinfacht in e-Moll.",
                               "Three short notes, one long: the fate motif, simplified here in E minor."),
               tip: Localized("Alle drei kurzen Töne gleich laut, der lange bekommt Vibrato.",
                              "Play all three short notes equally loud and add vibrato to the long one."),
               exercise: melody([59, 59, 59, 55, 57, 57, 57, 54, 59, 59, 59, 55, 60, 60, 60, 59, 67, 67, 67, 64,
                                 59, 59, 59, 54, 60, 60, 60, 59, 69, 69, 69, 66])),
        Lesson(id: "m-elise", title: Localized("Für Elise"), goal: Localized("Ein Klavierklassiker als Metal-Melodie.", "A piano classic as a metal melody."),
               text: Localized("Beethovens Thema pendelt zwischen E und Dis und fällt dann in gebrochene Akkorde.",
                               "Beethoven’s theme swings between E and D♯, then falls into broken chords."),
               tip: Localized("Übe das Pendeln am Anfang einzeln, bis beide Töne gleich lang sind.",
                              "Practise the swinging opening on its own until both notes are equally long."),
               exercise: melody([64, 63, 64, 63, 64, 59, 62, 60, 57, 48, 52, 57, 59, 52, 56, 59, 60, 52, 64, 63,
                                 64, 63, 64, 59, 62, 60, 57, 48, 52, 57, 59, 52, 60, 59, 57])),
        Lesson(id: "m-neoclassic", title: Localized("Neoklassisches Solo", "Neoclassical solo"), goal: Localized("Arpeggien durch a-Moll.", "Arpeggios through A minor."),
               text: Localized("Am, Dm und E als Einzeltöne über vier Saiten, das Gis bringt den barocken Klang. Alles liegt zwischen 4. und 7. Bund.",
                               "Am, Dm and E as single notes across four strings, with G♯ adding the baroque sound. Everything sits between frets 4 and 7."),
               tip: Localized("Hebe jeden Finger nach dem Ton leicht an, damit die Töne getrennt klingen.",
                              "Lift each finger slightly after its note so the notes sound separate."),
               exercise: notes([(2, 7), (3, 5), (4, 5), (5, 5), (4, 5), (3, 5),
                                (2, 7), (3, 7), (4, 6), (5, 5), (4, 6), (3, 7),
                                (2, 6), (3, 4), (4, 5), (5, 4), (4, 5), (3, 4),
                                (2, 7), (3, 5), (4, 5), (5, 5)].map { FretPosition($0.0, $0.1) })),
    ])

    /// Bereiche neben den Stufen, ohne Freischalten.
    public static let songs = Level(id: 9, title: Localized("Metal-Songs", "Metal songs"), lessons: MetalSongs.all.map(\.lesson))
    public static let techniques = Level(id: 11, title: Localized("Techniken", "Techniques"), lessons: TechniqueLessons.all)
    public static let songBook = Level(id: 12, title: Localized("Liederbuch", "Songbook"), lessons: SongBook.lessons)
    public static let extras = [songBook, songs, rock, metal, techniques]

    public static let lessons = (levels + extras).flatMap(\.lessons)

    /// Die Einführung erledigt diese Lektion mit.
    public static let tuning = lessons.first { $0.id == "1-tune" }!

    public static func lesson(after id: String) -> Lesson? {
        guard let index = lessons.firstIndex(where: { $0.id == id }), index + 1 < lessons.count else { return nil }
        return lessons[index + 1]
    }

    /// Kapitel für importierte Songs.
    public static let importedID = 10
    public static func imported(_ songs: [Song]) -> Level { Level(id: importedID, title: Localized("Meine Songs", "My songs"), lessons: songs.map(\.lesson)) }

    /// Nachträglich eingefügte Lektionen. Sie sperren nichts, was vorher schon offen war,
    /// und niemand muss für sie zurück, der im Kapitel schon weiter ist.
    private static let added: Set<String> = ["2-one-finger", "2-first-change", "2-augustin", "2-grow", "2-changes"]

    /// Eine spätere Lektion derselben Stufe ist schon erledigt.
    private static func isPassed(_ lesson: Lesson, completed: Set<String>) -> Bool {
        guard let level = levels.first(where: { $0.lessons.contains { $0.id == lesson.id } }),
              let index = level.lessons.firstIndex(where: { $0.id == lesson.id }) else { return false }
        return level.lessons[(index + 1)...].contains { completed.contains($0.id) }
    }

    /// Nächste unerledigte Lektion ab der Einstiegsstufe, danach übersprungene Stufen, zuletzt die freien Bereiche.
    public static func next(completed: Set<String>, entryLevel: Int) -> Lesson? {
        let ordered = levels.filter { $0.id >= entryLevel } + levels.filter { $0.id < entryLevel } + extras
        let open = ordered.flatMap(\.lessons).filter { !completed.contains($0.id) }
        return open.first { !(added.contains($0.id) && isPassed($0, completed: completed)) } ?? open.first
    }

    /// Offen sind: alles bis zur ersten unerledigten Lektion, erledigte Lektionen und Stufen bis zum Einstieg.
    public static func isUnlocked(_ lesson: Lesson, completed: Set<String>, entryLevel: Int) -> Bool {
        if completed.contains(lesson.id) || extras.contains(where: { $0.lessons.contains { $0.id == lesson.id } }) { return true }
        guard let index = lessons.firstIndex(where: { $0.id == lesson.id }) else { return false }
        if added.contains(lesson.id), isPassed(lesson, completed: completed) { return true }
        if index == 0 || completed.contains(lessons[index - 1].id) { return true }
        let previous = lessons[index - 1]
        if added.contains(previous.id), isUnlocked(previous, completed: completed, entryLevel: entryLevel) { return true }
        guard let level = levels.first(where: { $0.lessons.contains { $0.id == lesson.id } }) else { return false }
        return level.id < entryLevel || (level.id == entryLevel && level.lessons.first?.id == lesson.id)
    }
}
