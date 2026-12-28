import GuitarCore
import SwiftUI

@main
struct GuitarCoachApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        Window("Gitarrenlehrer", id: "main") {
            ContentView()
                .environment(model)
                .tint(Color.accent)
                .frame(minWidth: 1120, minHeight: 720)
                .task { model.startListening() }
        }
        .defaultSize(width: 1320, height: 840)
    }
}

private struct ContentView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationSplitView {
            CourseSidebar().navigationSplitViewColumnWidth(min: 230, ideal: 260)
        } detail: {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        MicrophoneBar()
                        if let lesson = model.lesson {
                            LessonView(lesson: lesson)
                        } else {
                            Text("Stimmgerät").font(.headline1).foregroundStyle(Color.fg).accessibilityAddTraits(.isHeader)
                            TunerView()
                        }
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                // Außerhalb des Scrollbereichs, damit der Hals immer sichtbar bleibt.
                Divider()
                HStack(spacing: 20) {
                    FretboardView(marks: marks, mutedStrings: mutedStrings, leftHanded: model.leftHanded, summary: summary)
                    GripPreview(grip: grip, isCorrect: isCorrect, leftHanded: model.leftHanded).frame(width: 280)
                }
                    .frame(height: 230)
                    .padding(16)
                    .background(Color.surface)
            }
            .background(Color.bg)
        }
    }

    private var grip: Grip? {
        if model.isTuning {
            return model.tuner.string.map { Grip(.note(NoteStep(FretPosition($0, 0), finger: 0))) }
        }
        return model.currentStep.map(Grip.init)
    }

    private var isCorrect: Bool { marks.contains { $0.kind == .correct } }

    private var heardMarks: [FretboardMark] {
        guard let heard = model.heard else { return [] }
        return Guitar.positions(of: heard).map { FretboardMark(position: $0, kind: .heard, label: Note.name(heard)) }
    }

    private var marks: [FretboardMark] {
        if model.isTuning {
            guard let string = model.tuner.string else { return [] }
            let open = FretPosition(string, 0)
            return [FretboardMark(position: open, kind: model.tuner.verdict == .inTune ? .correct : .target, label: Note.name(open.midi))]
        }
        switch model.currentStep {
        case .chord(let shape):
            return shape.positions.map { position in
                let finger = shape.fingers[position.string]
                return FretboardMark(position: position, kind: .target, label: finger > 0 ? "\(finger)" : Note.name(position.midi), finger: finger)
            }
        case .note(let note):
            let target = note.position
            var upcoming: FretboardMark?
            if case .note(let next)? = model.nextStep, next.position != target {
                upcoming = FretboardMark(position: next.position, kind: .upcoming, label: Note.name(next.position.midi), finger: next.finger)
            }
            let heardTarget = model.heard == target.midi
            return (heardTarget ? [] : heardMarks) + [upcoming].compactMap { $0 }
                + [FretboardMark(position: target, kind: heardTarget ? .correct : .target, label: Note.name(target.midi), finger: note.finger)]
        case nil:
            return heardMarks
        }
    }

    private var mutedStrings: Set<Int> {
        guard case .chord(let shape)? = model.currentStep else { return [] }
        return Set(shape.frets.indices.filter { shape.frets[$0] == nil })
    }

    private var summary: String {
        let targets = marks.filter { $0.kind == .target || $0.kind == .correct }.map { mark in
            let string = Guitar.stringNames[mark.position.string]
            return mark.position.fret == 0 ? "Saite \(string) leer" : "Saite \(string), Bund \(mark.position.fret)"
        }
        let muted = mutedStrings.sorted().map { "Saite \(Guitar.stringNames[$0]) nicht anschlagen" }
        return targets.isEmpty && muted.isEmpty ? "Keine Markierung" : (targets + muted).joined(separator: "; ")
    }
}
