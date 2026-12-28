import GuitarCore
import QuartzCore
import SwiftUI

struct PlayPanel: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let calibration = model.calibration {
                CalibrationPanel(calibration: calibration)
            } else if let play = model.play {
                if play.isFinished {
                    PlayResult(summary: PlaySummary(play.results))
                } else {
                    running(play)
                }
            } else {
                ready
            }
        }
    }

    @ViewBuilder private var ready: some View {
        if let score = model.lesson?.score {
            NoteLane(score: score, results: [], index: 0) { _ in -1 }.frame(height: 190)
        }
        Text("Spiele jeden Ton, wenn er die helle Linie erreicht. Bist du zu spät, warten die Noten auf dich.")
            .font(.bodyText).foregroundStyle(Color.fg)
        if model.latency == nil {
            Notice(tone: .warning, text: "Miss dein Mikrofon einmal ein, damit „zu früh“ und „zu spät“ stimmen.")
        }
        HStack(spacing: 12) {
            if model.latency == nil {
                UiButton(title: "Einmessen", icon: "metronome", kind: .primary) { model.startCalibration() }
                UiButton(title: "Ohne Einmessen spielen", icon: "play.fill") { model.startPlaying() }
            } else {
                UiButton(title: "Start", icon: "play.fill", kind: .primary) { model.startPlaying() }
                UiButton(title: "Neu einmessen", icon: "metronome") { model.startCalibration() }
            }
            TempoStepper()
        }
        .disabled(model.microphone != .listening)
    }

    @ViewBuilder private func running(_ play: PlaySession) -> some View {
        NoteLane(score: play.score, results: play.results, index: play.index, beat: play.beat).frame(height: 190)
        HStack(spacing: 20) {
            BeatPulse(beatsPerBar: play.score.beatsPerBar, pickup: play.score.pickup, beat: play.beat)
            PlayFeedbackView(play: play)
        }
        .frame(minHeight: 32)
        HStack {
            UiButton(title: "Stopp", icon: "stop.fill") { model.stopPlaying() }
            UiButton(title: "Von vorn", icon: "arrow.counterclockwise") { model.startPlaying() }
            UiButton(title: "Überspringen", icon: "forward.fill") { model.skipPlayStep() }
        }
    }
}

private struct TempoStepper: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        Stepper(value: $model.tempo, in: 40...100, step: 5) {
            Text("Tempo: \(Int(model.tempo)) Schläge pro Minute").font(.bodyText).foregroundStyle(Color.fg)
        }
    }
}

private struct PlayFeedbackView: View {
    let play: PlaySession

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { _ in
            if play.isWaiting(at: CACurrentMediaTime()), !isCorrection, let current = play.current {
                Notice(tone: .neutral, text: "Ich warte auf \(current.step.label)")
            } else {
                feedback
            }
        }
    }

    /// Hinweise auf Fehler bleiben auch beim Warten stehen.
    private var isCorrection: Bool {
        switch play.feedback {
        case .wrongNote, .weakChord: true
        case .none, .hit: false
        }
    }

    @ViewBuilder private var feedback: some View {
        switch play.feedback {
        case .none:
            Notice(tone: .neutral, text: play.index == 0 ? "Zähl mit, dann geht es los" : "Weiter geht’s")
        case .hit(let timing, let offset):
            let milliseconds = Int((abs(offset) * 1000).rounded())
            let amount = milliseconds < 1000 ? "\(milliseconds) ms" : "mehr als 1 Sekunde"
            switch timing {
            case .exact: Notice(tone: .success, text: "Genau")
            case .early: Notice(tone: .warning, text: "Zu früh, \(amount)")
            case .late: Notice(tone: .warning, text: "Zu spät, \(amount)")
            }
        case .wrongNote(let played, let target):
            Notice(tone: .danger, text: played % 12 == target % 12
                ? "Richtiger Ton, aber falsche Oktave" : "Das war \(Note.name(played)), gesucht ist \(Note.name(target))")
        case .weakChord(let missing):
            Notice(tone: .danger, text: missing.isEmpty
                ? "Akkord noch nicht sauber" : "Kaum zu hören: \(missing.map(Note.name).joined(separator: ", "))")
        }
    }
}

private struct PlayResult: View {
    @Environment(AppModel.self) private var model
    let summary: PlaySummary

    private var tendency: String {
        switch summary.tendency {
        case .rushing: "Du bist meist etwas zu früh. Warte, bis die Note die Linie berührt."
        case .steady: "Dein Timing liegt gut in der Mitte."
        case .dragging: "Du bist meist etwas zu spät. Greife den nächsten Ton früher vor oder senke das Tempo."
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Notice(tone: summary.exact * 2 >= summary.total ? .success : .neutral, text: "\(summary.exact) von \(summary.total) genau im Takt")
            Text("\(summary.early) zu früh, \(summary.late) zu spät" + (summary.skipped > 0 ? ", \(summary.skipped) übersprungen" : ""))
                .font(.bodyText).foregroundStyle(Color.fg)
            if summary.skipped < summary.total { Text(tendency).font(.bodyText).foregroundStyle(Color.fgMuted) }
            HStack(spacing: 12) {
                UiButton(title: "Noch einmal", icon: "arrow.counterclockwise", kind: .primary) { model.startPlaying() }
                UiButton(title: "Beenden", icon: "xmark") { model.stopPlaying() }
                TempoStepper()
            }
        }
    }
}

private struct CalibrationPanel: View {
    @Environment(AppModel.self) private var model
    let calibration: Calibration

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Mikrofon einmessen").font(.heading).foregroundStyle(Color.fg).accessibilityAddTraits(.isHeader)
            switch calibration.outcome {
            case nil:
                Text("Zähl vier Schläge mit. Schlage dann achtmal eine leere Saite an, immer genau wenn die Zahl wechselt.")
                    .font(.bodyText).foregroundStyle(Color.fg)
                BeatPulse(beatsPerBar: 4, pickup: 0, beat: calibration.beat)
                Notice(tone: .neutral, text: "\(calibration.offsets.count) von \(Calibration.pulses) Anschlägen gehört")
                UiButton(title: "Abbrechen", icon: "xmark") { model.stopPlaying() }
            case .measured(let latency):
                Notice(tone: .success, text: "Fertig eingemessen: \(Int((latency * 1000).rounded())) ms")
                UiButton(title: "Weiter", icon: "arrow.right", kind: .primary) { model.stopPlaying() }
            case .uneven:
                failed("Die Anschläge waren zu ungleichmäßig. Versuch es noch einmal ganz ruhig.")
            case .tooFew:
                failed("Zu wenige Anschläge gehört. Spiele etwas lauter oder näher am Mac.")
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.surface, in: .rect(cornerRadius: 12))
        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Color.line) }
    }

    @ViewBuilder private func failed(_ text: String) -> some View {
        Notice(tone: .warning, text: text)
        HStack {
            UiButton(title: "Noch einmal", icon: "arrow.counterclockwise", kind: .primary) { model.startCalibration() }
            UiButton(title: "Abbrechen", icon: "xmark") { model.stopPlaying() }
        }
    }
}
