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
                if let song = lesson.singAlong {
                    SongSheet(song: song, results: model.play?.results ?? [], index: model.play?.index ?? 0, beat: songBeat)
                        .frame(minHeight: 200, maxHeight: 340)
                } else {
                    NoteLane(score: score, results: model.play?.results ?? [], index: model.play?.index ?? 0,
                             lastHit: model.play?.lastHit, beat: model.play?.beat ?? { _ in -1 })
                        .frame(minHeight: 130, maxHeight: 260)
                }
                controls.padding(.horizontal, 36).frame(height: 44)
            }
        }
        .padding(.top, 8)
        .padding(.bottom, 10)
    }

    /// Das Liedblatt folgt dem Spielen oder der vorgespielten Melodie.
    private var songBeat: (Double) -> Double {
        if let play = model.play { return play.beat }
        if let melody = model.melody { return { ($0 - melody.start) * melody.tempo / 60 } }
        return { _ in -1 }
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
                } else if model.playbackFailed {
                    Notice(tone: .danger, text: tr("Vorspielen klappt nicht. Prüfe die Tonausgabe des Mac.", "Playback isn’t working. Check your Mac’s sound output."))
                } else if model.latency == nil {
                    Notice(tone: .warning, text: tr("Miss dein Mikrofon einmal ein, damit „zu früh“ und „zu spät“ stimmen.", "Calibrate your microphone once so that “early” and “late” are accurate."))
                } else if lesson.singAlong != nil {
                    Text(tr("Schlage an, wenn die Linie einen Akkordnamen erreicht, und sing oder summe dazu. Das Lied läuft immer weiter.", "Strum when the line reaches a chord name, and sing or hum along. The song never stops to wait.")).font(.lead).foregroundStyle(Color.fgMuted)
                } else {
                    Text(tr("Schlage an, wenn der Ring voll ist und die Note die weiße Linie berührt.", "Play when the ring is full and the note touches the white line.")).font(.lead).foregroundStyle(Color.fgMuted)
                }
            }
        }
    }

    @ViewBuilder private var controls: some View {
        if let play = model.play {
            HStack(spacing: 4) {
                BeatPulse { play.score.count(at: play.beat(at: $0)) }.padding(.trailing, 16)
                UiButton(title: tr("Stopp", "Stop"), icon: "stop.fill") { model.stopPlaying() }
                UiButton(title: tr("Von vorn", "Start over"), icon: "arrow.counterclockwise", kind: .quiet) { model.startPlaying() }
                if !play.isSteady { UiButton(title: tr("Überspringen", "Skip"), icon: "forward.fill", kind: .quiet) { model.skipPlayStep() } }
            }
        } else {
            HStack(spacing: 10) {
                Group {
                    if model.latency == nil {
                        UiButton(title: tr("Einmessen", "Calibrate"), icon: "metronome", kind: .primary) { model.startCalibration() }
                        UiButton(title: tr("Ohne Einmessen spielen", "Play without calibrating"), icon: "play.fill") { model.startPlaying() }
                    } else {
                        UiButton(title: "Start", icon: "play.fill", kind: .primary) { model.startPlaying() }
                        UiButton(title: tr("Neu einmessen", "Recalibrate"), icon: "metronome", kind: .quiet) { model.startCalibration() }
                    }
                    TempoStepper()
                }
                .disabled(model.microphone != .listening)
                if lesson.singAlong != nil {
                    if model.isPlaying {
                        UiButton(title: tr("Stopp", "Stop"), icon: "stop.fill") { model.stopExample() }
                    } else {
                        UiButton(title: tr("Melodie anhören", "Hear the melody"), icon: "speaker.wave.2") { model.playMelody() }
                    }
                }
                // Abschnitt und Griffe gehen auch ohne Mikrofon.
                SectionMenu().padding(.leading, 12)
            }
        }
    }
}

private struct TempoStepper: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        Stepper(value: $model.tempo, in: model.lesson?.song == nil && model.lesson?.singAlong == nil ? 40...100 : Song.tempoRange, step: 5) {
            Text("Tempo \(Int(model.tempo))").monospacedDigit().font(.bodyText).foregroundStyle(Color.fg)
        }
        .accessibilityValue(tr("\(Int(model.tempo)) Schläge pro Minute", "\(Int(model.tempo)) beats per minute"))
    }
}

private struct PlayFeedbackView: View {
    let play: PlaySession

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { _ in
            if play.isWaiting(at: CACurrentMediaTime()), !isCorrection, let current = play.current {
                Notice(tone: .neutral, text: tr("Ich warte auf \(current.step.label)", "Waiting for \(current.step.label)"), font: .feedback)
            } else {
                feedback
            }
        }
    }

    /// Hinweise auf Fehler bleiben auch beim Warten stehen.
    private var isCorrection: Bool {
        switch play.feedback {
        case .wrongNote, .weakChord: true
        case .none, .hit, .missed: false
        }
    }

    @ViewBuilder private var feedback: some View {
        switch play.feedback {
        case .none:
            Notice(tone: .neutral, text: play.index == 0 ? tr("Zähl mit, dann geht es los", "Count along, then off you go") : tr("Weiter geht’s", "Keep going"), font: .feedback)
        case .hit(let timing, let offset):
            let milliseconds = Int((abs(offset) * 1000).rounded())
            let amount = milliseconds < 1000 ? "\(milliseconds) ms" : tr("mehr als 1 Sekunde", "more than 1 second")
            switch timing {
            case .exact: Notice(tone: .success, text: tr("Genau", "Spot on"), font: .feedback)
            case .early: Notice(tone: .warning, text: tr("Zu früh, \(amount)", "Early, \(amount)"), font: .feedback)
            case .late: Notice(tone: .warning, text: tr("Zu spät, \(amount)", "Late, \(amount)"), font: .feedback)
            }
        case .wrongNote(let played, let target):
            Notice(tone: .danger, text: played % 12 == target % 12
                ? tr("Richtiger Ton, aber falsche Oktave", "Right note, wrong octave") : tr("Das war \(Note.name(played)), gesucht ist \(Note.name(target))", "That was \(Note.name(played)), looking for \(Note.name(target))"), font: .feedback)
        case .missed:
            Notice(tone: .warning, text: tr("Keinen Schlag gehört, spiel einfach weiter", "Didn’t hear a strum, just keep going"), font: .feedback)
        case .weakChord(let missing):
            Notice(tone: .danger, text: missing.isEmpty
                ? tr("Akkord noch nicht sauber", "Chord not clean yet") : tr("Kaum zu hören", "Barely audible") + ": \(missing.map(Note.name).joined(separator: ", "))", font: .feedback)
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
                Text(tr("von \(summary.total) genau im Takt", "of \(summary.total) right on time")).font(.headline1).foregroundStyle(Color.fg)
            }
            .accessibilityElement(children: .combine)
            if model.lesson?.song != nil { SectionMenu() }
            if summary.skipped < summary.total {
                TimingBand(results: results.compactMap { $0 }).frame(maxWidth: 620).frame(height: 62)
                Text(tendency(summary)).font(.lead).foregroundStyle(Color.fg)
            }
            Text(tr("\(summary.early) zu früh, \(summary.late) zu spät", "\(summary.early) early, \(summary.late) late") + (summary.skipped > 0 ? missed(summary.skipped) : "")
                + (hintCount > 0 ? tr(", \(hintCount) \(hintCount == 1 ? "Hinweis" : "Hinweise") zur Technik", ", \(hintCount) technique \(hintCount == 1 ? "hint" : "hints")") : ""))
                .font(.bodyText).foregroundStyle(Color.fgMuted)
            HStack(spacing: 10) {
                UiButton(title: tr("Noch einmal", "Again"), icon: "arrow.counterclockwise", kind: .primary) { model.startPlaying() }
                if let lesson = model.lesson, let next = model.following(lesson), model.isUnlocked(next) {
                    UiButton(title: tr("Weiter: \(next.title)", "Next: \(next.title)"), icon: "arrow.right") { model.open(.lesson(next.id)) }
                }
                UiButton(title: tr("Beenden", "Finish"), icon: "xmark", kind: .quiet) { model.stopPlaying() }
                TempoStepper()
            }
        }
    }

    private func missed(_ count: Int) -> String {
        model.play?.isSteady == true ? tr(", \(count) nicht gehört", ", \(count) not heard") : tr(", \(count) übersprungen", ", \(count) skipped")
    }

    private func tendency(_ summary: PlaySummary) -> String {
        switch summary.tendency {
        case .rushing: tr("Du bist meist etwas zu früh. Warte, bis die Note die Linie berührt.", "You’re usually a bit early. Wait until the note touches the line.")
        case .steady: tr("Dein Timing liegt gut in der Mitte.", "Your timing is nicely centred.")
        case .dragging: tr("Du bist meist etwas zu spät. Greife früher vor oder senke das Tempo.", "You’re usually a bit late. Get your fingers ready sooner or lower the tempo.")
        }
    }
}

/// Jeder Anschlag als Punkt zwischen zu früh und zu spät. Die Mitte ist genau.
private struct TimingBand: View {
    let results: [PlaySession.Result]
    private static let range = 0.4

    var body: some View {
        // Außerhalb der Zeichenfläche gelesen, sonst bemerkt SwiftUI den Sprachwechsel nicht.
        let labels = tr(["zu früh", "genau", "zu spät"], ["early", "on time", "late"])
        Canvas { context, size in
            let x = { (offset: Double) in size.width * (0.5 + max(-Self.range, min(Self.range, offset)) / Self.range * 0.48) }
            context.fill(Path(roundedRect: CGRect(x: 0, y: 14, width: size.width, height: 8), cornerRadius: 4), with: .color(.line))
            context.fill(Path(roundedRect: CGRect(x: x(-0.08), y: 8, width: x(0.08) - x(-0.08), height: 20), cornerRadius: 6), with: .color(.success.opacity(0.35)))
            for result in results {
                let dot = CGRect(x: x(result.offset) - 6, y: 12, width: 12, height: 12)
                context.fill(Path(ellipseIn: dot), with: .color(result.timing == .exact ? .success : .warning))
                context.stroke(Path(ellipseIn: dot), with: .color(.bg), lineWidth: 1.5)
            }
            for (label, position) in zip(labels, [0.06, 0.5, 0.94]) {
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
            Text(tr("Mikrofon einmessen", "Calibrate the microphone")).font(.headline1).foregroundStyle(Color.fg).accessibilityAddTraits(.isHeader)
            switch calibration.outcome {
            case nil:
                Text(tr("Zähl vier Schläge mit. Schlage dann achtmal eine leere Saite an, immer genau wenn die Zahl wechselt.", "Count four beats. Then pluck an open string eight times, each time exactly when the number changes."))
                    .font(.lead).foregroundStyle(Color.fg)
                BeatPulse { (((Int(calibration.beat(at: $0).rounded(.down)) % 4) + 4) % 4, 4) }
                Notice(tone: .neutral, text: tr("\(calibration.offsets.count) von \(Calibration.pulses) Anschlägen gehört", "Heard \(calibration.offsets.count) of \(Calibration.pulses) plucks"))
                UiButton(title: tr("Abbrechen", "Cancel"), icon: "xmark") { model.stopPlaying() }
            case .measured(let latency):
                Notice(tone: .success, text: tr("Fertig eingemessen: \(Int((latency * 1000).rounded())) ms", "Calibrated: \(Int((latency * 1000).rounded())) ms"))
                UiButton(title: tr("Weiter", "Continue"), icon: "arrow.right", kind: .primary) { model.stopPlaying() }
            case .uneven:
                failed(tr("Die Anschläge waren zu ungleichmäßig. Versuch es noch einmal ganz ruhig.", "The plucks were too uneven. Take it easy and try again."))
            case .tooFew:
                failed(tr("Zu wenige Anschläge gehört. Spiele etwas lauter oder näher am Mac.", "Didn’t hear enough plucks. Play a little louder or closer to your Mac."))
            }
        }
        .frame(maxWidth: 680, alignment: .leading)
    }

    @ViewBuilder private func failed(_ text: String) -> some View {
        Notice(tone: .warning, text: text)
        HStack {
            UiButton(title: tr("Noch einmal", "Again"), icon: "arrow.counterclockwise", kind: .primary) { model.startCalibration() }
            UiButton(title: tr("Abbrechen", "Cancel"), icon: "xmark") { model.stopPlaying() }
        }
    }
}
