import GuitarCore
import QuartzCore
import SwiftUI

/// Spielen im Takt: Kopf mit aktuellem Schritt, Notenbahn über die ganze Breite, Bedienung darunter.
struct PlayPanel: View {
    @Environment(AppModel.self) private var model
    let lesson: Lesson

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 24) {
                header.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                CurrentGrip()
            }
            .frame(minHeight: 170, maxHeight: showsLane ? 200 : .infinity)
            .padding(.leading, 36)
            .padding(.trailing, 28)
            if showsLane, let score = model.score {
                NoteLane(score: score, results: model.play?.results ?? [], index: model.play?.index ?? 0,
                         lastHit: model.play?.lastHit, beat: model.play?.beat ?? { _ in -1 })
                    .frame(minHeight: 130, maxHeight: 260)
                controls.padding(.horizontal, 36).frame(height: 44)
            }
        }
        .padding(.top, 8)
        .padding(.bottom, 10)
    }

    private var showsLane: Bool { model.calibration == nil && model.play?.isFinished != true }

    @ViewBuilder private var header: some View {
        if let calibration = model.calibration {
            CalibrationPanel(calibration: calibration)
        } else if let play = model.play, play.isFinished {
            PlayResult(results: play.results, hintCount: play.hintCount)
        } else {
            StepHero(label: model.currentStep?.label ?? "", upcoming: model.upcomingLabels, instruction: model.currentStep?.instruction) {
                if let play = model.play {
                    if model.currentStep?.isBend == true, play.bendCents != nil {
                        BendMeter(cents: play.bendCents)
                    } else {
                        PlayFeedbackView(play: play)
                    }
                    TechniqueNotice(hint: play.hint)
                } else if model.latency == nil {
                    Notice(tone: .warning, text: "Miss dein Mikrofon einmal ein, damit „zu früh“ und „zu spät“ stimmen.")
                } else {
                    Text("Spiele jeden Ton, wenn er die weiße Linie erreicht.").font(.lead).foregroundStyle(Color.fgMuted)
                }
            }
        }
    }

    @ViewBuilder private var controls: some View {
        if let play = model.play {
            HStack(spacing: 4) {
                BeatPulse { play.score.count(at: play.beat(at: $0)) }.padding(.trailing, 16)
                UiButton(title: "Stopp", icon: "stop.fill") { model.stopPlaying() }
                UiButton(title: "Von vorn", icon: "arrow.counterclockwise", kind: .quiet) { model.startPlaying() }
                UiButton(title: "Überspringen", icon: "forward.fill", kind: .quiet) { model.skipPlayStep() }
            }
        } else {
            HStack(spacing: 10) {
                if model.latency == nil {
                    UiButton(title: "Einmessen", icon: "metronome", kind: .primary) { model.startCalibration() }
                    UiButton(title: "Ohne Einmessen spielen", icon: "play.fill") { model.startPlaying() }
                } else {
                    UiButton(title: "Start", icon: "play.fill", kind: .primary) { model.startPlaying() }
                    UiButton(title: "Neu einmessen", icon: "metronome", kind: .quiet) { model.startCalibration() }
                }
                TempoStepper()
                SectionMenu().padding(.leading, 12)
            }
            .disabled(model.microphone != .listening)
        }
    }
}

private struct TempoStepper: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        Stepper(value: $model.tempo, in: model.lesson?.song == nil ? 40...100 : Song.tempoRange, step: 5) {
            Text("Tempo \(Int(model.tempo))").monospacedDigit().font(.bodyText).foregroundStyle(Color.fg)
        }
        .accessibilityValue("\(Int(model.tempo)) Schläge pro Minute")
    }
}

private struct PlayFeedbackView: View {
    let play: PlaySession

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { _ in
            if play.isWaiting(at: CACurrentMediaTime()), !isCorrection, let current = play.current {
                Notice(tone: .neutral, text: "Ich warte auf \(current.step.label)", font: .feedback)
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
            Notice(tone: .neutral, text: play.index == 0 ? "Zähl mit, dann geht es los" : "Weiter geht’s", font: .feedback)
        case .hit(let timing, let offset):
            let milliseconds = Int((abs(offset) * 1000).rounded())
            let amount = milliseconds < 1000 ? "\(milliseconds) ms" : "mehr als 1 Sekunde"
            switch timing {
            case .exact: Notice(tone: .success, text: "Genau", font: .feedback)
            case .early: Notice(tone: .warning, text: "Zu früh, \(amount)", font: .feedback)
            case .late: Notice(tone: .warning, text: "Zu spät, \(amount)", font: .feedback)
            }
        case .wrongNote(let played, let target):
            Notice(tone: .danger, text: played % 12 == target % 12
                ? "Richtiger Ton, aber falsche Oktave" : "Das war \(Note.name(played)), gesucht ist \(Note.name(target))", font: .feedback)
        case .weakChord(let missing):
            Notice(tone: .danger, text: missing.isEmpty
                ? "Akkord noch nicht sauber" : "Kaum zu hören: \(missing.map(Note.name).joined(separator: ", "))", font: .feedback)
        }
    }
}

private struct PlayResult: View {
    @Environment(AppModel.self) private var model
    let results: [PlaySession.Result?]
    let hintCount: Int

    var body: some View {
        let summary = PlaySummary(results)
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .firstTextBaseline, spacing: 16) {
                Text("\(summary.exact)").font(.hero).foregroundStyle(summary.exact * 2 >= summary.total ? Color.success : .fg)
                Text("von \(summary.total) genau im Takt").font(.headline1).foregroundStyle(Color.fg)
            }
            .accessibilityElement(children: .combine)
            if model.lesson?.song != nil { SectionMenu() }
            if summary.skipped < summary.total {
                TimingBand(results: results.compactMap { $0 }).frame(maxWidth: 620).frame(height: 62)
                Text(tendency(summary)).font(.lead).foregroundStyle(Color.fg)
            }
            Text("\(summary.early) zu früh, \(summary.late) zu spät" + (summary.skipped > 0 ? ", \(summary.skipped) übersprungen" : "")
                + (hintCount > 0 ? ", \(hintCount) \(hintCount == 1 ? "Hinweis" : "Hinweise") zur Technik" : ""))
                .font(.bodyText).foregroundStyle(Color.fgMuted)
            HStack(spacing: 10) {
                UiButton(title: "Noch einmal", icon: "arrow.counterclockwise", kind: .primary) { model.startPlaying() }
                if let lesson = model.lesson, let next = Course.lesson(after: lesson.id), model.isUnlocked(next) {
                    UiButton(title: "Weiter: \(next.title)", icon: "arrow.right") { model.open(.lesson(next.id)) }
                }
                UiButton(title: "Beenden", icon: "xmark", kind: .quiet) { model.stopPlaying() }
                TempoStepper()
            }
        }
    }

    private func tendency(_ summary: PlaySummary) -> String {
        switch summary.tendency {
        case .rushing: "Du bist meist etwas zu früh. Warte, bis die Note die Linie berührt."
        case .steady: "Dein Timing liegt gut in der Mitte."
        case .dragging: "Du bist meist etwas zu spät. Greife früher vor oder senke das Tempo."
        }
    }
}

/// Jeder Anschlag als Punkt zwischen zu früh und zu spät. Die Mitte ist genau.
private struct TimingBand: View {
    let results: [PlaySession.Result]
    private static let range = 0.4

    var body: some View {
        Canvas { context, size in
            let x = { (offset: Double) in size.width * (0.5 + max(-Self.range, min(Self.range, offset)) / Self.range * 0.48) }
            context.fill(Path(roundedRect: CGRect(x: 0, y: 14, width: size.width, height: 8), cornerRadius: 4), with: .color(.line))
            context.fill(Path(roundedRect: CGRect(x: x(-0.08), y: 8, width: x(0.08) - x(-0.08), height: 20), cornerRadius: 6), with: .color(.success.opacity(0.35)))
            for result in results {
                let dot = CGRect(x: x(result.offset) - 6, y: 12, width: 12, height: 12)
                context.fill(Path(ellipseIn: dot), with: .color(result.timing == .exact ? .success : .warning))
                context.stroke(Path(ellipseIn: dot), with: .color(.bg), lineWidth: 1.5)
            }
            for (label, position) in [("zu früh", 0.06), ("genau", 0.5), ("zu spät", 0.94)] {
                context.draw(Text(label).font(.meta).foregroundStyle(Color.fgMuted), at: CGPoint(x: size.width * position, y: 48))
            }
        }
        .accessibilityHidden(true)
    }
}

private struct CalibrationPanel: View {
    @Environment(AppModel.self) private var model
    let calibration: Calibration

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Mikrofon einmessen").font(.headline1).foregroundStyle(Color.fg).accessibilityAddTraits(.isHeader)
            switch calibration.outcome {
            case nil:
                Text("Zähl vier Schläge mit. Schlage dann achtmal eine leere Saite an, immer genau wenn die Zahl wechselt.")
                    .font(.lead).foregroundStyle(Color.fg)
                BeatPulse { (((Int(calibration.beat(at: $0).rounded(.down)) % 4) + 4) % 4, 4) }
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
        .frame(maxWidth: 680, alignment: .leading)
    }

    @ViewBuilder private func failed(_ text: String) -> some View {
        Notice(tone: .warning, text: text)
        HStack {
            UiButton(title: "Noch einmal", icon: "arrow.counterclockwise", kind: .primary) { model.startCalibration() }
            UiButton(title: "Abbrechen", icon: "xmark") { model.stopPlaying() }
        }
    }
}
