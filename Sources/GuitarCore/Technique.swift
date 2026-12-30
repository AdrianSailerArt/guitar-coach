import Foundation

/// Wie ein einzelner Ton entsteht, wenn er nicht einfach gezupft wird.
public enum Technique: Hashable, Sendable {
    case hammerOn, pullOff, slide
    /// Saite ziehen, in Halbtönen.
    case bend(Int)
    case palmMute

    /// Der Ton entsteht aus dem vorigen, ohne neuen Anschlag.
    public var isBound: Bool { self != .palmMute }

    /// Kurzzeichen wie in Tabulaturen.
    public var mark: String {
        switch self {
        case .hammerOn: "H"
        case .pullOff: "P"
        case .slide: "S"
        case .bend(let semitones): semitones == 1 ? "↑½" : "↑1"
        case .palmMute: "P.M."
        }
    }

    public var instruction: String {
        switch self {
        case .hammerOn: tr("Hammer-on: Finger aufschlagen, nicht zupfen", "Hammer-on: tap the finger down, don’t pluck")
        case .pullOff: tr("Pull-off: Finger seitlich abziehen, nicht zupfen", "Pull-off: pull the finger off sideways, don’t pluck")
        case .slide: tr("Slide: Finger auf der Saite weiterrutschen", "Slide: glide your finger along the string")
        case .bend(let semitones): tr("Bending: Saite einen \(semitones == 1 ? "Halbton" : "Ganzton") hochziehen", "Bending: bend the string up a \(semitones == 1 ? "half" : "whole") step")
        case .palmMute: tr("Palm Mute: Handballen am Steg auflegen", "Palm mute: rest the heel of your hand at the bridge")
        }
    }
}

/// Ein Schlag eines Schlagmusters.
public struct Strum: Hashable, Sendable {
    public enum Direction: Hashable, Sendable { case down, up }

    public let direction: Direction
    /// Schnelle Schläge überlagern sich, deshalb wird der Akkord nur beim ersten Schlag im Takt geprüft.
    public let checksChord: Bool
}

/// Hinweise zur Technik. Sie halten das Spiel nie an, weil das Mikrofon sie nicht sicher hört.
public enum TechniqueHint: Equatable, Sendable {
    /// Ein gebundener Ton wurde neu angeschlagen.
    case struck
    /// Ein gedämpfter Ton klingt lange nach.
    case ringing
    case weakChord(missing: [Int])
}

/// Hört auf die Technik, während die Sitzungen Tonhöhe und Takt prüfen.
struct TechniqueWatch: Sendable {
    /// Bleibt bis zur nächsten Beurteilung stehen, damit man ihn lesen kann.
    private(set) var hint: TechniqueHint?
    private(set) var hintCount = 0
    /// Abstand zur Zieltonhöhe beim Ziehen, negativ = zu tief.
    private(set) var bendCents: Double?
    private var bendFrames = 0

    private var lastOnset: Double?
    private var struck = false
    /// Lautester Moment vor und nach dem jüngsten Anschlag.
    private var before = 0.0
    private var after = 0.0
    private var mute: (onset: Double, peak: Double)?
    private var chord: (shape: ChordShape, start: Double, frames: Int, missing: [Int])?

    /// Für jedes Klangstück aufrufen, vor der Auswertung des Schritts.
    mutating func observe(_ frame: AnalysisFrame) {
        checkMute(frame)
        checkChord(frame)
        if let onset = frame.onsets.last {
            lastOnset = onset
            struck = true
            after = 0
        }
        if struck { after = max(after, frame.level) } else { before = max(before, frame.level) }
    }

    /// Wahr, sobald die gezogene Saite die Zieltonhöhe kurz hält.
    mutating func reachesBend(_ frame: AnalysisFrame, note: NoteStep) -> Bool {
        let range = Double(note.position.midi - note.midi) * 100 - 60 ... 150
        guard let cents = frame.pitch?.cents(to: note.midi), range.contains(cents) else {
            bendCents = nil
            bendFrames = 0
            return false
        }
        bendCents = cents
        bendFrames = abs(cents) <= 25 ? bendFrames + 1 : 0
        return bendFrames >= 3
    }

    /// `checksChords`: im Spielmodus wird der Akkord eines Schlagmusters erst nach dem Treffer geprüft.
    mutating func accepted(_ step: PracticeStep, at time: Double, checksChords: Bool = false) {
        var isBound = false
        switch step {
        case .note(let note):
            switch note.technique {
            case .hammerOn, .pullOff, .slide:
                isBound = true
                // Das Aufschlagen des Fingers knackt auch, ist aber leiser als ein Anschlag. Synthetische Anschläge
                // erreichen mindestens 0,66 der vorigen Lautstärke, an echten Gitarren ist der Wert noch zu prüfen.
                report(struck && after > before * 0.65 ? .struck : nil)
            case .bend: isBound = true
            case .palmMute: mute = lastOnset.map { ($0, after) }
            case nil: break
            }
        case .strum(let shape, let strum):
            if checksChords, strum.checksChord { chord = (shape, time, 0, []) }
        case .chord: break
        }
        if struck, !isBound { before = after }
        struck = false
        after = 0
        bendCents = nil
        bendFrames = 0
    }

    private mutating func report(_ hint: TechniqueHint?) {
        self.hint = hint
        if hint != nil { hintCount += 1 }
    }

    private mutating func checkMute(_ frame: AnalysisFrame) {
        guard let mute else { return }
        if frame.onsets.contains(where: { $0 > mute.onset + 0.05 }) {
            // Der nächste Ton kam zu schnell, um das Ausklingen zu hören.
            self.mute = nil
        } else if frame.time >= mute.onset + 0.22 {
            self.mute = nil
            report(frame.level > mute.peak * 0.5 ? .ringing : nil)
        }
    }

    private mutating func checkChord(_ frame: AnalysisFrame) {
        // Vorher enthält das Messfenster noch den alten Akkord.
        guard let check = chord, frame.time > check.start + 0.35 else { return }
        if let notes = frame.notes {
            let match = ChordMatcher.match(notes, target: check.shape)
            chord?.frames = match.isMatch ? check.frames + 1 : 0
            if !match.isMatch { chord?.missing = match.missing }
        }
        if let frames = chord?.frames, frames >= 3 {
            chord = nil
            report(nil)
        } else if frame.time > check.start + 1.5 {
            report(.weakChord(missing: chord?.missing ?? []))
            chord = nil
        }
    }
}
