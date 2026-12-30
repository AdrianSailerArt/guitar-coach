import Foundation

/// Ein einzelner Ton samt Greiffinger, optional aus einem liegenden Akkord heraus gezupft.
public struct NoteStep: Hashable, Sendable {
    public let position: FretPosition
    /// 1–4, 0 = leere Saite.
    public let finger: Int
    public let heldChord: ChordShape?
    public let technique: Technique?

    public init(_ position: FretPosition, finger: Int, heldChord: ChordShape? = nil, technique: Technique? = nil) {
        self.technique = technique
        self.position = position
        self.finger = position.fret == 0 ? 0 : finger
        self.heldChord = heldChord
    }

    /// Klingender Ton. Beim Ziehen liegt er über dem gegriffenen.
    public var midi: Int { if case .bend(let semitones)? = technique { position.midi + semitones } else { position.midi } }
    public var isBend: Bool { midi != position.midi }

    /// Beim Rutschen klingen die Bünde dazwischen kurz mit, das ist kein falscher Ton.
    func passes(_ played: Int, from start: Int?) -> Bool {
        guard technique == .slide, let start else { return false }
        return (min(start, midi)...max(start, midi)).contains(played)
    }
}

public enum Fingering {
    public static var names: [String] {
        tr(["leer", "Zeigefinger", "Mittelfinger", "Ringfinger", "Kleiner Finger"], ["open", "Index finger", "Middle finger", "Ring finger", "Little finger"])
    }

    /// Ein Finger pro Bund. Umfasst die Lage fünf Bünde, streckt sich der Zeigefinger zurück.
    public static func assign(_ positions: [FretPosition]) -> [NoteStep] {
        let frets = positions.map(\.fret).filter { $0 > 0 }
        let lowest = frets.min() ?? 1
        let highest = frets.max() ?? 1
        let index = lowest <= 3 ? 1 : (highest - lowest > 3 ? lowest + 1 : lowest)
        return positions.map { NoteStep($0, finger: max(1, min(4, $0.fret - index + 1))) }
    }

    /// Für lange Stücke: Die Hand bleibt liegen, solange die Töne in vier Bünde passen, dann wechselt sie die Lage.
    static func assignInPlace(_ positions: [FretPosition]) -> [NoteStep] {
        var result: [NoteStep] = []
        var group: [FretPosition] = []
        let close = {
            let frets = group.map(\.fret).filter { $0 > 0 }
            let index = (frets.max() ?? 1) <= 4 ? 1 : (frets.min() ?? 1)
            result += group.map { NoteStep($0, finger: max(1, min(4, $0.fret - index + 1))) }
            group = []
        }
        for position in positions {
            let frets = (group + [position]).map(\.fret).filter { $0 > 0 }
            if let low = frets.min(), let high = frets.max(), high - low > 3 { close() }
            group.append(position)
        }
        close()
        return result
    }
}

/// Was die Griffvorschau zeigt.
public struct Grip: Equatable, Sendable {
    public struct Dot: Equatable, Sendable {
        public let position: FretPosition
        public let finger: Int
        /// Gerade anzuschlagen. Bei gezupften Akkorden liegt der Rest nur auf.
        public let isActive: Bool
    }

    public let title: String
    public let dots: [Dot]
    public let openStrings: [Dot]
    public let mutedStrings: Set<Int>
    /// Oberster gezeigter Bund.
    public let baseFret: Int
    public let barre: (fret: Int, strings: ClosedRange<Int>)?
    public static let rows = 4

    public static func == (left: Grip, right: Grip) -> Bool {
        left.title == right.title && left.dots == right.dots && left.openStrings == right.openStrings
            && left.mutedStrings == right.mutedStrings && left.baseFret == right.baseFret
    }

    public init(_ step: PracticeStep) {
        switch step {
        case .chord(let shape), .strum(let shape, _): self.init(shape, active: nil)
        case .note(let note):
            if let chord = note.heldChord {
                self.init(chord, active: note.position)
            } else {
                self.init(single: note)
            }
        }
    }

    private init(single note: NoteStep) {
        let dot = Dot(position: note.position, finger: note.finger, isActive: true)
        title = Note.name(note.midi)
        dots = note.finger > 0 ? [dot] : []
        openStrings = note.finger > 0 ? [] : [dot]
        mutedStrings = []
        baseFret = max(1, note.position.fret - max(note.finger, 1) + 1)
        barre = nil
    }

    private init(_ shape: ChordShape, active: FretPosition?) {
        let all = shape.positions.map {
            Dot(position: $0, finger: shape.fingers[$0.string], isActive: active == nil || active == $0)
        }
        title = shape.name
        dots = all.filter { $0.position.fret > 0 }
        openStrings = all.filter { $0.position.fret == 0 }
        mutedStrings = Set(shape.frets.indices.filter { shape.frets[$0] == nil })
        let frets = dots.map(\.position.fret)
        baseFret = (frets.max() ?? 1) <= Self.rows ? 1 : (frets.min() ?? 1)
        let indexFinger = dots.filter { $0.finger == 1 }.map(\.position)
        if indexFinger.count > 1, let first = indexFinger.first, let last = indexFinger.last {
            barre = (first.fret, first.string...last.string)
        } else {
            barre = nil
        }
    }

    public var usedFingers: Set<Int> { Set(dots.map(\.finger)) }

    public var hint: String {
        if let active = (dots + openStrings).first(where: \.isActive), dots.count + openStrings.count == 1 {
            return active.finger == 0 ? tr("Leere Saite", "Open string") : tr("\(Fingering.names[active.finger]), \(active.position.fret). Bund", "\(Fingering.names[active.finger]), fret \(active.position.fret)")
        }
        if let barre { return tr("Barré im \(barre.fret). Bund", "Barre at fret \(barre.fret)") }
        return baseFret == 1 && !openStrings.isEmpty ? tr("Offener Griff", "Open chord") : tr("Ab dem \(baseFret). Bund", "From fret \(baseFret)")
    }

    /// Vollständige Beschreibung für VoiceOver.
    public var spoken: String {
        let pressed = dots.map { tr("\(Fingering.names[$0.finger]) auf Saite \(Guitar.stringNames[$0.position.string]), Bund \($0.position.fret)", "\(Fingering.names[$0.finger]) on the \(Guitar.stringNames[$0.position.string]) string, fret \($0.position.fret)") }
        let open = openStrings.map { tr("Saite \(Guitar.stringNames[$0.position.string]) leer", "\(Guitar.stringNames[$0.position.string]) string open") }
        let muted = mutedStrings.sorted().map { tr("Saite \(Guitar.stringNames[$0]) nicht anschlagen", "don’t play the \(Guitar.stringNames[$0]) string") }
        return (["\(title), \(hint)"] + pressed + open + muted).joined(separator: "; ")
    }
}
