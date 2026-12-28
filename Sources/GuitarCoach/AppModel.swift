import GuitarCore
import Observation
import QuartzCore
import SwiftUI

enum Page: Hashable {
    case tuner
    case lesson(String)
}

enum LessonMode: Hashable { case practice, play }

@MainActor @Observable
final class AppModel {
    var page: Page { didSet { if page != oldValue { openPage() } } }
    var leftHanded: Bool { didSet { defaults.set(leftHanded, forKey: "leftHanded") } }
    var tuner = TunerState()
    var isMenuOpen = false
    private(set) var session: PracticeSession?
    var mode = LessonMode.practice { didSet { if mode != oldValue { openPage() } } }
    /// Schläge pro Minute im Spielmodus.
    var tempo: Double { didSet { defaults.set(tempo, forKey: "tempo") } }
    private(set) var play: PlaySession?
    private(set) var calibration: Calibration?
    private(set) var latencies: [String: Double]
    private(set) var microphone = MicrophoneStatus.starting
    private(set) var inputDevices: [InputDevice] = []
    private(set) var inputDevice: String?
    private(set) var level = 0.0
    private(set) var heard: Int?
    private(set) var isPlaying = false
    private(set) var playbackFailed = false
    private(set) var completed: Set<String>
    private(set) var entryLevel: Int

    @ObservationIgnored private let defaults = UserDefaults.standard
    @ObservationIgnored private let input = Microphone()
    @ObservationIgnored private let player = ExamplePlayer()
    @ObservationIgnored private var playback: Task<Void, Never>?

    init() {
        let done = Set(UserDefaults.standard.stringArray(forKey: "completed") ?? [])
        completed = done
        entryLevel = max(1, UserDefaults.standard.integer(forKey: "entryLevel"))
        let savedTempo = UserDefaults.standard.double(forKey: "tempo")
        tempo = savedTempo > 0 ? savedTempo : 60
        latencies = UserDefaults.standard.dictionary(forKey: "latencies") as? [String: Double] ?? [:]
        leftHanded = UserDefaults.standard.bool(forKey: "leftHanded")
        page = done.isEmpty ? .tuner : .lesson((Course.lessons.first { !done.contains($0.id) } ?? Course.lessons[0]).id)
        openPage()
        input.onStatus = { [weak self] status in MainActor.assumeIsolated { self?.microphone = status } }
        input.preferredDevice = defaults.string(forKey: "inputDevice")
        input.onDevices = { [weak self] devices, active in
            MainActor.assumeIsolated {
                self?.inputDevices = devices
                self?.inputDevice = active
            }
        }
        input.onFrame = { [weak self] frame in MainActor.assumeIsolated { self?.receive(frame) } }
    }

    var lesson: Lesson? {
        guard case .lesson(let id) = page else { return nil }
        return Course.lessons.first { $0.id == id }
    }

    var isTuning: Bool {
        guard let lesson else { return true }
        if case .tuning = lesson.exercise { return true }
        return false
    }

    var isLessonFinished: Bool {
        lesson != nil && (isTuning ? tuner.tuned.count == Guitar.openStrings.count : session?.isFinished == true)
    }

    /// Gemessene Verzögerung des benutzten Mikrofons.
    var latency: Double? { inputDevice.flatMap { latencies[$0] } }

    var currentStep: PracticeStep? {
        mode == .play ? (play ?? previewPlay)?.current?.step : session?.current
    }

    var nextStep: PracticeStep? {
        if mode == .play { return (play ?? previewPlay).flatMap { $0.score.steps.dropFirst($0.index + 1).first?.step } }
        return session.flatMap { $0.steps.dropFirst($0.index + 1).first }
    }

    /// Zeigt vor dem Start den ersten Griff.
    private var previewPlay: PlaySession? {
        lesson?.score.map { PlaySession(score: $0, tempo: tempo, latency: 0, startTime: 0) }
    }

    /// Anteil der laufenden Übung, 0…1.
    var progress: Double {
        if isTuning { return Double(tuner.tuned.count) / Double(Guitar.openStrings.count) }
        if mode == .play { return play.map { Double($0.index) / Double($0.score.steps.count) } ?? 0 }
        return session.map { Double($0.index) / Double($0.steps.count) } ?? 0
    }

    /// Die nächsten Schritte nach dem aktuellen.
    var upcomingLabels: [String] {
        if mode == .play {
            return (play ?? previewPlay).map { play in play.score.steps.dropFirst(play.index + 1).prefix(5).map(\.step.label) } ?? []
        }
        return session.map { session in session.steps.dropFirst(session.index + 1).prefix(5).map(\.label) } ?? []
    }

    func open(_ page: Page) {
        self.page = page
        isMenuOpen = false
    }

    func startPlaying() {
        calibration = nil
        play = lesson?.score.map { PlaySession(score: $0, tempo: tempo, latency: latency ?? 0, startTime: CACurrentMediaTime()) }
    }

    func stopPlaying() {
        play = nil
        calibration = nil
    }

    func startCalibration() {
        play = nil
        calibration = Calibration(startTime: CACurrentMediaTime())
    }

    func skipPlayStep() { play?.skip(at: CACurrentMediaTime()) }

    func startListening() { input.start() }

    func selectInput(_ id: String) {
        defaults.set(id, forKey: "inputDevice")
        input.preferredDevice = id
        stopPlaying()
        input.start()
    }

    func isUnlocked(_ lesson: Lesson) -> Bool {
        Course.isUnlocked(lesson, completed: completed, entryLevel: entryLevel)
    }

    func enter(level: Level) {
        entryLevel = max(entryLevel, level.id)
        defaults.set(entryLevel, forKey: "entryLevel")
        if let first = level.lessons.first { open(.lesson(first.id)) }
    }

    func restart() { openPage() }

    func skipStep() {
        session?.skip()
        storeIfFinished()
    }

    func playExample(all: Bool) {
        guard let session else { return }
        let steps = all ? session.steps : session.current.map { [$0] } ?? []
        stopExample()
        guard let duration = player.play(steps) else {
            playbackFailed = true
            return
        }
        playbackFailed = false
        isPlaying = true
        playback = Task { [weak self] in
            // Nachhall abwarten, damit die App sich nicht selbst hört.
            try? await Task.sleep(for: .seconds(duration + 0.5))
            if !Task.isCancelled { self?.isPlaying = false }
        }
    }

    func stopExample() {
        playback?.cancel()
        player.stop()
        isPlaying = false
    }

    private func openPage() {
        stopExample()
        playbackFailed = false
        tuner = TunerState()
        heard = nil
        stopPlaying()
        if case .practice(let steps)? = lesson?.exercise {
            session = PracticeSession(steps: steps)
        } else {
            session = nil
        }
    }

    private func receive(_ frame: AnalysisFrame) {
        level = frame.level
        guard !isPlaying else {
            heard = nil
            return
        }
        heard = frame.pitch?.midi
        if isTuning {
            tuner.feed(frame)
        } else if mode == .play {
            play?.feed(frame)
            calibration?.feed(frame)
            if case .measured(let value)? = calibration?.outcome, let inputDevice, latencies[inputDevice] != value {
                latencies[inputDevice] = value
                defaults.set(latencies, forKey: "latencies")
            }
        } else {
            session?.feed(frame)
        }
        storeIfFinished()
    }

    private func storeIfFinished() {
        guard isLessonFinished, let lesson, !completed.contains(lesson.id) else { return }
        completed.insert(lesson.id)
        defaults.set(completed.sorted(), forKey: "completed")
    }
}
