import GuitarCore
import SwiftUI

/// Üben ohne Takt: Die Lektion wartet auf jeden Ton.
struct PracticeView: View {
    @Environment(AppModel.self) private var model
    @State private var showsText = false
    let lesson: Lesson
    let session: PracticeSession

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            if session.isFinished {
                LessonFinished(lesson: lesson, skipped: session.skipped)
                SectionMenu()
            } else {
                StepHero(label: session.current?.label ?? "", upcoming: model.upcomingLabels, instruction: instruction) {
                    if session.current?.isBend == true { BendMeter(cents: session.bendCents) } else { feedback }
                    TechniqueNotice(hint: session.hint)
                    if session.suggestsDrill {
                        UiButton(title: tr("Saite für Saite prüfen", "Check string by string"), icon: "list.number", kind: .primary) { model.startDrill() }
                            .keyboardShortcut(.defaultAction)
                    }
                }
                // Die Erklärung steht nur am Anfang da, danach gehört der Platz dem Spielen.
                if (session.index == 0 && !session.isDrilling) || showsText {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(lesson.text).font(.lead).foregroundStyle(Color.fg)
                        Label(lesson.tip, systemImage: "lightbulb").font(.bodyText).foregroundStyle(Color.fgMuted)
                    }
                    .frame(maxWidth: 680, alignment: .leading)
                }
                Spacer(minLength: 0)
                if model.playbackFailed { Notice(tone: .danger, text: tr("Vorspielen klappt nicht. Prüfe die Tonausgabe des Mac.", "Playback isn’t working. Check your Mac’s sound output.")) }
                SectionMenu()
                controls
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onChange(of: lesson.id) { showsText = false }
    }

    private var instruction: String? {
        session.isDrilling ? tr("Halte den Griff und zupfe die Saiten einzeln.", "Hold the chord and pluck the strings one by one.") : session.current?.instruction
    }

    private var controls: some View {
        HStack(spacing: 4) {
            if model.isPlaying {
                UiButton(title: tr("Stopp", "Stop"), icon: "stop.fill") { model.stopExample() }
            } else {
                UiButton(title: tr("Vorspielen", "Listen"), icon: "play.fill") { model.playExample(all: false) }
                UiButton(title: lesson.singAlong != nil ? tr("Melodie anhören", "Hear the melody") : lesson.song == nil ? tr("Ganze Übung", "Whole exercise") : tr("Alles vorspielen", "Listen to all"), icon: "play.square.stack", kind: .quiet) { model.playExample(all: true) }
            }
            if session.isDrilling { UiButton(title: tr("Ganzer Griff", "Whole chord"), icon: "arrow.uturn.backward", kind: .quiet) { model.stopDrill() } }
            UiButton(title: tr("Überspringen", "Skip"), icon: "forward.fill", kind: .quiet) { model.skipStep() }
            UiButton(title: tr("Von vorn", "Start over"), icon: "arrow.counterclockwise", kind: .quiet) { model.restart() }
            if lesson.basics != nil { UiButton(title: tr("Zeichnung", "Drawing"), icon: "photo", kind: .quiet) { model.showBasics() } }
            if session.index > 0 {
                UiButton(title: showsText ? tr("Erklärung ausblenden", "Hide explanation") : tr("Erklärung", "Explanation"), icon: "lightbulb", kind: .quiet) { showsText.toggle() }
            }
        }
    }

    @ViewBuilder private var feedback: some View {
        switch session.feedback {
        case .waiting:
            Notice(tone: .neutral, text: model.microphone == .listening ? tr("Spiel los, ich höre zu", "Go ahead, I’m listening") : tr("Warte auf das Mikrofon", "Waiting for the microphone"), font: .feedback)
        case .correct(let name):
            Notice(tone: .success, text: tr("\(name) stimmt", "\(name) is right"), font: .feedback)
        case .strummed:
            Notice(tone: .success, text: tr("Schlag gehört", "Heard your strum"), font: .feedback)
        case .drilled:
            Notice(tone: .success, text: tr("Alle Saiten klingen. Jetzt der ganze Griff!", "All strings ring. Now the whole chord!"), font: .feedback)
        case .wrongNote(let played, _):
            if case .note(let note)? = session.current { TipNotice(tip: note.tip(played: played)) }
        case .weakChord(let mistake):
            TipNotice(tip: mistake.tip)
        case .deadString(let note):
            TipNotice(tip: ChordMistake.silent([note]).tip)
        }
    }
}

struct LessonFinished: View {
    @Environment(AppModel.self) private var model
    let lesson: Lesson
    let skipped: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 18) {
                Image(systemName: skipped == 0 ? "checkmark.circle.fill" : "flag.checkered").font(.display)
                    .foregroundStyle(skipped == 0 ? Color.success : .fgMuted).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(skipped == 0 ? tr("Geschafft", "Well done") : tr("Beendet", "Finished")).font(.display).foregroundStyle(Color.fg)
                    Text(skipped == 0 ? lesson.goal : tr("\(skipped) übersprungen. Spiel sie noch einmal, dann sitzt die Lektion.", "\(skipped) skipped. Play the lesson again to master it.")).font(.lead).foregroundStyle(Color.fgMuted)
                }
            }
            GoalNotice()
            if skipped == 0 { SongHint(songs: model.newSongs(after: lesson)) }
            HStack(spacing: 10) {
                if let next = model.following(lesson) {
                    UiButton(title: tr("Weiter: \(next.title)", "Next: \(next.title)"), icon: "arrow.right", kind: .primary) { model.open(.lesson(next.id)) }
                }
                if lesson.hasExercise {
                    UiButton(title: lesson.singAlong == nil ? tr("Jetzt im Takt spielen", "Now play in time") : tr("Jetzt mitsingen", "Now sing along"), icon: lesson.singAlong == nil ? "metronome" : "music.mic") { model.mode = .play }
                }
                UiButton(title: tr("Noch einmal", "Again"), icon: "arrow.counterclockwise", kind: .quiet) { model.restart() }
            }
        }
    }
}

/// Zeigt Lieder, für die nach dieser Lektion alle Griffe da sind.
private struct SongHint: View {
    @Environment(AppModel.self) private var model
    let songs: [Lesson]

    var body: some View {
        if !songs.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Label(songs.count == 1 ? tr("Dieses Lied kannst du jetzt", "You can play this song now") : tr("Diese Lieder kannst du jetzt", "You can play these songs now"), systemImage: "music.mic")
                    .font(.heading).foregroundStyle(Color.fg)
                HStack(spacing: 10) {
                    ForEach(songs) { song in UiButton(title: song.title, icon: "music.note") { model.sing(song) } }
                }
            }
        }
    }
}
