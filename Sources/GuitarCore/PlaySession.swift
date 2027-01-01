import Foundation

public enum Timing: Sendable, Equatable { case early, exact, late }

public enum PlayFeedback: Sendable, Equatable {
    case none
    case hit(Timing, offset: Double)
    case wrongNote(played: Int, target: Int)
    case weakChord(missing: [Int])
    /// Ein Schlag blieb aus, das Lied läuft weiter.
    case missed
}

/// Ordnet jedem Anschlag den Ton oder Akkord zu, der darauf folgt.
struct StrikeListener {
    enum Strike { case note(Int, time: Double), chord(time: Double), weakChord([Int]) }

    private var onset: Double?
    private var candidate: Int?
    private var stable = 0
    private var lastNote: Int?
    /// Nach einem Bending zählt erst der nächste Anschlag, sonst zählte das Loslassen als Ton.
    private var needsOnset = false

    mutating func bent(to midi: Int) {
        self = StrikeListener()
        lastNote = midi
        needsOnset = true
    }

    mutating func feed(_ frame: AnalysisFrame, target: PracticeStep) -> Strike? {
        for time in frame.onsets where onset == nil || time - (onset ?? 0) > 0.15 {
            onset = time
            needsOnset = false
            candidate = nil
            stable = 0
        }
        switch target {
        case .note: return note(frame)
        case .chord(let shape), .strum(let shape, _): return chord(frame, shape)
        }
    }

    private mutating func note(_ frame: AnalysisFrame) -> Strike? {
        // Erst auswerten, wenn das Messfenster den vorigen Ton nicht mehr enthält.
        if let onset, frame.time - onset < 0.07 { return nil }
        guard let midi = frame.pitch?.midi else {
            candidate = nil
            stable = 0
            return nil
        }
        stable = midi == candidate ? stable + 1 : 1
        candidate = midi
        if let time = onset {
            guard stable >= 2 else { return nil }
            onset = nil
            lastNote = midi
            return .note(midi, time: time)
        }
        // Gebundene Töne haben keinen Anschlag, dann zählt der Beginn der neuen Tonhöhe.
        guard !needsOnset, stable >= 4, midi != lastNote else { return nil }
        lastNote = midi
        return .note(midi, time: frame.time - 0.2)
    }

    private mutating func chord(_ frame: AnalysisFrame, _ shape: ChordShape) -> Strike? {
        guard let time = onset, frame.time - time >= 0.15, let notes = frame.notes else { return nil }
        let match = ChordMatcher.match(notes, target: shape)
        stable = match.isMatch ? stable + 1 : 0
        if stable >= 3 {
            onset = nil
            lastNote = nil
            return .chord(time: time)
        }
        guard frame.time - time > 1 else { return nil }
        onset = nil
        return .weakChord(match.missing)
    }
}

/// Spielmodus: Die Zeit läuft im Takt, hält aber an, bis der fällige Ton gespielt ist.
/// Alle Zeiten sind Sekunden derselben Uhr wie `AnalysisFrame.time`.
public struct PlaySession: Sendable {
    public struct Result: Sendable, Equatable {
        public let timing: Timing
        public let offset: Double
    }

    /// Letzter Treffer, damit die Anzeige ihn kurz aufleuchten lassen kann.
    public struct Hit: Sendable, Equatable {
        public let index: Int
        public let timing: Timing
        public let time: Double
    }

    public static let countIn = 4.0

    public let score: Score
    public let secondsPerBeat: Double
    /// Verzögerung aus dem Einmessen.
    public let latency: Double
    /// Die Zeit läuft durch, auch wenn ein Schlag ausbleibt. Es zählt nur, dass im Takt angeschlagen wurde, nicht welcher Griff.
    public let isSteady: Bool
    public private(set) var index = 0
    /// Ein Eintrag je erledigtem Schritt, nil = übersprungen.
    public private(set) var results: [Result?] = []
    public private(set) var feedback = PlayFeedback.none
    public private(set) var lastHit: Hit?
    private var anchorTime: Double
    private var anchorBeat: Double
    private var gate = StrumGate()
    /// Bei durchlaufender Zeit ist erst nach dem letzten Takt Schluss.
    private var hasEnded = false
    private var listener = StrikeListener()
    private var watch = TechniqueWatch()

    public var hint: TechniqueHint? { watch.hint }
    /// So oft gab es einen Hinweis zur Technik.
    public var hintCount: Int { watch.hintCount }
    public var bendCents: Double? { watch.bendCents }

    public init(score: Score, tempo: Double, latency: Double, startTime: Double, isSteady: Bool = false) {
        self.score = score
        self.latency = latency
        secondsPerBeat = 60 / tempo
        anchorTime = startTime
        self.isSteady = isSteady
        // Ein ganzer Takt, bei einem Auftakt dazu der Anfang seines Takts.
        let bar = Double(score.beatsPerBar), pickup = score.bars.first ?? 0
        anchorBeat = -(isSteady ? bar + (pickup > 0 ? bar - pickup : 0) : Self.countIn)
    }

    public var current: TimedStep? { index < score.steps.count ? score.steps[index] : nil }
    public var isFinished: Bool { isSteady ? hasEnded : current == nil }

    /// Wann der aktuelle Schritt die Linie erreicht.
    public var dueTime: Double? { current.map { anchorTime + ($0.start - anchorBeat) * secondsPerBeat } }

    /// So lange läuft die Zeit nach der Linie weiter: Die Erkennung braucht einen Moment,
    /// ohne diesen Spielraum würde jeder pünktliche Ton kurz stocken.
    private var grace: Double {
        switch current?.step {
        case .chord: 0.45
        case .note(let note) where note.isBend: 0.5
        default: 0.3
        }
    }

    public func isWaiting(at time: Double) -> Bool { !isSteady && (dueTime.map { time > $0 + grace } ?? false) }

    /// Position auf der Zeitachse in Schlägen, negativ beim Einzählen.
    public func beat(at time: Double) -> Double {
        let running = anchorBeat + (time - anchorTime) / secondsPerBeat
        guard !isSteady, let current else { return running }
        return min(running, current.start + grace / secondsPerBeat)
    }

    public mutating func feed(_ frame: AnalysisFrame) {
        if isSteady { return keepTime(frame) }
        watch.observe(frame)
        guard let current else { return }
        switch current.step {
        case .strum:
            // Die Schlagfolge ist zu schnell für die Akkorderkennung, im Takt zählt allein der Anschlag.
            if let onset = frame.onsets.first(where: { isAudible($0) && !isExtra($0) }) { accept(at: onset - latency, now: frame.time) }
            return
        case .note(let note) where note.isBend:
            // Bis drei Messungen stimmen, ist der Ton schon etwa so lange erreicht.
            if watch.reachesBend(frame, note: note) {
                listener.bent(to: note.midi)
                accept(at: frame.time - 0.13 - latency, now: frame.time)
            }
            return
        case .note, .chord: break
        }
        guard let strike = listener.feed(frame, target: current.step) else { return }
        switch strike {
        case .note(let played, let time):
            guard case .note(let note) = current.step, isAudible(time) else { return }
            if played == note.midi {
                accept(at: time - latency, now: frame.time)
            } else if !note.passes(played, from: previousMidi) {
                feedback = .wrongNote(played: played, target: note.midi)
            }
        case .chord(let time):
            if isAudible(time) { accept(at: time - latency, now: frame.time) }
        case .weakChord(let missing):
            if frame.time - 1 > (dueTime ?? 0) - secondsPerBeat { feedback = .weakChord(missing: missing) }
        }
    }

    private mutating func keepTime(_ frame: AnalysisFrame) {
        let strikes = gate.feed(frame, strings: (current ?? score.steps.last)?.step.positions.count ?? 6).map { $0 - latency }
        if !strikes.isEmpty, let match = match(strikes) {
            while index < match.index { miss() }
            let timing: Timing = abs(match.offset) <= 0.12 ? .exact : (match.offset < 0 ? .early : .late)
            results.append(Result(timing: timing, offset: match.offset))
            feedback = .hit(timing, offset: match.offset)
            lastHit = Hit(index: index, timing: timing, time: frame.time)
            index += 1
        }
        // Erst wenn auch ein später Schlag schon bestätigt wäre, gilt er als ausgelassen.
        while let dueTime, frame.time - latency > dueTime + window(index) + StrumGate.confirmation + 0.1 { miss() }
        if current == nil, beat(at: frame.time) >= score.length { hasEnded = true }
    }

    private mutating func miss() {
        results.append(nil)
        feedback = .missed
        index += 1
    }

    /// Der Schlag, der einem noch offenen Akkord am nächsten liegt. Fällt eine Silbe dicht neben den Schlag, zählt so der Schlag.
    private func match(_ strikes: [Double]) -> (index: Int, offset: Double)? {
        for number in index..<min(index + 2, score.steps.count) {
            let due = anchorTime + (score.steps[number].start - anchorBeat) * secondsPerBeat
            guard let offset = strikes.map({ $0 - due }).min(by: { abs($0) < abs($1) }), abs(offset) <= window(number) else { continue }
            return (number, offset)
        }
        return nil
    }

    /// So weit darf ein Schlag danebenliegen. Bei dichten Akkorden reicht es höchstens bis zur Mitte zum nächsten.
    private func window(_ number: Int) -> Double {
        let gaps = [number - 1, number].filter { $0 >= 0 && $0 + 1 < score.steps.count }.map { score.steps[$0 + 1].start - score.steps[$0].start }
        return min(0.35, (gaps.min() ?? .infinity) * secondsPerBeat / 2)
    }

    public mutating func skip(at time: Double) {
        guard let current else { return }
        if isWaiting(at: time) {
            anchorBeat = beat(at: time)
            anchorTime = time
        } else if let dueTime, time < dueTime {
            // Nicht vorspulen, die Lücke bleibt einfach leer.
            anchorBeat = current.start
            anchorTime = dueTime
        }
        results.append(nil)
        feedback = .none
        index += 1
    }

    private var previousMidi: Int? {
        if index > 0, case .note(let note) = score.steps[index - 1].step { note.midi } else { nil }
    }

    /// Ein zusätzlicher Schlag darf nicht schon für den nächsten zählen, sonst wäre das Muster verschoben.
    private func isExtra(_ time: Double) -> Bool {
        guard index > 0, let current, let dueTime else { return false }
        return time - latency < dueTime - (current.start - score.steps[index - 1].start) * secondsPerBeat / 2
    }

    /// Beim Einzählen zählt erst der letzte Schlag vor dem Start.
    private func isAudible(_ time: Double) -> Bool {
        index > 0 || time - latency > (dueTime ?? 0) - secondsPerBeat
    }

    private mutating func accept(at time: Double, now: Double) {
        guard let current, let dueTime else { return }
        let offset = time - dueTime
        let tolerance: Double = switch current.step {
        case .chord: 0.12
        case .strum: 0.08
        case .note(let note): note.isBend ? 0.25 : note.technique?.isBound == true ? 0.12 : 0.08
        }
        let timing: Timing = abs(offset) <= tolerance ? .exact : (offset < 0 ? .early : .late)
        if isWaiting(at: now), offset > tolerance {
            anchorTime = time
            anchorBeat = current.start
        }
        results.append(Result(timing: timing, offset: offset))
        watch.accepted(current.step, at: now, checksChords: true)
        feedback = .hit(timing, offset: offset)
        lastHit = Hit(index: index, timing: timing, time: now)
        index += 1
    }
}

public struct PlaySummary: Sendable, Equatable {
    public enum Tendency: Sendable { case rushing, steady, dragging }

    public let total: Int
    public let exact: Int
    public let early: Int
    public let late: Int
    public let skipped: Int
    public let tendency: Tendency
    /// Mindestens zwei Drittel der Schläge waren zu hören.
    public var isMostlyPlayed: Bool { (total - skipped) * 3 >= total * 2 }

    public init(_ results: [PlaySession.Result?]) {
        let played = results.compactMap { $0 }
        total = results.count
        exact = played.filter { $0.timing == .exact }.count
        early = played.filter { $0.timing == .early }.count
        late = played.filter { $0.timing == .late }.count
        skipped = results.count - played.count
        // Der Median lässt sich von einzelnen langen Pausen nicht verfälschen.
        let median = played.map(\.offset).sorted()[safe: played.count / 2] ?? 0
        tendency = abs(median) < 0.03 ? .steady : (median < 0 ? .rushing : .dragging)
    }
}

/// Misst, wie viel später ein Anschlag ankommt, als der sichtbare Puls ihn vorgibt.
public struct Calibration: Sendable {
    public enum Outcome: Sendable, Equatable { case measured(Double), uneven, tooFew }

    public static let pulses = 8
    public static let countIn = 4
    public let startTime: Double
    public let secondsPerBeat = 1.0
    public private(set) var offsets: [Int: Double] = [:]
    public private(set) var outcome: Outcome?

    public init(startTime: Double) { self.startTime = startTime }

    /// Null beim ersten zu spielenden Puls, negativ beim Einzählen.
    public func beat(at time: Double) -> Double { (time - startTime) / secondsPerBeat - Double(Self.countIn) }

    public mutating func feed(_ frame: AnalysisFrame) {
        guard outcome == nil else { return }
        for onset in frame.onsets {
            // Verzögerung ist eher positiv, deshalb liegt das Fenster leicht versetzt.
            let pulse = Int((beat(at: onset) - 0.1).rounded())
            let offset = (beat(at: onset) - Double(pulse)) * secondsPerBeat
            if (0..<Self.pulses).contains(pulse), offsets[pulse] == nil { offsets[pulse] = offset }
        }
        if beat(at: frame.time) > Double(Self.pulses) - 0.3 { outcome = evaluate() }
    }

    private func evaluate() -> Outcome {
        guard offsets.count >= 5 else { return .tooFew }
        let sorted = offsets.values.sorted()
        let median = sorted[sorted.count / 2]
        let deviation = sorted.map { abs($0 - median) }.sorted()[sorted.count / 2]
        return deviation > 0.07 ? .uneven : .measured(median)
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}
