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
    var page: Page { didSet { if page != oldValue { section = nil; openPage() } } }
    var leftHanded: Bool { didSet { defaults.set(leftHanded, forKey: "leftHanded") } }
    /// Beobachtet wird `Language.current` selbst.
    var language: Language {
        get { Language.current }
        set {
            Language.current = newValue
            defaults.set(newValue.rawValue, forKey: "language")
        }
    }
    var tuner = TunerState()
    var isMenuOpen = false
    /// Übersicht aller Griffe des offenen Songs. Solange sie offen ist, ruht die Übung.
    private(set) var isShowingGrips = false
    /// Griff, der gerade aus der Übersicht vorgespielt wird.
    private(set) var playingGrip: ChordShape?
    /// Songs: gewählter Abschnitt, nil = ganzer Song.
    private(set) var section: Int?
    /// Noten der offenen Lektion oder des Abschnitts. Gespeichert, weil lange Songs teuer zu berechnen sind.
    private(set) var score: Score?
    private(set) var highestFret = 0
    private(set) var importedLevel = Course.imported([])
    var isChoosingFile = false
    /// Gelesene Datei mit mehreren Spuren, wartet auf die Auswahl.
    var pendingImport: TabFile?
    private(set) var importError: String?
    private(set) var session: PracticeSession?
    var mode = LessonMode.practice { didSet { if mode != oldValue { openPage() } } }
    /// Schläge pro Minute im Spielmodus.
    var tempo: Double { didSet { defaults.set(tempo, forKey: tempoKey) } }
    private(set) var play: PlaySession?
    private(set) var calibration: Calibration?
    private(set) var latencies: [String: Double]
    private(set) var microphone = MicrophoneStatus.starting
    private(set) var inputDevices: [InputDevice] = []
    private(set) var inputDevice: String?
    private(set) var level = 0.0
    private(set) var heard: Int?
    private(set) var isPlaying = false { didSet { if !isPlaying { playingGrip = nil } } }
    private(set) var playbackFailed = false
    private(set) var completed: Set<String>
    private(set) var entryLevel: Int

    @ObservationIgnored private let defaults = UserDefaults.standard
    @ObservationIgnored private let input = Microphone()
    @ObservationIgnored private let player = ExamplePlayer()
    @ObservationIgnored private var playback: Task<Void, Never>?
    @ObservationIgnored private let library = SongLibrary()
    @ObservationIgnored private var importedLessons: [String: Lesson] = [:]

    init() {
        Language.current = UserDefaults.standard.string(forKey: "language").flatMap(Language.init) ?? .system
        let done = Set(UserDefaults.standard.stringArray(forKey: "completed") ?? [])
        completed = done
        let entry = max(1, UserDefaults.standard.integer(forKey: "entryLevel"))
        entryLevel = entry
        let savedTempo = UserDefaults.standard.double(forKey: "tempo")
        tempo = savedTempo > 0 ? savedTempo : 60
        latencies = UserDefaults.standard.dictionary(forKey: "latencies") as? [String: Double] ?? [:]
        leftHanded = UserDefaults.standard.bool(forKey: "leftHanded")
        page = done.isEmpty ? .tuner : .lesson((Course.next(completed: done, entryLevel: entry) ?? Course.lessons[0]).id)
        showImported(library.load())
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
        return importedLessons[id] ?? Course.lessons.first { $0.id == id }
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
        score.map { PlaySession(score: $0, tempo: tempo, latency: 0, startTime: 0) }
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
        play = score.map { PlaySession(score: $0, tempo: tempo, latency: latency ?? 0, startTime: CACurrentMediaTime()) }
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
        importedLessons[lesson.id] != nil || Course.isUnlocked(lesson, completed: completed, entryLevel: entryLevel)
    }

    /// Hier geht es im Kurs weiter, nil = alles erledigt.
    var nextLesson: Lesson? { Course.next(completed: completed, entryLevel: entryLevel) }

    func completedCount(in level: Level) -> Int { level.lessons.count { completed.contains($0.id) } }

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
        guard let session, let score else { return }
        // Gebundene Töne ergeben nur zusammen mit ihrem Anschlag Sinn.
        var start = session.index
        while start > 0, start < score.steps.count, score.steps[start].step.technique?.isBound == true { start -= 1 }
        let steps = all ? score.steps : Array(score.steps[start..<min(session.index + 1, score.steps.count)])
        listen(to: steps, tempo: tempo)
    }

    func openGrips() {
        stopExample()
        playbackFailed = false
        isShowingGrips = true
    }

    func closeGrips() {
        guard isShowingGrips else { return }
        stopExample()
        isShowingGrips = false
    }

    func playGrip(_ shape: ChordShape) {
        listen(to: [TimedStep(step: .chord(shape), start: 0, beats: 2)], tempo: 60)
        playingGrip = shape
    }

    private func listen(to steps: [TimedStep], tempo: Double) {
        stopExample()
        playbackFailed = false
        isPlaying = true
        playback = Task { [weak self] in
            // Ein ganzer Song braucht einen Moment, das Fenster soll dabei nicht hängen.
            let audio = await Task.detached { ExamplePlayer.render(steps, tempo: tempo) }.value
            guard !Task.isCancelled, let self else { return }
            guard let duration = player.play(audio) else {
                playbackFailed = true
                isPlaying = false
                return
            }
            // Nachhall abwarten, damit die App sich nicht selbst hört.
            try? await Task.sleep(for: .seconds(duration + 0.5))
            if !Task.isCancelled { isPlaying = false }
        }
    }

    func stopExample() {
        playback?.cancel()
        player.stop()
        isPlaying = false
    }

    func select(section: Int?) {
        self.section = section
        openPage()
    }

    /// Jeder Song merkt sich sein Tempo, die Lektionen teilen sich eins.
    private var tempoKey: String { lesson?.song.map { "tempo-\($0.id)" } ?? "tempo" }

    func importFile(_ url: URL) {
        importError = nil
        closeGrips()
        isMenuOpen = true
        do {
            let file = try TabFile(data: Data(contentsOf: url), fileName: url.lastPathComponent)
            if let only = file.tracks.first, file.tracks.count == 1 { add(only, from: file) } else { pendingImport = file }
        } catch let error as TabImportError {
            importError = error.localizedDescription
        } catch {
            importError = tr("Die Datei lässt sich nicht öffnen: \(error.localizedDescription)", "The file can’t be opened: \(error.localizedDescription)")
        }
    }

    func importFailed(_ error: Error) { importError = tr("Die Datei lässt sich nicht öffnen: \(error.localizedDescription)", "The file can’t be opened: \(error.localizedDescription)") }

    func add(_ track: TabTrack, from file: TabFile) {
        pendingImport = nil
        let song = SongBuilder.build(file, track: track, id: "import-\(UUID().uuidString)").song
        do {
            try library.save(song)
            showImported(library.load())
            open(.lesson(song.id))
        } catch {
            importError = tr("Der Song lässt sich nicht speichern: \(error.localizedDescription)", "The song can’t be saved: \(error.localizedDescription)")
        }
    }

    func delete(_ song: Song) {
        do {
            try library.delete(song)
            if page == .lesson(song.id) { page = .tuner }
            showImported(library.load())
            defaults.removeObject(forKey: "tempo-\(song.id)")
            completed.remove(song.id)
            defaults.set(completed.sorted(), forKey: "completed")
        } catch {
            importError = tr("Der Song lässt sich nicht löschen: \(error.localizedDescription)", "The song can’t be deleted: \(error.localizedDescription)")
        }
    }

    private func showImported(_ songs: [Song]) {
        importedLevel = Course.imported(songs)
        importedLessons = Dictionary(importedLevel.lessons.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    private func openPage() {
        stopExample()
        playbackFailed = false
        tuner = TunerState()
        heard = nil
        stopPlaying()
        let song = lesson?.song
        score = song?.score(section: section) ?? lesson?.score
        highestFret = score?.steps.flatMap(\.step.positions).map(\.fret).max() ?? 0
        session = score.map { PracticeSession(steps: $0.steps.map(\.step)) }
        let saved = defaults.double(forKey: tempoKey)
        tempo = saved > 0 ? saved : song?.startTempo ?? 60
    }

    private func receive(_ frame: AnalysisFrame) {
        level = frame.level
        guard !isPlaying, !isShowingGrips else {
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
        // Ein einzelner Abschnitt ist noch nicht der ganze Song.
        guard isLessonFinished, section == nil, let lesson, !completed.contains(lesson.id) else { return }
        completed.insert(lesson.id)
        defaults.set(completed.sorted(), forKey: "completed")
    }
}
