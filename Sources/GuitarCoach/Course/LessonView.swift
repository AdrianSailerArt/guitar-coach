import GuitarCore
import SwiftUI

struct LessonView: View {
    @Environment(AppModel.self) private var model
    let lesson: Lesson

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(lesson.title).font(.headline1).foregroundStyle(Color.fg).accessibilityAddTraits(.isHeader)
                Text(lesson.goal).font(.lead).foregroundStyle(Color.fgMuted)
            }
            if !model.isTuning { modePicker }
            // Beim Spielen braucht die Notenbahn den Platz.
            if model.mode == .practice || model.isTuning {
                Text(lesson.text).font(.bodyText).foregroundStyle(Color.fg).fixedSize(horizontal: false, vertical: true)
                Label(lesson.tip, systemImage: "lightbulb").font(.bodyText).foregroundStyle(Color.fgMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if model.isLessonFinished, model.mode == .practice || model.isTuning { finished }
            if model.isTuning {
                TunerView()
            } else if model.mode == .play {
                PlayPanel()
            } else if let session = model.session, !session.isFinished {
                PracticePanel(session: session)
            }
        }
        .frame(maxWidth: model.mode == .play && !model.isTuning ? .infinity : 760, alignment: .leading)
    }

    private var modePicker: some View {
        @Bindable var model = model
        return Picker("Modus", selection: $model.mode) {
            Text("Üben").tag(LessonMode.practice)
            Text("Spielen").tag(LessonMode.play)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .frame(width: 240)
        .accessibilityLabel("Modus")
    }

    private var finished: some View {
        let skipped = model.session?.skipped ?? 0
        return VStack(alignment: .leading, spacing: 12) {
            Notice(tone: .success, text: skipped == 0 ? "Lektion geschafft!" : "Lektion beendet, \(skipped) übersprungen.")
            HStack {
                if let next = Course.lesson(after: lesson.id) {
                    UiButton(title: "Weiter: \(next.title)", icon: "arrow.right", kind: .primary) { model.page = .lesson(next.id) }
                }
                UiButton(title: "Noch einmal", icon: "arrow.counterclockwise") { model.restart() }
            }
        }
    }
}

private struct PracticePanel: View {
    @Environment(AppModel.self) private var model
    let session: PracticeSession

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 20) {
                Text(session.current?.label ?? "").font(.display).foregroundStyle(Color.accent)
                    .minimumScaleFactor(0.4).lineLimit(1)
                    .accessibilityLabel("Spiele jetzt \(session.current?.label ?? "")")
                Text(session.steps.dropFirst(session.index + 1).prefix(6).map(\.label).joined(separator: "   "))
                    .font(.heading).foregroundStyle(Color.fgMuted).lineLimit(1)
                    .accessibilityLabel("Danach \(session.steps.dropFirst(session.index + 1).prefix(3).map(\.label).joined(separator: ", "))")
            }
            ProgressView(value: Double(session.index), total: Double(session.steps.count)) {
                Text("\(session.index) von \(session.steps.count)").font(.meta).foregroundStyle(Color.fgMuted)
            }
            .tint(Color.accent)
            feedback
            HStack {
                if model.isPlaying {
                    UiButton(title: "Stopp", icon: "stop.fill") { model.stopExample() }
                } else {
                    UiButton(title: "Vorspielen", icon: "play.fill") { model.playExample(all: false) }
                    UiButton(title: "Ganze Übung", icon: "play.square.stack") { model.playExample(all: true) }
                }
                UiButton(title: "Überspringen", icon: "forward.fill") { model.skipStep() }
                UiButton(title: "Von vorn", icon: "arrow.counterclockwise") { model.restart() }
            }
            if model.playbackFailed { Notice(tone: .danger, text: "Vorspielen klappt nicht. Prüfe die Tonausgabe des Mac.") }
        }
        .padding(18)
        .background(Color.surface, in: .rect(cornerRadius: 12))
        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Color.line) }
    }

    @ViewBuilder private var feedback: some View {
        switch session.feedback {
        case .waiting:
            Notice(tone: .neutral, text: model.microphone == .listening ? "Spiel los, ich höre zu" : "Warte auf das Mikrofon")
        case .correct(let name):
            Notice(tone: .success, text: "\(name) stimmt")
        case .wrongNote(let played, let target):
            Notice(tone: .warning, text: played % 12 == target % 12
                ? "Richtiger Ton, aber falsche Oktave"
                : "Das war \(Note.name(played)), gesucht ist \(Note.name(target)): etwas \(played < target ? "höher" : "tiefer")")
        case .weakChord(let missing):
            Notice(tone: .warning, text: missing.isEmpty
                ? "Noch nicht sauber. Prüfe, ob Nachbarsaiten mitklingen."
                : "Kaum zu hören: \(missing.map(Note.name).joined(separator: ", ")). Prüfe diese Töne auf dem Griffbrett.")
        }
    }
}
