import Foundation

/// Erklärseite vor einer Lektion: eine Zeichnung mit Ziffern und zu jeder Ziffer ein Satz.
public struct Basics: Sendable {
    public enum Figure: Sendable { case guitar, posture, pick, diagram }

    public let figure: Figure
    private let texts: [Localized]

    init(_ figure: Figure, _ texts: [Localized]) {
        self.figure = figure
        self.texts = texts
    }

    /// In der Reihenfolge der Ziffern.
    public var points: [String] { texts.map(\.text) }
}

/// Stufe 0: alles, was vor dem ersten Ton hilft.
enum BasicLessons {
    private static func notes(_ positions: [(string: Int, fret: Int)]) -> Exercise {
        .practice(Fingering.assign(positions.map { FretPosition($0.string, $0.fret) }).map { .note($0) })
    }

    /// Jeden Ton eines Griffs einzeln, das Griffbild bleibt dabei stehen.
    private static func toneByTone(_ ids: [String]) -> Exercise {
        .practice(ids.flatMap { id -> [PracticeStep] in
            let chord = Chords.shape(id)
            return chord.positions.map { .note(NoteStep($0, finger: chord.fingers[$0.string], heldChord: chord)) }
        })
    }

    static let level = Level(id: 0, title: Localized("Grundlagen", "Basics"), lessons: [
        Lesson(id: "0-guitar", title: Localized("Die Gitarre und ihre Teile", "The parts of the guitar"), goal: Localized("Du weißt, wie die Teile heißen.", "You know what the parts are called."),
               text: Localized("Diese Namen kommen in den Lektionen immer wieder vor.", "These names come up again and again in the lessons."),
               tip: Localized("Bei einer E-Gitarre sitzen statt des Schalllochs Tonabnehmer, der Rest ist gleich.",
                              "An electric guitar has pickups instead of a sound hole, the rest is the same."),
               exercise: .reading,
               basics: Basics(.guitar, [
                   Localized("Korpus: macht den Klang laut.", "Body: makes the sound loud."),
                   Localized("Schallloch: etwa hier schlägst du die Saiten an.", "Sound hole: pluck the strings roughly here."),
                   Localized("Steg: hier sind die Saiten unten befestigt.", "Bridge: holds the strings at the lower end."),
                   Localized("Hals mit Griffbrett: hier drückst du die Saiten.", "Neck with fretboard: press the strings down here."),
                   Localized("Bundstäbchen: teilen das Griffbrett in Bünde.", "Fret wires: divide the fretboard into frets."),
                   Localized("Sattel: das Ende des Griffbretts. Gleich daneben ist der 1. Bund.", "Nut: the end of the fretboard. Fret 1 is right next to it."),
                   Localized("Wirbel: damit stimmst du die Saiten.", "Tuning pegs: use these to tune the strings."),
               ])),
        Lesson(id: "0-posture", title: Localized("Gut sitzen", "Sitting comfortably"), goal: Localized("Die Gitarre liegt ruhig, beide Hände sind frei.", "The guitar stays put and both hands are free."),
               text: Localized("Setz dich auf einen Stuhl ohne Armlehnen. Die Zeichnung zeigt dich von vorn.", "Sit on a chair without armrests. The drawing shows you from the front."),
               tip: Localized("Tut etwas weh, mach eine Pause und lockere die Schultern. Die App kann deine Haltung nicht sehen, prüfe sie ab und zu selbst.",
                              "If something hurts, take a break and relax your shoulders. The app can’t see your posture, so check it yourself now and then."),
               exercise: .reading,
               basics: Basics(.posture, [
                   Localized("Rücken aufrecht, Schultern locker.", "Back straight, shoulders relaxed."),
                   Localized("Der Korpus liegt auf dem Oberschenkel und am Bauch an.", "The body rests on your thigh and against your stomach."),
                   Localized("Der Unterarm der Schlaghand liegt auf dem Korpus und hält die Gitarre.", "The forearm of your strumming hand rests on the body and holds the guitar in place."),
                   Localized("Der Hals zeigt leicht nach oben.", "The neck points slightly upwards."),
                   Localized("Die Greifhand trägt den Hals nicht. Der Daumen liegt locker dahinter.", "Your fretting hand doesn’t carry the neck. Your thumb rests loosely behind it."),
               ])),
        Lesson(id: "0-pick", title: Localized("Plektrum halten", "Holding a pick"), goal: Localized("Jede Saite klingt klar mit einem Abschlag.", "Every string rings clearly with a downstroke."),
               text: Localized("Schlage jede leere Saite zweimal nach unten an, von der dicksten zur dünnsten.", "Play each open string twice with a downstroke, from the thickest to the thinnest."),
               tip: Localized("Kein Plektrum zur Hand? Streiche mit dem Daumen nach unten.", "No pick at hand? Brush downwards with your thumb."),
               exercise: notes((0...5).flatMap { [($0, 0), ($0, 0)] }),
               basics: Basics(.pick, [
                   Localized("Zeigefinger locker krümmen, das Plektrum liegt auf seiner Seite.", "Curl your index finger loosely, the pick lies on its side."),
                   Localized("Daumen flach darauflegen. Fest genug, dass nichts rutscht, aber ohne zu drücken.", "Lay your thumb flat on top. Firm enough that it doesn’t slip, but without squeezing."),
                   Localized("Nur die Spitze schaut heraus.", "Only the tip sticks out."),
                   Localized("Abschlag: aus dem Handgelenk nach unten über die Saite.", "Downstroke: move down across the string from your wrist."),
               ])),
        Lesson(id: "0-frets", title: Localized("Saiten und Bünde zählen", "Counting strings and frets"), goal: Localized("Du findest jede Stelle auf dem Griffbrett.", "You can find any spot on the fretboard."),
               text: Localized("Die Saiten zählen von der dünnsten zur dicksten: Die hohe E-Saite ist die 1., die tiefe E-Saite die 6. Die Bünde zählen ab dem Sattel. Spiele die gezeigten Stellen.",
                               "Strings are counted from thinnest to thickest: the high E string is the 1st, the low E string the 6th. Frets are counted from the nut. Play the spots shown."),
               tip: Localized("Drücke dicht am Bundstäbchen, auf der Seite zum Sattel, nicht darauf. Leere Saite heißt: nichts drücken.",
                              "Press close to the fret wire, on the side towards the nut, not on top of it. An open string means: don’t press anything."),
               exercise: notes([(5, 0), (5, 1), (5, 3), (4, 0), (4, 1), (3, 2), (2, 2), (1, 3), (0, 0), (0, 3)])),
        Lesson(id: "0-diagram", title: Localized("Griffbilder lesen", "Reading chord diagrams"), goal: Localized("Du kannst einen Griff vom Bild auf die Gitarre übertragen.", "You can take a chord from the diagram to the guitar."),
               text: Localized("Lege die Finger wie im Griffbild und lass sie liegen. Zupfe dann die Saiten einzeln, der Ring im Griffbild zeigt, welche dran ist.",
                               "Place your fingers as in the diagram and keep them there. Then pluck the strings one by one, the ring in the diagram shows which one is next."),
               tip: Localized("Stell dir vor, die Gitarre steht aufrecht vor dir: So schaut das Griffbild auf den Hals.",
                              "Imagine the guitar standing upright in front of you: that is how the diagram looks at the neck."),
               exercise: toneByTone(["C-4", "G7-1", "Em-4"]),
               basics: Basics(.diagram, [
                   Localized("Senkrechte Linien sind die Saiten. Die tiefe E-Saite ist die dickste.", "Vertical lines are the strings. The low E string is the thickest."),
                   Localized("Die dicke Linie oben ist der Sattel, jede Linie darunter ein Bundstäbchen.", "The thick line at the top is the nut, each line below it a fret wire."),
                   Localized("Ein Punkt zeigt, wo du drückst. Die Zahl ist der Finger: 1 Zeigefinger bis 4 kleiner Finger.", "A dot shows where to press. The number is the finger: 1 for index up to 4 for little finger."),
                   Localized("○ heißt: leere Saite mitspielen.", "○ means: play this string open."),
                   Localized("× heißt: diese Saite nicht anschlagen.", "× means: don’t play this string."),
               ])),
    ])
}
