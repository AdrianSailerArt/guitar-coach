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
                StepHero(label: session.current?.label ?? "", upcoming: model.upcomingLabels, instruction: session.current?.instruction) {
                    if session.current?.isBend == true { BendMeter(cents: session.bendCents) } else { feedback }
                    TechniqueNotice(hint: session.hint)
                }
                // Die Erklärung steht nur am Anfang da, danach gehört der Platz dem Spielen.
                if session.index == 0 || showsText {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(lesson.text).font(.lead).foregroundStyle(Color.fg)
                        Label(lesson.tip, systemImage: "lightbulb").font(.bodyText).foregroundStyle(Color.fgMuted)
                    }
                    .frame(maxWidth: 680, alignment: .leading)
                }
                Spacer(minLength: 0)
                if model.playbackFailed { Notice(tone: .danger, text: "Vorspielen klappt nicht. Prüfe die Tonausgabe des Mac.") }
                SectionMenu()
                controls
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onChange(of: lesson.id) { showsText = false }
    }

    private var controls: some View {
        HStack(spacing: 4) {
            if model.isPlaying {
                UiButton(title: "Stopp", icon: "stop.fill") { model.stopExample() }
            } else {
                UiButton(title: "Vorspielen", icon: "play.fill") { model.playExample(all: false) }
                UiButton(title: lesson.song == nil ? "Ganze Übung" : "Alles vorspielen", icon: "play.square.stack", kind: .quiet) { model.playExample(all: true) }
            }
            UiButton(title: "Überspringen", icon: "forward.fill", kind: .quiet) { model.skipStep() }
            UiButton(title: "Von vorn", icon: "arrow.counterclockwise", kind: .quiet) { model.restart() }
            if session.index > 0 {
                UiButton(title: showsText ? "Erklärung ausblenden" : "Erklärung", icon: "lightbulb", kind: .quiet) { showsText.toggle() }
            }
        }
    }

    @ViewBuilder private var feedback: some View {
        switch session.feedback {
        case .waiting:
            Notice(tone: .neutral, text: model.microphone == .listening ? "Spiel los, ich höre zu" : "Warte auf das Mikrofon", font: .feedback)
        case .correct(let name):
            Notice(tone: .success, text: "\(name) stimmt", font: .feedback)
        case .strummed:
            Notice(tone: .success, text: "Schlag gehört", font: .feedback)
        case .wrongNote(let played, let target):
            Notice(tone: .warning, text: played % 12 == target % 12
                ? "Richtiger Ton, aber falsche Oktave"
                : "Das war \(Note.name(played)), etwas \(played < target ? "höher" : "tiefer")", font: .feedback)
        case .weakChord(let missing):
            Notice(tone: .warning, text: missing.isEmpty
                ? "Noch nicht sauber, klingen Nachbarsaiten mit?"
                : "Kaum zu hören: \(missing.map(Note.name).joined(separator: ", "))", font: .feedback)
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
                    Text(skipped == 0 ? "Geschafft" : "Beendet").font(.display).foregroundStyle(Color.fg)
                    Text(skipped == 0 ? lesson.goal : "\(skipped) übersprungen. Spiel sie noch einmal, dann sitzt die Lektion.").font(.lead).foregroundStyle(Color.fgMuted)
                }
            }
            HStack(spacing: 10) {
                if let next = Course.lesson(after: lesson.id) {
                    UiButton(title: "Weiter: \(next.title)", icon: "arrow.right", kind: .primary) { model.open(.lesson(next.id)) }
                }
                if !model.isTuning {
                    UiButton(title: "Jetzt im Takt spielen", icon: "metronome") { model.mode = .play }
                }
                UiButton(title: "Noch einmal", icon: "arrow.counterclockwise", kind: .quiet) { model.restart() }
            }
        }
    }
}
