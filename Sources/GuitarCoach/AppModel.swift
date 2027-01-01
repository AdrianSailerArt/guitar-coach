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
    var page: Page { didSet { if page != oldValue { section = nil; isReading = lesson?.basics != nil; openPage() } } }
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
    /// Solange der Fortschritt offen ist, ruht die Übung.
    private(set) var isShowingProgress = false
    private(set) var log = PracticeLog()
    var dailyGoal: Int { didSet { defaults.set(dailyGoal, forKey: "dailyGoal") } }
    /// Läuft die Einführung, ist nur sie zu sehen.
    private(set) var onboarding: Onboarding?
    /// Antwort in der Einführung, gilt erst mit ihrem Abschluss.
    var experience = Experience.new
    /// Die Erklärseite der Lektion ist offen.
    private(set) var isReading = false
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
    private(set) var isPlaying = false { didSet { if !isPlaying { playingGrip = nil; melody = nil } } }
    private(set) var playbackFailed = false
    /// Beginn und Tempo der vorgespielten Liedmelodie, damit das Liedblatt mitläuft.
    private(set) var melody: (start: Double, tempo: Double)?
    private(set) var completed: Set<String>
    private(set) var entryLevel: Int

    @ObservationIgnored private var clock = PracticeClock()
    /// Noch nicht gesicherte Übungszeit in Sekunden.
    @ObservationIgnored private var unsaved = 0.0
    /// Der Abschluss einer Runde zählt nur einmal.
    @ObservationIgnored private var isRecorded = false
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
        // Stufe 0 kam später dazu: Wer schon etwas erledigt hat, steigt weiter bei Stufe 1 ein.
        let entry = UserDefaults.standard.object(forKey: "entryLevel") as? Int ?? (done.isEmpty ? 0 : 1)
        UserDefaults.standard.set(entry, forKey: "entryLevel")
        entryLevel = entry
        let savedTempo = UserDefaults.standard.double(forKey: "tempo")
        tempo = savedTempo > 0 ? savedTempo : 60
        let goal = UserDefaults.standard.integer(forKey: "dailyGoal")
        dailyGoal = PracticeLog.goals.contains(goal) ? goal : 10
        latencies = UserDefaults.standard.dictionary(forKey: "latencies") as? [String: Double] ?? [:]
        leftHanded = UserDefaults.standard.bool(forKey: "leftHanded")
        // Die Einführung stimmt selbst, danach geht es immer mit der nächsten Lektion weiter.
        let isNew = Onboarding.isNeeded(wasShown: UserDefaults.standard.bool(forKey: "onboarded"), completed: done)
        page = isNew ? .tuner : .lesson((Course.next(completed: done, entryLevel: entry) ?? Course.lessons[0]).id)
        if let data = defaults.data(forKey: "practiceLog"), let saved = try? JSONDecoder().decode(PracticeLog.self, from: data) { log = saved }
        if isNew { onboarding = Onboarding(isFirstRun: true) }
        experience = Experience(entryLevel: entry)
        showImported(library.load())
        isReading = lesson?.basics != nil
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
        return lesson(id: id)
    }

    private func lesson(id: String) -> Lesson? { importedLessons[id] ?? Course.lessons.first { $0.id == id } }

    var isTuning: Bool {
        guard let lesson else { return true }
        if case .tuning = lesson.exercise { return true }
        return false
    }

    var isLessonFinished: Bool {
        if let lesson, case .reading = lesson.exercise { return !isReading }
        return lesson != nil && (isTuning ? tuner.tuned.count == Guitar.openStrings.count : session?.isFinished == true)
    }

    /// Gemessene Verzögerung des benutzten Mikrofons.
    var latency: Double? { inputDevice.flatMap { latencies[$0] } }

    var currentStep: PracticeStep? {
        mode == .play ? (play ?? previewPlay).flatMap { $0.current ?? ($0.isSteady ? $0.score.steps.last : nil) }?.step : session?.current
    }

    var nextStep: PracticeStep? {
        if mode == .play { return (play ?? previewPlay).flatMap { $0.score.steps.dropFirst($0.index + 1).first?.step } }
        return session?.upcoming.first
    }

    /// Zeigt vor dem Start den ersten Griff.
    private var previewPlay: PlaySession? {
        score.map { PlaySession(score: $0, tempo: tempo, latency: 0, startTime: 0, isSteady: lesson?.singAlong != nil) }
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
        return session?.upcoming.prefix(5).map(\.label) ?? []
    }

    func open(_ page: Page) {
        self.page = page
        isMenuOpen = false
        isShowingProgress = false
    }

    func startPlaying() {
        stopExample()
        isRecorded = false
        calibration = nil
        play = score.map { PlaySession(score: $0, tempo: tempo, latency: latency ?? 0, startTime: CACurrentMediaTime(), isSteady: lesson?.singAlong != nil) }
    }

    func stopPlaying() {
        play = nil
        calibration = nil
    }

    func startCalibration() {
        stopExample()
        play = nil
        calibration = Calibration(startTime: CACurrentMediaTime())
    }

    func skipPlayStep() { play?.skip(at: CACurrentMediaTime()) }

    func startListening() { input.start() }

    /// In der Einführung startet das Mikrofon erst, wenn erklärt ist, wofür.
    func launch() {
        if onboarding == nil { startListening() }
    }

    func startOnboarding() {
        experience = Experience(entryLevel: entryLevel)
        isMenuOpen = false
        openPage()
        onboarding = Onboarding(isFirstRun: false)
    }

    func advanceOnboarding() {
        onboarding?.advance(tuner: &tuner)
        if microphone != .listening { startListening() }
    }

    func goBackInOnboarding() { onboarding?.goBack() }

    /// Fertig oder abgebrochen. Nur wer alle Saiten gestimmt hat, hat auch die erste Lektion geschafft.
    func closeOnboarding() {
        guard let onboarding else { return }
        let isComplete = TuningGuide.isComplete(tuner)
        self.onboarding = nil
        defaults.set(true, forKey: "onboarded")
        if microphone != .listening { startListening() }
        guard onboarding.isFirstRun || isComplete else { return openPage() }
        if experience != Experience(entryLevel: entryLevel) {
            entryLevel = experience.entryLevel
            defaults.set(entryLevel, forKey: "entryLevel")
        }
        if isComplete { record(Course.tuning, steps: 1, skipped: 0, mistakes: 0) }
        if let nextLesson { page = .lesson(nextLesson.id) }
        openPage()
    }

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

    func completedCount(in level: Level) -> Int { level.lessons.count { isMastered($0) } }

    /// Geschafft heißt: ohne Überspringen gespielt. `completed` schaltet nur die nächste Lektion frei.
    func isMastered(_ lesson: Lesson) -> Bool { log.isMastered(lesson.id, completed: completed) }

    var minutesToday: Int { log.minutes(on: .now) }
    var goalShare: Double { min(1, Double(minutesToday) / Double(dailyGoal)) }

    /// Höchstens drei Vorschläge, mehr wirkt wie ein Berg.
    var reviews: [(lesson: Lesson, reason: PracticeLog.ReviewReason)] {
        Array(log.reviews(on: .now).lazy.compactMap { review in
            // Stimmen und reine Erklärungen gehören nicht dazu.
            self.lesson(id: review.id).flatMap { $0.hasExercise ? ($0, review.reason) : nil }
        }.prefix(3))
    }

    func openProgress() {
        stopExample()
        stopPlaying()
        isShowingProgress = true
    }

    func closeProgress() { isShowingProgress = false }

    func review(_ lesson: Lesson) {
        mode = .practice
        open(.lesson(lesson.id))
        restart()
    }

    func enter(level: Level) {
        entryLevel = max(entryLevel, level.id)
        defaults.set(entryLevel, forKey: "entryLevel")
        if let first = level.lessons.first { open(.lesson(first.id)) }
    }

    func restart() { openPage() }

    /// Zurück zur Erklärseite, die Übung bleibt dort stehen, wo sie war.
    func showBasics() {
        stopExample()
        isReading = true
    }

    /// Nach der Erklärung kommt die Übung. Gibt es keine, geht es gleich mit der nächsten Lektion weiter.
    func finishReading() {
        isReading = false
        storeIfFinished()
        if let lesson, !lesson.hasExercise, let next = following(lesson) { open(.lesson(next.id)) }
    }

    /// Bei der Einstiegsstufe, die die Einführung gerade anbietet. Ohne neue Antwort bleibt alles, wie es ist.
    var plannedLevel: Level? {
        let id = experience == Experience(entryLevel: entryLevel) ? entryLevel : experience.entryLevel
        return Course.levels.first { $0.id == id }
    }

    /// Was nach einer Lektion kommt. Gestimmt ist meist schon seit der Einführung.
    func following(_ lesson: Lesson) -> Lesson? {
        // Nach einem Lied geht es im Kurs weiter, nicht mit einem vielleicht noch zu schweren Lied.
        if lesson.singAlong != nil { return nextLesson?.id == lesson.id ? Course.lesson(after: lesson.id) : nextLesson }
        let next = Course.lesson(after: lesson.id)
        return next?.id == Course.tuning.id && completed.contains(Course.tuning.id) ? Course.lesson(after: Course.tuning.id) : next
    }

    func skipStep() {
        session?.skip()
        storeIfFinished()
    }

    /// Einen schwierigen Griff Saite für Saite prüfen und wieder zurück.
    func startDrill() {
        stopExample()
        session?.startDrill()
    }

    func stopDrill() {
        stopExample()
        session?.stopDrill()
    }

    func playExample(all: Bool) {
        if all, lesson?.singAlong != nil { return playMelody() }
        guard let session, let score else { return }
        if !all, session.isDrilling, let current = session.current {
            return listen(to: [TimedStep(step: current, start: 0, beats: 2)], tempo: 60)
        }
        // Gebundene Töne ergeben nur zusammen mit ihrem Anschlag Sinn.
        var start = session.index
        while start > 0, start < score.steps.count, score.steps[start].step.technique?.isBound == true { start -= 1 }
        let steps = all ? score.steps : Array(score.steps[start..<min(session.index + 1, score.steps.count)])
        listen(to: steps, tempo: tempo)
    }

    /// Spielt das ganze Lied mit Melodie und Akkorden vor.
    func playMelody() {
        guard let song = lesson?.singAlong else { return }
        listen(melodyTempo: tempo) { [tempo] in ExamplePlayer.render(song, tempo: tempo) }
    }

    /// Lieder, deren Griffe man nach dieser Lektion alle kennt.
    func newSongs(after lesson: Lesson) -> [Lesson] { SongBook.songs(after: lesson.id).filter { !isMastered($0) } }

    func sing(_ song: Lesson) {
        mode = .play
        open(.lesson(song.id))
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
        listen { ExamplePlayer.render(steps, tempo: tempo) }
    }

    private func listen(melodyTempo: Double? = nil, render: @escaping @Sendable () -> [Float]) {
        stopExample()
        playbackFailed = false
        isPlaying = true
        playback = Task { [weak self] in
            // Ein ganzer Song braucht einen Moment, das Fenster soll dabei nicht hängen.
            let audio = await Task.detached(operation: render).value
            guard !Task.isCancelled, let self else { return }
            guard let duration = player.play(audio) else {
                playbackFailed = true
                isPlaying = false
                return
            }
            if let melodyTempo { melody = (CACurrentMediaTime(), melodyTempo) }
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
    private var tempoKey: String { (lesson?.song?.id ?? lesson?.singAlong?.id).map { "tempo-\($0)" } ?? "tempo" }

    func importFile(_ url: URL) {
        importError = nil
        closeGrips()
        closeProgress()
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
            log.forget(song.id)
            saveLog()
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
        isRecorded = false
        if unsaved > 0 { saveLog() }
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
        tempo = saved > 0 ? saved : song?.startTempo ?? lesson?.singAlong?.startTempo ?? 60
    }

    private func receive(_ frame: AnalysisFrame) {
        level = frame.level
        if onboarding != nil {
            onboarding?.feed(frame, tuner: &tuner)
            return
        }
        guard !isPlaying, !isShowingGrips, !isShowingProgress, !isReading else {
            heard = nil
            return
        }
        heard = frame.pitch?.midi
        countPractice(frame)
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
        if mode == .play, !isRecorded, let lesson, lesson.singAlong != nil, let play, play.isFinished {
            isRecorded = true
            // Beim Mitsingen überhört das Mikrofon einzelne Schläge, deshalb reichen zwei Drittel.
            if PlaySummary(play.results).isMostlyPlayed { record(lesson, steps: play.results.count, skipped: 0, mistakes: 0) }
            return
        }
        // Ein einzelner Abschnitt ist noch nicht der ganze Song.
        guard !isRecorded, isLessonFinished, section == nil, let lesson else { return }
        isRecorded = true
        let round = isTuning ? nil : session
        record(lesson, steps: round?.steps.count ?? 1, skipped: round?.skipped ?? 0, mistakes: round?.mistakes ?? 0)
    }

    private func record(_ lesson: Lesson, steps: Int, skipped: Int, mistakes: Int) {
        log.finish(lesson.id, steps: steps, skipped: skipped, mistakes: mistakes, wasCompleted: completed.contains(lesson.id), on: .now)
        saveLog()
        completed.insert(lesson.id)
        defaults.set(completed.sorted(), forKey: "completed")
    }

    /// Stimmen, Einmessen und das Ausprobieren nach dem Ende zählen nicht als Üben.
    private func countPractice(_ frame: AnalysisFrame) {
        let isActive = !isTuning && (mode == .play ? play.map { !$0.isFinished } ?? false : session?.isFinished == false)
        guard isActive, !isMenuOpen, let onset = frame.onsets.last else { return }
        let duration = clock.strike(at: onset)
        guard duration > 0 else { return }
        log.addPractice(duration, on: .now)
        unsaved += duration
        if unsaved >= 10 { saveLog() }
    }

    private func saveLog() {
        unsaved = 0
        if let data = try? JSONEncoder().encode(log) { defaults.set(data, forKey: "practiceLog") }
    }
}
