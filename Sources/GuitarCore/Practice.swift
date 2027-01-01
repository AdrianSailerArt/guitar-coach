import Foundation

/// Macht aus dem laufenden Tonstrom einzelne gespielte Töne.
public struct NoteGate: Sendable {
    private var candidate: Int?
    private var stableFrames = 0
    private var lastPlayed: Int?
    private var recentLevels: [Double] = []

    public init() {}

    public mutating func feed(_ frame: AnalysisFrame, stable: Int = 3) -> Int? {
        // Deutlicher Pegelsprung = neuer Anschlag, auch bei gleicher Tonhöhe.
        if let quietest = recentLevels.min(), frame.level > max(quietest, AnalysisFrame.minimumLevel) * 1.6 {
            lastPlayed = nil
            stableFrames = 0
            recentLevels = []
        }
        recentLevels = (recentLevels + [frame.level]).suffix(4)

        guard let midi = frame.pitch?.midi else {
            candidate = nil
            stableFrames = 0
            return nil
        }
        stableFrames = midi == candidate ? stableFrames + 1 : 1
        candidate = midi
        guard stableFrames >= stable, midi != lastPlayed else { return nil }
        lastPlayed = midi
        return midi
    }
}

public enum PracticeStep: Hashable, Sendable {
    case note(NoteStep)
    case chord(ChordShape)
    /// Ein Schlag in einem Schlagmuster.
    case strum(ChordShape, Strum)

    public var label: String {
        switch self {
        case .note(let note): Note.name(note.midi)
        case .chord(let shape): shape.name
        case .strum(let shape, let strum): "\(shape.name) \(strum.direction == .down ? "↓" : "↑")"
        }
    }

    public var positions: [FretPosition] {
        switch self {
        case .note(let note): [note.position]
        case .chord(let shape), .strum(let shape, _): shape.positions
        }
    }

    /// Der gegriffene Akkord, auch bei einem Schlagmuster.
    public var chord: ChordShape? {
        switch self {
        case .note: nil
        case .chord(let shape), .strum(let shape, _): shape
        }
    }

    public var technique: Technique? { if case .note(let note) = self { note.technique } else { nil } }

    public var isBend: Bool { if case .note(let note) = self { note.isBend } else { false } }

    /// Was die Hände tun, nur bei Techniken.
    public var instruction: String? {
        if case .strum(_, let strum) = self { return strum.direction == .down ? tr("Abschlag", "Downstroke") : tr("Aufschlag", "Upstroke") }
        return technique?.instruction
    }
}

public enum PracticeFeedback: Equatable, Sendable {
    case waiting
    case correct(String)
    /// Schlag gehört, Akkord nicht geprüft.
    case strummed
    case wrongNote(played: Int, target: Int)
    case weakChord(missing: [Int])
}

public struct PracticeSession: Sendable {
    public let steps: [PracticeStep]
    public private(set) var index = 0
    public private(set) var skipped = 0
    /// Schritte, bei denen mindestens einmal etwas falsch klang.
    public private(set) var mistakes = 0
    private var hasMistake = false
    public private(set) var feedback = PracticeFeedback.waiting
    private var gate = NoteGate()
    private var chordFrames = 0
    private var weakFrames = 0
    /// Ein ausklingender Akkord darf nicht gleich als der nächste zählen.
    private var needsStrike = false
    /// Schläge seit Beginn des Schritts.
    private var strikes = 0
    private var watch = TechniqueWatch()

    public var hint: TechniqueHint? { watch.hint }
    public var bendCents: Double? { watch.bendCents }

    public init(steps: [PracticeStep]) { self.steps = steps }

    public var current: PracticeStep? { index < steps.count ? steps[index] : nil }
    public var isFinished: Bool { index >= steps.count }

    public mutating func feed(_ frame: AnalysisFrame) {
        watch.observe(frame)
        switch current {
        case .note(let note) where note.isBend:
            if watch.reachesBend(frame, note: note) { accept(.correct(Note.name(note.midi)), at: frame.time) }
        case .note(let note): feedNote(frame, note)
        case .chord(let shape): feedChord(frame, target: shape)
        case .strum(let shape, let strum): feedStrum(frame, shape, strum)
        case nil: break
        }
    }

    public mutating func skip() {
        guard !isFinished else { return }
        skipped += 1
        advance(.waiting)
    }

    private mutating func accept(_ feedback: PracticeFeedback, at time: Double) {
        if let current { watch.accepted(current, at: time) }
        advance(feedback)
    }

    private mutating func feedStrum(_ frame: AnalysisFrame, _ shape: ChordShape, _ strum: Strum) {
        strikes += frame.onsets.count
        guard strum.checksChord else {
            if strikes > 0 { accept(.strummed, at: frame.time) }
            return
        }
        let (start, extra) = (index, strikes - 1)
        feedChord(frame, target: shape)
        guard index > start else { return }
        // Bis der Akkord erkannt ist, laufen die nächsten Schläge schon weiter.
        for _ in 0..<max(0, extra) {
            guard case .strum(_, let next)? = current, !next.checksChord else { break }
            advance(feedback)
        }
    }

    private mutating func feedNote(_ frame: AnalysisFrame, _ note: NoteStep) {
        if needsStrike {
            guard !frame.onsets.isEmpty else { return }
            needsStrike = false
            gate = NoteGate()
        }
        let target = note.midi
        // Gedämpfte Töne sind schnell verklungen.
        guard let played = gate.feed(frame, stable: note.technique == .palmMute ? 2 : 3) else { return }
        if played == target {
            accept(.correct(Note.name(target)), at: frame.time)
        } else if !note.passes(played, from: previousMidi) {
            feedback = .wrongNote(played: played, target: target)
            noteMistake()
        }
    }

    private var previousMidi: Int? {
        if index > 0, case .note(let note) = steps[index - 1] { note.midi } else { nil }
    }

    private mutating func feedChord(_ frame: AnalysisFrame, target: ChordShape) {
        if !frame.onsets.isEmpty { needsStrike = false }
        guard !needsStrike, let notes = frame.notes else {
            chordFrames = 0
            weakFrames = 0
            return
        }
        let match = ChordMatcher.match(notes, target: target)
        chordFrames = match.isMatch ? chordFrames + 1 : 0
        weakFrames = match.isMatch ? 0 : weakFrames + 1
        if chordFrames >= 4 {
            accept(.correct(target.name), at: frame.time)
        } else if weakFrames >= 14 {
            feedback = .weakChord(missing: match.missing)
            noteMistake()
        }
    }

    private mutating func noteMistake() {
        if !hasMistake { mistakes += 1 }
        hasMistake = true
    }

    private mutating func advance(_ feedback: PracticeFeedback) {
        let next = index + 1 < steps.count ? steps[index + 1] : nil
        if case .note(let note)? = current, note.isBend {
            // Beim Loslassen klingt der Ausgangston noch einmal an.
            needsStrike = true
        } else if case .strum? = next {
            needsStrike = current?.chord != nil
        } else if let old = current?.chord, let new = next?.chord {
            needsStrike = new.pitchClasses.isSubset(of: old.pitchClasses)
        } else {
            needsStrike = false
        }
        index += 1
        hasMistake = false
        strikes = 0
        chordFrames = 0
        weakFrames = 0
        self.feedback = feedback
    }
}

public struct TunerState: Sendable {
    public enum Verdict: Sendable { case tooLow, tooHigh, inTune }

    /// Fest gewählte Saite, nil = automatisch.
    public var lockedString: Int? { didSet { reset() } }
    public private(set) var string: Int?
    public private(set) var cents: Double?
    public private(set) var frequency: Double?
    public private(set) var tuned: Set<Int> = []
    private var recent: [Double] = []
    private var stableFrames = 0

    public init() {}

    public var verdict: Verdict? {
        cents.map { abs($0) <= 5 ? .inTune : ($0 < 0 ? .tooLow : .tooHigh) }
    }

    /// Andere Saite, nach der es klingt, obwohl eine feste gewählt ist. Wer dann weiter spannt, riskiert einen Riss.
    public var soundsLike: Int? {
        guard let lockedString, let frequency, let cents, abs(cents) > 150 else { return nil }
        let pitch = Pitch(frequency: frequency, clarity: 1)
        return Guitar.openStrings.indices.first { $0 != lockedString && abs(pitch.cents(to: Guitar.openStrings[$0])) <= 60 }
    }

    public mutating func feed(_ frame: AnalysisFrame) {
        guard let pitch = frame.pitch else {
            recent = []
            stableFrames = 0
            return
        }
        // Median glättet einzelne Ausreißer.
        if let last = recent.last, abs(Note.midiValue(last) - Note.midiValue(pitch.frequency)) > 1 { recent = [] }
        recent = (recent + [pitch.frequency]).suffix(5)
        let smoothed = Pitch(frequency: recent.sorted()[recent.count / 2], clarity: pitch.clarity)
        let nearest = Guitar.openStrings.indices.min {
            abs(smoothed.cents(to: Guitar.openStrings[$0])) < abs(smoothed.cents(to: Guitar.openStrings[$1]))
        } ?? 0
        let selected = lockedString ?? nearest
        if selected != string { stableFrames = 0 }
        string = selected
        frequency = smoothed.frequency
        cents = smoothed.cents(to: Guitar.openStrings[selected])

        stableFrames = verdict == .inTune ? stableFrames + 1 : 0
        if stableFrames >= 8 {
            tuned.insert(selected)
        } else if let cents, abs(cents) > 10, recent.count == 5 {
            tuned.remove(selected)
        }
    }

    private mutating func reset() {
        recent = []
        stableFrames = 0
        string = lockedString
        cents = nil
        frequency = nil
    }
}
