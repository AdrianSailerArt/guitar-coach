import Foundation

/// Hinweis nach einem Fehler: erst was zu hören war, dann was hilft.
public struct Tip: Equatable, Sendable {
    public let headline: String
    public let detail: String
}

private extension FretPosition {
    var stringName: String { tr("\(Guitar.stringNames[string])-Saite", "\(Guitar.stringNames[string]) string") }
    /// „auf der hohen E-Saite“
    var onString: String { tr("auf der \(stringName.replacingOccurrences(of: "e E", with: "en E"))", "on the \(stringName)") }
}

private extension NoteStep {
    /// „Ringfinger“, auf Deutsch im Dativ.
    var fingerName: String {
        tr(["", "Zeigefinger", "Mittelfinger", "Ringfinger", "kleinen Finger"], ["", "index finger", "middle finger", "ring finger", "little finger"])[finger]
    }

    /// Fehlt der Finger in importierten Songs, bleibt es beim Bund.
    var pressTip: String {
        finger == 0 ? tr("Drück sie im \(position.fret). Bund.", "Press it at fret \(position.fret).")
            : tr("Drück sie mit dem \(fingerName) im \(position.fret). Bund fest.", "Press it firmly at fret \(position.fret) with your \(fingerName).")
    }

    var placeTip: String {
        if position.fret == 0 { return tr("Gesucht: \(position.stringName), leer.", "Play the \(position.stringName) open.") }
        let finger = finger == 0 ? "" : ", \(tr(Fingering.names[finger], fingerName))"
        return tr("Gesucht: \(position.stringName), \(position.fret). Bund\(finger).", "Play the \(position.stringName), fret \(position.fret)\(finger).")
    }
}

/// Was bei einem falschen Einzelton passiert ist. Das Mikrofon hört nur die Tonhöhe, deshalb zählt die naheliegendste Erklärung.
public enum NoteMistake: Equatable, Sendable {
    case octave
    /// Die richtige Saite, aber nicht gegriffen.
    case notPressed
    /// Auf derselben Saite daneben, positiv = zu hoch.
    case fretsOff(Int)
    case otherString(Int)
    case unknown

    public init(played: Int, note: NoteStep) {
        let position = note.position
        let offset = played - note.midi
        let neighbour = [position.string - 1, position.string + 1].first {
            Guitar.openStrings.indices.contains($0) && Guitar.openStrings[$0] + position.fret == played
        }
        if position.fret > 0, played == Guitar.openStrings[position.string] {
            self = .notPressed
        } else if offset % 12 == 0 {
            self = .octave
        } else if abs(offset) <= 3, played >= Guitar.openStrings[position.string] {
            self = .fretsOff(offset)
        } else if let neighbour {
            self = .otherString(neighbour)
        } else {
            self = .unknown
        }
    }
}

public extension NoteStep {
    func tip(played: Int) -> Tip {
        let name = Note.name(played)
        switch NoteMistake(played: played, note: self) {
        case .octave:
            return Tip(headline: tr("Richtiger Ton, aber falsche Oktave", "Right note, wrong octave"), detail: placeTip)
        case .notPressed:
            return Tip(headline: tr("Die \(position.stringName) klingt leer", "The \(position.stringName) rings open"), detail: pressTip)
        case .fretsOff(let offset):
            let count = abs(offset)
            return Tip(headline: tr("Das war \(name), \(count) \(count == 1 ? "Bund" : "Bünde") zu \(offset > 0 ? "hoch" : "tief")",
                                    "That was \(name), \(count) \(count == 1 ? "fret" : "frets") too \(offset > 0 ? "high" : "low")"), detail: placeTip)
        case .otherString(let string):
            let place = FretPosition(string, 0).onString
            return Tip(headline: tr("Das war \(name), wohl \(place)", "That was \(name), probably \(place)"), detail: placeTip)
        case .unknown:
            return Tip(headline: tr("Das war \(name), etwas \(played < midi ? "höher" : "tiefer")", "That was \(name), go a bit \(played < midi ? "higher" : "lower")"), detail: placeTip)
        }
    }
}

/// Was an einem Akkord nicht stimmt, so genau es der Klang hergibt.
public enum ChordMistake: Equatable, Sendable {
    /// Gegriffene Saite klingt leer.
    case notPressed(NoteStep)
    /// Finger einen Bund daneben, 1 = zu hoch, -1 = zu tief.
    case wrongFret(NoteStep, Int)
    /// Saite, die nicht zum Griff gehört.
    case extraString(Int)
    /// Kaum zu hören. Mehrere, wenn derselbe Ton auf mehreren Saiten liegt.
    case silent([NoteStep])
    case unclear

    /// Nur Töne, die nicht zum Akkord gehören, verraten die Saite sicher. Erst danach zählt, was fehlt.
    public init(notes: [Double], target: ChordShape, missing: [Int]) {
        let strongest = notes.max() ?? 0
        let foreign = { (midi: Int) -> Double in
            guard notes.indices.contains(midi), !target.pitchClasses.contains(midi % 12), notes[midi] >= strongest * 0.3 else { return 0 }
            // Klingt der passende Grundton darunter auch, ist es eher dessen Oberton.
            let isOvertone = [12, 19, 24, 28].contains { midi >= $0 && notes[midi - $0] >= strongest * 0.2 }
            return isOvertone ? notes[midi] / 3 : notes[midi]
        }
        var found: [(mistake: ChordMistake, strength: Double)] = []
        for (string, fret) in target.frets.enumerated() {
            let open = Guitar.openStrings[string]
            guard let fret else {
                found.append((.extraString(string), foreign(open)))
                continue
            }
            guard fret > 0 else { continue }
            let note = target.note(on: string)
            found.append((.notPressed(note), foreign(open)))
            // Im 1. Bund heißt ein Bund tiefer schon: leer.
            if fret > 1 { found.append((.wrongFret(note, -1), foreign(note.midi - 1))) }
            found.append((.wrongFret(note, 1), foreign(note.midi + 1)))
        }
        // Fehlt der Ton der Saite, passt die Erklärung besser als auf einer Saite, die schon klingt.
        let best = found.filter { $0.strength > 0 }.max { rank($0) < rank($1) }
        func rank(_ item: (mistake: ChordMistake, strength: Double)) -> Double {
            let isMissing = switch item.mistake {
            case .notPressed(let note), .wrongFret(let note, _): missing.contains(note.midi % 12)
            default: false
            }
            return item.strength + (isMissing ? strongest : 0)
        }
        if let best {
            self = best.mistake
        } else if let quiet = missing.first {
            self = .silent(target.picked.filter { $0.midi % 12 == quiet })
        } else {
            self = .unclear
        }
    }

    public var tip: Tip {
        switch self {
        case .notPressed(let note):
            return Tip(headline: tr("Die \(note.position.stringName) klingt leer", "The \(note.position.stringName) rings open"), detail: note.pressTip)
        case .wrongFret(let note, let offset):
            return Tip(headline: tr("Ein Bund zu \(offset > 0 ? "hoch" : "tief") \(note.position.onString)", "One fret too \(offset > 0 ? "high" : "low") \(note.position.onString)"), detail: note.placeTip)
        case .extraString(let string):
            let name = FretPosition(string, 0).stringName
            return Tip(headline: tr("Die \(name) klingt mit", "The \(name) is ringing too"),
                       detail: tr("Sie gehört nicht zum Griff. Lass sie beim Anschlag aus.", "It isn’t part of this chord. Leave it out when you strum."))
        case .silent(let notes):
            let names = notes.map(\.position.stringName).joined(separator: tr(" und ", " and "))
            let detail = if let note = notes.first(where: { $0.position.fret > 0 }) {
                note.finger == 0 ? note.pressTip
                    : tr("Setz den \(note.fingerName) dicht ans \(note.position.fret). Bundstäbchen und drück fest.", "Place your \(note.fingerName) close to fret wire \(note.position.fret) and press firmly.")
            } else {
                tr("Stell die Finger steiler auf, damit keiner die Saite berührt.", "Arch your fingers so that none of them touches the string.")
            }
            return Tip(headline: tr("Kaum zu hören: \(names)", "Barely audible: \(names)"), detail: detail)
        case .unclear:
            return Tip(headline: tr("Noch nicht sauber", "Not clean yet"), detail: tr("Prüfe jeden Finger im Griffbild und schlag noch einmal an.", "Check each finger against the diagram and strum again."))
        }
    }
}

public extension ChordShape {
    /// Der Ton einer angeschlagenen Saite, der Rest des Griffs bleibt liegen.
    internal func note(on string: Int) -> NoteStep {
        NoteStep(FretPosition(string, frets[string] ?? 0), finger: fingers[string], heldChord: self)
    }

    /// Alle Saiten des Griffs einzeln, von tief nach hoch.
    var picked: [NoteStep] { positions.map { note(on: $0.string) } }
}
