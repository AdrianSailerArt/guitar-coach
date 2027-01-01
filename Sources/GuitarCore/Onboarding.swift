import Foundation

/// Antwort auf die Frage nach der Erfahrung, bestimmt die Einstiegsstufe im Kurs.
public enum Experience: Hashable, CaseIterable, Sendable {
    case new, chords, advanced

    public init(entryLevel: Int) {
        self = entryLevel <= 2 ? .new : entryLevel == 3 ? .chords : .advanced
    }

    public var entryLevel: Int {
        switch self {
        case .new: 0
        case .chords: 3
        case .advanced: 4
        }
    }
}

/// Zählt Anschläge, um zu zeigen, dass das Mikrofon die Gitarre hört.
public struct SoundCheck: Sendable {
    public static let goal = 3
    /// So lange ohne neuen Anschlag, dann braucht es Tipps.
    public static let patience = 10.0

    public private(set) var plucks = 0
    public private(set) var needsHelp = false
    private var gate = NoteGate()
    private var quietSince: Double?

    public init() {}

    public var isPassed: Bool { plucks >= Self.goal }

    public mutating func feed(_ frame: AnalysisFrame) {
        guard !isPassed else { return }
        let start = quietSince ?? frame.time
        quietSince = start
        if gate.feed(frame) != nil {
            plucks += 1
            quietSince = frame.time
            needsHelp = false
        } else if frame.time - start >= Self.patience {
            needsHelp = true
        }
    }
}

/// Führt beim Stimmen von der tiefen zur hohen Saite.
public struct TuningGuide: Sendable {
    /// So lange bleibt „Stimmt“ stehen, bevor die nächste Saite dran ist.
    static let pause = 1.0

    private var held: (string: Int, until: Double)?
    /// Die alte Saite klingt noch. Ihr Ton darf nicht als verstimmte neue Saite gelten.
    private var awaitsPluck = false

    public init() {}

    public static func isComplete(_ tuner: TunerState) -> Bool { tuner.tuned.count == Guitar.openStrings.count }

    static func nextString(_ tuner: TunerState) -> Int? { Guitar.openStrings.indices.first { !tuner.tuned.contains($0) } }

    public mutating func feed(_ frame: AnalysisFrame, tuner: inout TunerState) {
        if let held {
            if tuner.lockedString == held.string {
                guard frame.time >= held.until else { return }
                if let next = Self.nextString(tuner) {
                    tuner.lockedString = next
                    awaitsPluck = true
                }
            }
            self.held = nil
        }
        guard !Self.isComplete(tuner) else { return }
        if awaitsPluck {
            guard !frame.onsets.isEmpty else { return }
            awaitsPluck = false
        }
        let before = tuner.tuned
        tuner.feed(frame)
        if let string = tuner.lockedString, tuner.tuned.contains(string), !before.contains(string) {
            held = (string, frame.time + Self.pause)
        }
    }
}

/// Einführung beim ersten Start: Begrüßung, Mikrofontest, Stimmen.
public struct Onboarding: Sendable {
    public enum Step: Int, CaseIterable, Sendable { case welcome, microphone, tuning }

    /// Beim erneuten Ansehen führt Abbrechen zurück zur offenen Lektion.
    public let isFirstRun: Bool
    public private(set) var step = Step.welcome
    public private(set) var soundCheck = SoundCheck()
    private var guide = TuningGuide()

    public init(isFirstRun: Bool) { self.isFirstRun = isFirstRun }

    /// Wer schon eine Lektion erledigt hat, braucht keine Einführung.
    public static func isNeeded(wasShown: Bool, completed: Set<String>) -> Bool { !wasShown && completed.isEmpty }

    public mutating func advance(tuner: inout TunerState) {
        guard let next = Step(rawValue: step.rawValue + 1) else { return }
        step = next
        if next == .tuning {
            guide = TuningGuide()
            tuner.lockedString = TuningGuide.nextString(tuner)
        }
    }

    public mutating func goBack() {
        guard let previous = Step(rawValue: step.rawValue - 1) else { return }
        step = previous
    }

    public mutating func feed(_ frame: AnalysisFrame, tuner: inout TunerState) {
        switch step {
        case .welcome: break
        case .microphone: soundCheck.feed(frame)
        case .tuning: guide.feed(frame, tuner: &tuner)
        }
    }
}
